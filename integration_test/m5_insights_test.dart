import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/insights_api.dart';
import 'package:anchor_app/core/insights_store.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/auth/email_auth_page.dart';
import 'package:anchor_app/features/auth/password_login_page.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/insights/completed_log_page.dart';
import 'package:anchor_app/features/insights/trends_page.dart';
import 'package:anchor_app/features/insights/weekly_insights_page.dart';
import 'package:anchor_app/features/profile/profile_page.dart';
import 'package:anchor_app/features/today/widgets/today_header.dart';
import 'package:anchor_app/main.dart' as app;

/// M5 真机链路：完成三件任务 → 服务端聚合 → Profile → I01 周洞察 →
/// I03 完成记录（搜索）→ I02 趋势，全部读同一份真实数据。
///
/// `flutter test integration_test/m5_insights_test.dart -d simulator`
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

  testWidgets('M5 completions flow into weekly insights, log and trends', (
    WidgetTester tester,
  ) async {
    expect(_email, isNotEmpty, reason: 'pass --dart-define=E2E_EMAIL');
    expect(_password, isNotEmpty, reason: 'pass --dart-define=E2E_PASSWORD');

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await app.main();
    await _login(tester);

    final TaskStore store = _store(tester);
    await _waitFor(tester, () => store.loaded, reason: 'task store first load');

    // 清掉失败运行留下的同名任务，标题带时间戳，避免干扰断言。
    for (final TaskData task in List<TaskData>.of(store.tasks)) {
      if (task.title.startsWith('M5 E2E ')) {
        await store.deleteTask(task.id);
      }
    }
    addTearDown(() async {
      for (final TaskData task in List<TaskData>.of(store.tasks)) {
        if (task.title.startsWith('M5 E2E ')) {
          await store.deleteTask(task.id);
        }
      }
    });

    final DateTime now = DateTime.now();
    final String suffix = '${now.microsecondsSinceEpoch}';
    final List<String> titles = <String>[
      'M5 E2E scope $suffix',
      'M5 E2E review $suffix',
      'M5 E2E wrap $suffix',
    ];

    final List<TaskData> created = <TaskData>[];
    for (final String title in titles) {
      final TaskData task = await store.createTask(
        title: title,
        scheduledOn: DateTime(now.year, now.month, now.day),
        todayGroup: 'top3',
        priority: 2,
        isTriaged: true,
      );
      created.add(task);
      await store.setDone(task.id, true);
    }

    final InsightsStore insights = InsightsScope.of(
      tester.element(find.byType(HomePage)),
    );
    await insights.refreshWeeks();
    await insights.refreshCompletions();
    await insights.refreshTrends();

    expect(insights.weeks, isNotEmpty);
    final InsightsWeekData week = insights.weeks.first;
    expect(week.tasksDone, greaterThanOrEqualTo(3));
    expect(week.days.fold<int>(0, (int a, int b) => a + b), week.tasksDone);
    for (final String title in titles) {
      expect(
        insights.completions.map((InsightsCompletionData c) => c.title),
        contains(title),
      );
    }
    final InsightsTrendsData trends = insights.trends!;
    expect(trends.period(InsightsPeriod.threeMonths).counts, isNotEmpty);
    expect(trends.period(InsightsPeriod.threeMonths).heat.length, 5);

    // Today 头像 → Profile，滚动到 I01 入口。
    await tester.tap(find.byKey(TodayHeader.avatarKey));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    final AppStrings s = AppStrings.of(
      tester.element(find.byType(ProfilePage)),
    );
    await tester.dragUntilVisible(
      find.text(s.profileInsights),
      find.byType(ProfilePage),
      const Offset(0, -240),
    );
    await tester.tap(find.text(s.profileInsights));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byType(WeeklyInsightsPage));

    // 卡片上的数字和服务端聚合一致。
    expect(
      find.descendant(
        of: find.byKey(WeeklyInsightsPage.tasksDoneCardKey),
        matching: find.text('${week.tasksDone}'),
      ),
      findsOneWidget,
    );

    // I01 → I03：完成记录里能找到刚完成的三条。
    await tester.tap(find.byKey(WeeklyInsightsPage.tasksDoneCardKey));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byType(CompletedLogPage));
    for (final String title in titles) {
      await _waitForFinder(
        tester,
        find.text(title),
        timeout: const Duration(seconds: 20),
      );
    }

    // 搜索按标题过滤。
    await tester.tap(find.byKey(CompletedLogPage.searchKey));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(CompletedLogPage.searchFieldKey),
      'review $suffix',
    );
    await tester.pumpAndSettle();
    expect(find.text(titles[1]), findsOneWidget);
    expect(find.text(titles[0]), findsNothing);
    await tester.tap(find.byKey(CompletedLogPage.searchClearKey));
    await tester.pumpAndSettle();
    expect(find.text(titles[0]), findsOneWidget);

    // 回到 I01，再进 I02；热力图来自同一份周完成数据。
    Navigator.of(tester.element(find.byType(CompletedLogPage))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(WeeklyInsightsPage.tasksByDayKey));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byType(TrendsPage));
    final AppStrings strings = AppStrings.of(
      tester.element(find.byType(TrendsPage)),
    );
    expect(find.text(strings.insightsWhen), findsOneWidget);
    expect(find.text(strings.insightsTasksPerWeek), findsOneWidget);

    // 收尾：回到首页并删掉本次任务，测试账号保持干净。
    Navigator.of(tester.element(find.byType(TrendsPage)))
        .popUntil((Route<dynamic> route) => route.isFirst);
    await tester.pumpAndSettle();
    final TaskStore reloaded = _store(tester);
    for (final TaskData task in created) {
      if (reloaded.taskById(task.id) != null) {
        await reloaded.deleteTask(task.id);
      }
    }
    insights.bindUser(null);
  });
}
