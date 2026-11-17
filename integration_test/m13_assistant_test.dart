import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/assistant_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/assistant/assistant_home_page.dart';
import 'package:anchor_app/features/assistant/assistant_plan_flow_page.dart';
import 'package:anchor_app/features/auth/email_auth_page.dart';
import 'package:anchor_app/features/auth/password_login_page.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/today/widgets/today_header.dart';
import 'package:anchor_app/main.dart' as app;

/// M13 真机链路：DeepSeek 计划接口 → H03 时间线 → 接受后任务时间落库。
///
/// `flutter test integration_test/m13_assistant_test.dart -d device-id
/// --dart-define=E2E_EMAIL=... --dart-define=E2E_PASSWORD=...
/// --dart-define=ANCHOR_API_BASE_URL=http://127.0.0.1:8000/api`
const String _email = String.fromEnvironment('E2E_EMAIL');
const String _password = String.fromEnvironment('E2E_PASSWORD');

Future<void> _waitFor(
  WidgetTester tester,
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 30),
  required String reason,
}) async {
  final DateTime deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (condition()) return;
  }
  fail('Timed out waiting for $reason');
}

Future<void> _waitForFinder(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) => _waitFor(
  tester,
  () => finder.evaluate().isNotEmpty,
  timeout: timeout,
  reason: finder.describeMatch(Plurality.one),
);

TaskStore _tasks(WidgetTester tester) =>
    TaskStoreScope.of(tester.element(find.byType(HomePage)));

AuthRepository _auth(WidgetTester tester) =>
    AuthScope.of(tester.element(find.byType(HomePage)));

Future<void> _login(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await _waitForFinder(tester, find.byIcon(Icons.mail_outline));
  await tester.tap(find.byIcon(Icons.mail_outline));
  await tester.pumpAndSettle();
  expect(find.byType(EmailAuthPage), findsOneWidget);

  await tester.enterText(find.byKey(EmailStep.inputKey), _email);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(EmailStep.usePasswordKey));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(PasswordLoginPage.passwordInputKey),
    _password,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(PasswordLoginPage.submitKey));
  await _waitForFinder(tester, find.byType(HomePage));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('M13 real assistant: DeepSeek plan and accept write-back', (
    WidgetTester tester,
  ) async {
    expect(_email, isNotEmpty, reason: 'pass --dart-define=E2E_EMAIL');
    expect(_password, isNotEmpty, reason: 'pass --dart-define=E2E_PASSWORD');

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await app.main();
    await _login(tester);

    final TaskStore tasks = _tasks(tester);
    final AuthRepository auth = _auth(tester);
    final AssistantApi api = DioAssistantApi(auth);
    await _waitFor(tester, () => tasks.loaded, reason: 'task store first load');

    final int stamp = DateTime.now().millisecondsSinceEpoch;
    final String focusTitle = 'M13 focus $stamp';
    final String quickTitle = 'M13 quick $stamp';
    String focusId = '';
    String quickId = '';

    try {
      final TaskData focus = await tasks.createTask(
        title: focusTitle,
        scheduledOn: tasks.today,
        priority: 1,
        isTriaged: true,
      );
      focusId = focus.id;
      final TaskData quick = await tasks.createTask(
        title: quickTitle,
        scheduledOn: tasks.today,
        priority: 1,
        isTriaged: true,
      );
      quickId = quick.id;

      // 1) 真实接口返回今天的两项任务，并给出可执行的时间块。
      final AssistantPlanData plan = await api.planFor(tasks.today);
      expect(plan.blocks, isNotEmpty);
      expect(
        plan.blocks.map((AssistantPlanBlockData b) => b.taskId),
        containsAll(<String>[focusId, quickId]),
      );
      expect(plan.summary, isNotEmpty);

      // 2) App 内完整走 H01 → H02 → H03（设备语言可能是中文）。
      await tester.tap(
        find.descendant(
          of: find.byType(TodayHeader),
          matching: find.byIcon(Icons.auto_awesome),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AssistantHomePage.planKey));
      await _waitForFinder(
        tester,
        find.byType(AssistantPlanFlowPage),
        timeout: const Duration(seconds: 15),
      );
      final AppStrings s = AppStrings.of(
        tester.element(find.byType(AssistantPlanFlowPage)),
      );
      await _waitForFinder(
        tester,
        find.text(s.assistantProposalTitle(tasks.today)),
        timeout: const Duration(seconds: 90),
      );
      expect(find.text(focusTitle), findsOneWidget);
      expect(find.text(quickTitle), findsOneWidget);

      // 3) 接受计划，服务端改任务时间，Today 的 store 同步拿到时间。
      await tester.tap(find.byKey(AssistantPlanFlowPage.acceptKey));
      await _waitForFinder(
        tester,
        find.text(s.assistantPlanAccepted),
        timeout: const Duration(seconds: 30),
      );

      final TaskData? savedFocus = tasks.taskById(focusId);
      final TaskData? savedQuick = tasks.taskById(quickId);
      expect(savedFocus?.scheduledTime, isNotNull);
      expect(savedQuick?.scheduledTime, isNotNull);
      expect(savedFocus?.durationMinutes, isNotNull);
    } finally {
      for (final String id in <String>[focusId, quickId]) {
        if (id.isEmpty) continue;
        try {
          await tasks.deleteTask(id);
        } catch (_) {}
      }
    }
  });
}
