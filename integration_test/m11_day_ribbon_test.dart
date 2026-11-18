import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/focus_store.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/auth/email_auth_page.dart';
import 'package:anchor_app/features/auth/password_login_page.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/today/widgets/day_ribbon.dart';
import 'package:anchor_app/features/today/widgets/day_ribbon_data.dart';
import 'package:anchor_app/main.dart' as app;

/// M11 真机链路：设置 / 引导里的工作时间驱动「你的一天」与日历，
/// 会议标签画会议块，专注会话画专注块。
///
/// `flutter test integration_test/m11_day_ribbon_test.dart -d device-id
/// --dart-define=E2E_EMAIL=... --dart-define=E2E_PASSWORD=...
/// --dart-define=ANCHOR_API_BASE_URL=http://127.0.0.1:8000/api`
const String _email = String.fromEnvironment('E2E_EMAIL');
const String _password = String.fromEnvironment('E2E_PASSWORD');
const String _prefix = 'M11 E2E ';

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

FocusStore _focus(WidgetTester tester) =>
    FocusStoreScope.of(tester.element(find.byType(HomePage)));

DayRibbonData _ribbon(WidgetTester tester) =>
    tester.widget<DayRibbon>(find.byType(DayRibbon)).data;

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

int _hourOf(String? value) =>
    parseClockTime(value)?.hour ?? -1;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('M11 real day ribbon: profile hours, meeting label, focus block', (
    WidgetTester tester,
  ) async {
    expect(_email, isNotEmpty, reason: 'pass --dart-define=E2E_EMAIL');
    expect(_password, isNotEmpty, reason: 'pass --dart-define=E2E_PASSWORD');

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await app.main();
    await _login(tester);

    final AuthRepository auth = _auth(tester);
    final TaskStore tasks = _tasks(tester);
    final FocusStore focus = _focus(tester);
    await _waitFor(tester, () => tasks.loaded, reason: 'task store first load');
    await _waitFor(
      tester,
      () => focus.summary != null,
      reason: 'focus summary first load',
    );
    await _waitForFinder(tester, find.byType(DayRibbon));

    final String originalStart = auth.profile!.workStart;
    final String originalEnd = auth.profile!.workEnd;

    // 1) 改工作时间 → 服务端档案 → 时间条窗口。
    await auth.updateProfilePreferences(
      const ProfilePreferencesUpdate(workStart: '08:00', workEnd: '20:00'),
    );
    expect(_hourOf(auth.profile!.workStart), 8);
    expect(_hourOf(auth.profile!.workEnd), 20);
    await tester.pumpAndSettle();
    // 工作时间是默认范围；当天已有超出范围的任务时窗口会向外扩张。
    expect(_ribbon(tester).windowStart.hour, lessThanOrEqualTo(8));
    expect(_ribbon(tester).windowEnd.hour, greaterThanOrEqualTo(20));

    // 2) 会议标签的任务 → 会议块（真实 API 落库）。
    final DateTime today = tasks.today;
    final String title =
        '${_prefix}sync ${DateTime.now().microsecondsSinceEpoch}';
    final TaskData task = await tasks.createTask(
      title: title,
      scheduledOn: today,
      scheduledTime: '14:00',
      durationMinutes: 45,
      isTriaged: true,
      labels: const <String>['会议'],
    );
    await _waitFor(
      tester,
      () => _ribbon(tester).blocks.any(
        (DayRibbonBlock block) =>
            block.kind == DayRibbonKind.meeting && block.start.hour == 14,
      ),
      reason: 'meeting block rendered from task label',
    );
    expect(_ribbon(tester).meetingCount, greaterThanOrEqualTo(1));

    // 3) 专注会话 → 专注块。窗口先放宽到全天，避免测试时刻落在工作时间外。
    await auth.updateProfilePreferences(
      const ProfilePreferencesUpdate(workStart: '00:00', workEnd: '23:59'),
    );
    await tester.pumpAndSettle();
    await focus.recordSession(taskId: task.id, minutes: 1);
    await _waitFor(
      tester,
      () => _ribbon(tester).focusMinutes >= 1,
      reason: 'focus block rendered from today session',
    );

    // 4) 还原档案，避免污染账号基线。
    await auth.updateProfilePreferences(
      ProfilePreferencesUpdate(
        workStart: originalStart,
        workEnd: originalEnd,
      ),
    );
    expect(_hourOf(auth.profile!.workStart), _hourOf(originalStart));
  });
}
