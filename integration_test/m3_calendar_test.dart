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
import 'package:anchor_app/features/capture/schedule_sheet.dart';
import 'package:anchor_app/features/capture/task_detail_page.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/features/capture/widgets/task_properties_card.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/search/search_page.dart';
import 'package:anchor_app/main.dart' as app;
import 'package:anchor_app/widgets/anchor_tab_item.dart';

/// M3 真机链路：日历展示真实任务 → 详情改期 → Upcoming 勾选 → 搜索 → 重启校验。
///
/// `flutter test integration_test/m3_calendar_test.dart -d simulator`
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

  testWidgets('M3 calendar reschedule, upcoming and search persist', (
    WidgetTester tester,
  ) async {
    expect(_email, isNotEmpty, reason: 'pass --dart-define=E2E_EMAIL');
    expect(_password, isNotEmpty, reason: 'pass --dart-define=E2E_PASSWORD');

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await app.main();
    await _login(tester);

    final TaskStore store = _store(tester);
    await _waitFor(tester, () => store.loaded, reason: 'task store first load');

    // 清掉上一次失败运行留下的同名任务，避免同一时格重叠导致命中旧卡片。
    for (final TaskData task in List<TaskData>.of(store.tasks)) {
      if (task.title.startsWith('M3 E2E ')) {
        await store.deleteTask(task.id);
      }
    }

    final String title = 'M3 E2E ${DateTime.now().microsecondsSinceEpoch}';
    final TaskData created = await store.createTask(
      title: title,
      scheduledOn: store.today,
      scheduledTime: '12:00',
      priority: 2,
    );
    final DateTime tomorrow = store.today.add(const Duration(days: 1));

    // 日历日视图默认在今天：全天任务应出现在当天条带里。
    await tester.tap(find.byKey(AnchorTabItem.keyFor(2)));
    await tester.pumpAndSettle();
    final Finder todayEntry = find.byKey(Key('calendar_entry_${created.id}'));
    await _waitForFinder(tester, todayEntry);
    await Scrollable.ensureVisible(tester.element(todayEntry), alignment: 0.4);
    await tester.pumpAndSettle();

    // 长按进详情，把日期改到明天。
    await tester.longPress(todayEntry);
    final Finder dateRow = find.descendant(
      of: find.byType(TaskPropertiesCard),
      matching: find.byIcon(Icons.calendar_today_outlined),
    );
    await _waitForFinder(tester, dateRow);
    await tester.tap(dateRow);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ScheduleSheet.tomorrowKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(CaptureSheetScaffold.doneKey));
    await _waitFor(
      tester,
      () => store.taskById(created.id)?.scheduledOn == tomorrow,
      reason: 'rescheduled task patched to tomorrow',
    );
    Navigator.of(tester.element(find.byType(TaskDetailPage))).pop();
    await tester.pumpAndSettle();
    expect(todayEntry, findsNothing);

    // 选明天后，任务从后端映射回日历。
    final String dayKey =
        'calendar_day_${tomorrow.year}_${tomorrow.month}_${tomorrow.day}';
    await tester.tap(find.byKey(Key(dayKey)));
    await tester.pumpAndSettle();
    await _waitForFinder(
      tester,
      find.byKey(Key('calendar_entry_${created.id}')),
    );

    // 真实搜索：从日历标题旁的搜索进入，结果来自任务库。
    await tester.tap(find.byKey(const Key('calendar_search')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('search_field')), title);
    await _waitForFinder(
      tester,
      find.textContaining(title, findRichText: true),
    );
    Navigator.of(tester.element(find.byType(SearchPage))).pop();
    await tester.pumpAndSettle();

    // Today 的 Upcoming 显示明天任务，勾选后写入后端并移除。
    await tester.tap(find.byKey(AnchorTabItem.keyFor(0)));
    await tester.pumpAndSettle();
    final Finder toggle = find.byKey(
      Key('today_upcoming_toggle_${created.id}'),
    );
    await _waitForFinder(tester, toggle);
    await Scrollable.ensureVisible(tester.element(toggle), alignment: 0.4);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await _waitFor(
      tester,
      () => store.taskById(created.id)!.done,
      reason: 'upcoming toggle completes through backend',
    );
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);

    // 重新构造 App，确认改期与完成状态都落在后端。
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      AnchorTodoApp(
        key: const ValueKey<String>('calendar-relaunch'),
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
    await _waitFor(tester, () {
      final TaskData? task = reloaded.taskById(created.id);
      return task != null && task.done && task.scheduledOn == tomorrow;
    }, reason: 'rescheduled and completed task restored from backend');
  });
}
