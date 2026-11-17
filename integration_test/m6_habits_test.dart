import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/habit_api.dart';
import 'package:anchor_app/features/auth/email_auth_page.dart';
import 'package:anchor_app/features/auth/password_login_page.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/habits/habit_detail_page.dart';
import 'package:anchor_app/features/habits/habit_scope.dart';
import 'package:anchor_app/features/habits/habit_stats_page.dart';
import 'package:anchor_app/features/habits/habits_data.dart';
import 'package:anchor_app/features/habits/habits_page.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/main.dart' as app;
import 'package:anchor_app/widgets/anchor_tab_item.dart';

/// M6 真机链路：登录 → 新建习惯 → 打卡 → 详情（热力图 / 最近记录）→
/// 统计（Week / Month）→ 删除，全部走真实服务端并保持测试账号干净。
///
/// `flutter test integration_test/m6_habits_test.dart -d simulator
/// --dart-define=E2E_EMAIL=... --dart-define=E2E_PASSWORD=...`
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

HabitsStore _habits(WidgetTester tester) =>
    HabitStoreScope.of(tester.element(find.byType(HabitsPage)));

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

Future<void> _cleanup(HabitsStore store, String prefix) async {
  for (final Habit habit in List<Habit>.of(store.habits)) {
    if (habit.nameKey.startsWith(prefix)) {
      await store.removeHabit(habit.id);
    }
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('M6 real habits: create, check in, detail, stats, delete', (
    WidgetTester tester,
  ) async {
    expect(_email, isNotEmpty, reason: 'pass --dart-define=E2E_EMAIL');
    expect(_password, isNotEmpty, reason: 'pass --dart-define=E2E_PASSWORD');

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await app.main();
    await _login(tester);

    await tester.tap(find.byKey(AnchorTabItem.keyFor(3)));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byType(HabitsPage));
    final HabitsStore store = _habits(tester);
    await _waitFor(
      tester,
      () => store.loaded,
      reason: 'habit store first load',
    );
    await _cleanup(store, 'M6 E2E ');
    addTearDown(() => _cleanup(store, 'M6 E2E '));

    final AppStrings s = AppStrings.of(tester.element(find.byType(HabitsPage)));
    final String name = 'M6 E2E read ${DateTime.now().microsecondsSinceEpoch}';

    // 新建：默认模板是 Read 20 pages，只改名字。
    await tester.tap(find.byKey(const Key('habits_new')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('new_habit_name')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('new_habit_name')), name);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('new_habit_start')));
    await _waitFor(
      tester,
      () => store.habits.any((Habit h) => h.nameKey == name),
      reason: 'habit created',
    );
    await tester.pumpAndSettle();

    Habit habit = store.habits.firstWhere((Habit h) => h.nameKey == name);
    expect(habit.goal, 20);
    expect(habit.done, isFalse);
    expect(habit.heatmap.length, 35);
    expect(find.text(name), findsOneWidget);

    // 打卡：圆环 → 弹层 +5 × 4 → 保存。
    await tester.tap(find.byKey(Key('habit_toggle_${habit.id}')));
    await tester.pumpAndSettle();
    for (int i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const Key('checkin_plus')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const Key('checkin_save')));
    await _waitFor(
      tester,
      () => store.byId(habit.id)?.done ?? false,
      reason: 'check-in saved',
    );
    await tester.pumpAndSettle();

    habit = store.byId(habit.id)!;
    expect(habit.progress, 20);
    expect(habit.streak, greaterThanOrEqualTo(1));
    expect(habit.logs, isNotEmpty);
    expect(habit.logs.first.value, 20);

    // 详情：热力图卡片与今天那条记录。
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byType(HabitDetailPage));
    expect(find.text(s.habitLast5Weeks), findsOneWidget);
    expect(find.text(s.todayTag), findsOneWidget);
    expect(find.text('20 ${s.habitUnit('pages')}'), findsOneWidget);

    Navigator.of(tester.element(find.byType(HabitDetailPage))).pop();
    await tester.pumpAndSettle();

    // 统计：真实完成率替换示例数字，Week / Month 都有数据。
    await tester.tap(find.byKey(const Key('habits_stats')));
    await tester.pump();
    await _waitForFinder(tester, find.byType(HabitStatsPage));
    // 统计页有无限旋转的加载圈，不能用 pumpAndSettle。
    await _waitFor(
      tester,
      () => store.statsFor(HabitStatsRange.month) != null,
      timeout: const Duration(seconds: 20),
      reason:
          'habit stats loaded (loading=${store.statsLoading}, '
          'failed=${store.statsFailed})',
    );
    final HabitStatsRangeData month = store.statsFor(HabitStatsRange.month)!;
    await _waitForFinder(
      tester,
      find.byKey(const Key('habit_stats_value')),
      timeout: const Duration(seconds: 10),
    );
    expect(_statsValue(tester), '${month.completion}%');

    await tester.tap(find.text(s.habitRangeWeek));
    await tester.pumpAndSettle();
    final HabitStatsRangeData week = store.statsFor(HabitStatsRange.week)!;
    expect(_statsValue(tester), '${week.completion}%');

    Navigator.of(tester.element(find.byType(HabitStatsPage))).pop();
    await tester.pumpAndSettle();

    // 删除：详情右上「…」→ 确认，列表与服务端同时消失。
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byType(HabitDetailPage));
    await tester.tap(find.byKey(const Key('habit_more')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.habitDelete));
    await _waitFor(
      tester,
      () => store.byId(habit.id) == null,
      reason: 'habit deleted',
    );
    await tester.pumpAndSettle();
    expect(find.byType(HabitsPage), findsOneWidget);
    expect(find.text(name), findsNothing);
  });
}

String? _statsValue(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('habit_stats_value'))).data;
