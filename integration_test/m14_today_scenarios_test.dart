import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/auth/email_auth_page.dart';
import 'package:anchor_app/features/auth/password_login_page.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/today/all_done_page.dart';
import 'package:anchor_app/features/today/evening_review_page.dart';
import 'package:anchor_app/features/today/overdue_reschedule_sheet.dart';
import 'package:anchor_app/main.dart' as app;

/// M14 真机链路：逾期入口 → 把任务挪到今天 → 全部完成后入口 → 晚间回顾。
///
/// `flutter test integration_test/m14_today_scenarios_test.dart -d device-id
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

  testWidgets('M14 Today scenarios: overdue, all done, evening review', (
    WidgetTester tester,
  ) async {
    expect(_email, isNotEmpty, reason: 'pass --dart-define=E2E_EMAIL');
    expect(_password, isNotEmpty, reason: 'pass --dart-define=E2E_PASSWORD');

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await app.main();
    await _login(tester);

    final TaskStore tasks = _tasks(tester);
    await _waitFor(tester, () => tasks.loaded, reason: 'task store first load');
    expect(_auth(tester).isSignedIn, isTrue);

    final int stamp = DateTime.now().millisecondsSinceEpoch;
    final String overdueTitle = 'M14 overdue $stamp';
    final String todayTitle = 'M14 today $stamp';
    String overdueId = '';
    String todayId = '';

    try {
      final TaskData overdue = await tasks.createTask(
        title: overdueTitle,
        scheduledOn: tasks.today.subtract(const Duration(days: 1)),
        isTriaged: true,
      );
      overdueId = overdue.id;
      final TaskData todayTask = await tasks.createTask(
        title: todayTitle,
        scheduledOn: tasks.today,
        isTriaged: true,
      );
      todayId = todayTask.id;

      // 1) 逾期入口出现，sheet 展示真实任务；移到今天后写回日程。
      await _waitForFinder(
        tester,
        find.byKey(const Key('today_overdue_entry')),
      );
      await tester.tap(find.byKey(const Key('today_overdue_entry')));
      await tester.pumpAndSettle();
      expect(find.byType(OverdueRescheduleSheet), findsOneWidget);
      expect(find.text(overdueTitle), findsOneWidget);

      await tester.tap(find.byKey(OverdueRescheduleSheet.primaryKey));
      await tester.pumpAndSettle();
      await _waitFor(
        tester,
        () => tasks.taskById(overdueId)?.isScheduledOn(tasks.today) ?? false,
        reason: 'overdue task moved to today',
      );

      // 2) 今天所有任务完成后出现全完成入口，进入 B07。
      await tasks.setDone(overdueId, true);
      await tasks.setDone(todayId, true);
      await _waitForFinder(
        tester,
        find.byKey(const Key('today_all_done_entry')),
      );
      await tester.tap(find.byKey(const Key('today_all_done_entry')));
      await tester.pumpAndSettle();
      expect(find.byType(AllDonePage), findsOneWidget);
      expect(find.text(overdueTitle), findsOneWidget);
      expect(find.text(todayTitle), findsOneWidget);

      // 3) B07 主按钮进入 B08，Step 1 的 Wins 来自真实完成项。
      await tester.tap(find.byKey(AllDonePage.primaryKey));
      await tester.pumpAndSettle();
      expect(find.byType(EveningReviewPage), findsOneWidget);
      expect(find.byKey(const Key('evening_step_0')), findsOneWidget);
      expect(find.text(overdueTitle), findsOneWidget);
      expect(find.text(todayTitle), findsOneWidget);

      await tester.tap(find.byKey(EveningReviewPage.nextKey));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('evening_step_1')), findsOneWidget);
      await tester.tap(find.byKey(EveningReviewPage.closeKey));
      await tester.pumpAndSettle();
    } finally {
      for (final String id in <String>[overdueId, todayId]) {
        if (id.isEmpty) continue;
        try {
          await tasks.deleteTask(id);
        } catch (_) {}
      }
    }
  });
}
