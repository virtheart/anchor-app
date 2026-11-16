import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/app.dart';
import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/auth/email_auth_page.dart';
import 'package:anchor_app/features/auth/password_login_page.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/capture/widgets/capture_input.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/main.dart' as app;
import 'package:anchor_app/widgets/anchor_tab_bar.dart';
import 'package:anchor_app/widgets/anchor_tab_item.dart';

/// M1 真机链路：登录 → Capture → Inbox → Triage → Today → 完成 → 重启后仍在。
///
/// 需要本地后端与已完成引导的测试账号：
/// `flutter test integration_test/m1_flow_test.dart -d simulator`
/// `--dart-define=E2E_EMAIL=... --dart-define=E2E_PASSWORD=...`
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

TaskStore _store(WidgetTester tester) =>
    TaskStoreScope.of(tester.element(find.byType(HomePage)));

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('M1 real backend flow survives relaunch', (
    WidgetTester tester,
  ) async {
    expect(_email, isNotEmpty, reason: 'pass --dart-define=E2E_EMAIL');
    expect(_password, isNotEmpty, reason: 'pass --dart-define=E2E_PASSWORD');

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await app.main();
    await tester.pump(const Duration(seconds: 2));

    await _waitForFinder(tester, find.byIcon(Icons.mail_outline));
    await tester.tap(find.byIcon(Icons.mail_outline));
    await tester.pumpAndSettle();
    expect(find.byType(EmailAuthPage), findsOneWidget);

    await tester.enterText(find.byKey(EmailStep.inputKey), _email);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(EmailStep.usePasswordKey));
    await tester.pumpAndSettle();
    expect(find.byType(PasswordLoginPage), findsOneWidget);

    await tester.enterText(
      find.byKey(PasswordLoginPage.passwordInputKey),
      _password,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PasswordLoginPage.submitKey));

    await _waitForFinder(tester, find.byType(HomePage));
    final TaskStore store = _store(tester);
    await _waitFor(tester, () => store.loaded, reason: 'task store first load');

    // Capture：唯一标题便于断言，默认落到 Inbox。
    final String title = 'M1 E2E ${DateTime.now().microsecondsSinceEpoch}';
    await tester.tap(find.byKey(AnchorTabBar.captureKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(CaptureInput.fieldKey), title);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('capture_send')));
    await _waitFor(
      tester,
      () => store.tasks.any((TaskData task) => task.title == title),
      reason: 'captured task created through API',
    );
    final TaskData captured = store.tasks.firstWhere(
      (TaskData task) => task.title == title,
    );
    expect(captured.triaged, isFalse);

    // SnackBar 会压在 Tab 栏上，先收起再切换页面。
    ScaffoldMessenger.of(tester.element(find.byType(HomePage)))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();

    // Triage：收件箱里把它安排到今天。
    await tester.tap(find.byKey(AnchorTabItem.keyFor(1)));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byKey(const Key('inbox_triage_button')));
    await tester.tap(find.byKey(const Key('inbox_triage_button')));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byKey(const Key('triage_today')));
    await tester.tap(find.byKey(const Key('triage_today')));
    await _waitFor(
      tester,
      () =>
          store.taskById(captured.id)!.triaged &&
          store.taskById(captured.id)!.isScheduledOn(store.today),
      reason: 'triage persisted to backend',
    );

    // Today：任务出现在今天，并在界面里勾选完成。
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AnchorTabItem.keyFor(0)));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.text(title));
    await tester.tap(find.byKey(Key('today_check_${captured.id}')));
    await _waitFor(
      tester,
      () => store.taskById(captured.id)!.done,
      reason: 'done persisted to backend',
    );

    // 重启：重新构造 App，走 refresh token 恢复会话并从后端拉取任务。
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      AnchorTodoApp(
        key: const ValueKey<String>('relaunch'),
        auth: AuthRepository(prefs),
        settings: AppSettings(prefs: prefs),
      ),
    );
    await _waitForFinder(
      tester,
      find.byType(HomePage),
      timeout: const Duration(seconds: 40),
    );
    final TaskStore reloaded = _store(tester);
    await _waitFor(
      tester,
      () => reloaded.loaded || reloaded.error != null,
      reason: 'task store reload after relaunch',
    );
    if (reloaded.error != null) fail('reload failed: ${reloaded.error}');
    await _waitFor(
      tester,
      () => reloaded.taskById(captured.id)?.done ?? false,
      reason: 'completed task restored after relaunch',
    );

    expect(reloaded.taskById(captured.id)!.title, title);
    expect(find.text(title), findsOneWidget);
  });
}
