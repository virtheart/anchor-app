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
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/main.dart' as app;
import 'package:anchor_app/widgets/anchor_tab_bar.dart';
import 'package:anchor_app/widgets/anchor_tab_item.dart';

/// M2 真机链路：创建每日重复 → 完成生成下一次 → 跳过再生成下一次。
///
/// `flutter test integration_test/m2_recurrence_test.dart -d simulator`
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

TaskData? _occurrence(TaskStore store, String seriesId, int index) {
  for (final TaskData task in store.tasks) {
    if (task.seriesId == seriesId && task.occurrenceIndex == index) {
      return task;
    }
  }
  return null;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('M2 recurring occurrences complete and skip through backend', (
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
    await tester.enterText(
      find.byKey(PasswordLoginPage.passwordInputKey),
      _password,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PasswordLoginPage.submitKey));

    await _waitForFinder(tester, find.byType(HomePage));
    final TaskStore store = _store(tester);
    await _waitFor(tester, () => store.loaded, reason: 'task store first load');

    final String title = 'M2 E2E ${DateTime.now().microsecondsSinceEpoch}';
    await tester.tap(find.byKey(AnchorTabBar.captureKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(CaptureInput.fieldKey), title);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('capture_chip_schedule')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('schedule_today')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('schedule_repeat_row')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('schedule_repeat_row')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('repeat_daily')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(CaptureSheetScaffold.doneKey).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(CaptureSheetScaffold.doneKey));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('capture_send')));
    await _waitFor(
      tester,
      () => store.tasks.any((TaskData task) => task.title == title),
      reason: 'recurring task created through API',
    );
    final TaskData first = store.tasks.firstWhere(
      (TaskData task) => task.title == title,
    );
    expect(first.repeatKind, 'daily');
    expect(first.seriesId, isNotNull);
    expect(first.occurrenceIndex, 1);
    final String seriesId = first.seriesId!;

    ScaffoldMessenger.of(tester.element(find.byType(HomePage)))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AnchorTabItem.keyFor(0)));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.text(title));
    await tester.tap(find.byKey(Key('today_check_${first.id}')));
    await _waitFor(
      tester,
      () =>
          store.taskById(first.id)!.done &&
          _occurrence(store, seriesId, 2) != null,
      reason: 'next occurrence generated after completion',
    );
    final TaskData second = _occurrence(store, seriesId, 2)!;
    expect(second.done, isFalse);
    expect(second.scheduledOn, store.today.add(const Duration(days: 1)));

    // 跳过下一次：后端应关闭第二条并生成第三条。
    await store.setSkipped(second.id);
    await _waitFor(
      tester,
      () =>
          store.taskById(second.id) == null &&
          _occurrence(store, seriesId, 3) != null,
      reason: 'next occurrence generated after skip',
    );
    final TaskData third = _occurrence(store, seriesId, 3)!;
    expect(third.done, isFalse);
    expect(third.scheduledOn, store.today.add(const Duration(days: 2)));

    // 重新构造 App，确认第三次 occurrence 已真正落在后端。
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      AnchorTodoApp(
        key: const ValueKey<String>('recurrence-relaunch'),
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
      () => _occurrence(reloaded, seriesId, 3) != null,
      reason: 'third occurrence restored from backend',
    );
  });
}
