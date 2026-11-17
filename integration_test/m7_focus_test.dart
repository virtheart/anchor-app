import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/focus_api.dart';
import 'package:anchor_app/core/focus_store.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/auth/email_auth_page.dart';
import 'package:anchor_app/features/auth/password_login_page.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/capture/task_detail_page.dart';
import 'package:anchor_app/features/capture/widgets/capture_input.dart';
import 'package:anchor_app/features/capture/widgets/task_action_bar.dart';
import 'package:anchor_app/features/focus/focus_flow_page.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/profile/profile_page.dart';
import 'package:anchor_app/features/today/widgets/today_header.dart';
import 'package:anchor_app/main.dart' as app;
import 'package:anchor_app/widgets/anchor_tab_bar.dart';
import 'package:anchor_app/widgets/anchor_tab_item.dart';

/// M7 真机链路：登录 → 新任务 → 专注约一分钟 → 提前停止落库 →
/// 完成页显示服务端今日累计 → 个人页三项统计变为真实数据。
///
/// `flutter test integration_test/m7_focus_test.dart -d simulator
/// --dart-define=E2E_EMAIL=... --dart-define=E2E_PASSWORD=...`
const String _email = String.fromEnvironment('E2E_EMAIL');
const String _password = String.fromEnvironment('E2E_PASSWORD');
const String _prefix = 'M7 E2E ';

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

FocusStore _focus(WidgetTester tester) =>
    FocusStoreScope.of(tester.element(find.byType(HomePage)));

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

String _comma(int value) {
  final String digits = '$value';
  final StringBuffer out = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

String _focusValue(int minutes) =>
    minutes >= 60 ? '${minutes ~/ 60}h' : '${minutes}m';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('M7 real focus: record session and show real profile stats', (
    WidgetTester tester,
  ) async {
    expect(_email, isNotEmpty, reason: 'pass --dart-define=E2E_EMAIL');
    expect(_password, isNotEmpty, reason: 'pass --dart-define=E2E_PASSWORD');

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await app.main();
    await _login(tester);

    final TaskStore tasks = _tasks(tester);
    final FocusStore focus = _focus(tester);
    await _waitFor(tester, () => tasks.loaded, reason: 'task store first load');
    await _waitFor(
      tester,
      () => focus.summary != null,
      reason: 'focus summary first load',
    );
    final FocusSummaryData before = focus.summary!;

    // Capture → Inbox triage → Today，得到一张可专注的真实任务。
    final String title =
        '${_prefix}focus ${DateTime.now().microsecondsSinceEpoch}';
    await tester.tap(find.byKey(AnchorTabBar.captureKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(CaptureInput.fieldKey), title);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('capture_send')));
    await _waitFor(
      tester,
      () => tasks.tasks.any((TaskData task) => task.title == title),
      reason: 'captured task created through API',
    );
    final TaskData task = tasks.tasks.firstWhere(
      (TaskData item) => item.title == title,
    );
    ScaffoldMessenger.of(tester.element(find.byType(HomePage)))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();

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
          tasks.taskById(task.id)!.triaged &&
          tasks.taskById(task.id)!.isScheduledOn(tasks.today),
      reason: 'triage persisted',
    );

    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AnchorTabItem.keyFor(0)));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.text(title));

    // 详情 → F01 设置 → 开始专注。
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byType(TaskDetailPage));
    await tester.tap(find.byKey(TaskActionBar.focusKey));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byType(FocusFlowPage));
    await tester.tap(find.byKey(FocusFlowPage.startKey));
    await tester.pump();

    // 真实计时 65 秒后提前停止：按整分钟落库，至少 1 分钟。
    await Future<void>.delayed(const Duration(seconds: 65));
    await tester.pump();
    await tester.tap(find.byKey(FocusFlowPage.stopKey));
    await tester.pump();
    await _waitForFinder(tester, find.byKey(FocusFlowPage.completeDoneKey));

    await _waitFor(
      tester,
      () =>
          focus.summary != null &&
          focus.summary!.focusSessionsTotal == before.focusSessionsTotal + 1,
      reason: 'focus session recorded through API',
    );
    final FocusSummaryData after = focus.summary!;
    expect(after.focusMinutesTotal, greaterThan(before.focusMinutesTotal));
    expect(after.focusMinutesToday, greaterThan(before.focusMinutesToday));

    // 完成页今日累计来自服务端汇总，而不是本地假数字。
    final AppStrings s = AppStrings.of(
      tester.element(find.byType(FocusFlowPage)),
    );
    expect(
      find.text(s.focusGoalSummary(after.focusMinutesToday, 120)),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(TaskDetailPage), findsOneWidget);
    Navigator.of(tester.element(find.byType(TaskDetailPage))).pop();
    await tester.pumpAndSettle();

    // B01 头像 → L01 Profile：三项统计使用同一份服务端汇总。
    await tester.tap(find.byKey(TodayHeader.avatarKey));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byType(ProfilePage));
    await _waitFor(
      tester,
      () =>
          find.text(_focusValue(after.focusMinutesTotal)).evaluate().isNotEmpty,
      reason: 'profile focus stat rendered from server summary',
    );
    expect(find.text(_comma(after.tasksDone)), findsOneWidget);
    expect(find.text('${after.dayStreak}'), findsOneWidget);
  });
}
