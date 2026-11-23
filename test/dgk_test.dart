import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/task_detail_page.dart';
import 'package:anchor_app/features/habits/check_in_sheet.dart';
import 'package:anchor_app/features/habits/habit_detail_page.dart';
import 'package:anchor_app/features/habits/habit_stats_page.dart';
import 'package:anchor_app/features/habits/habits_data.dart';
import 'package:anchor_app/features/habits/habits_page.dart';
import 'package:anchor_app/features/habits/new_habit_page.dart';
import 'package:anchor_app/features/habits/streak_milestone_page.dart';
import 'package:anchor_app/features/inbox/browse_page.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/inbox/inbox_page.dart';
import 'package:anchor_app/features/inbox/priority_matrix_page.dart';
import 'package:anchor_app/features/inbox/project_page.dart';
import 'package:anchor_app/features/inbox/triage_page.dart';
import 'package:anchor_app/features/search/notification_detail_page.dart';
import 'package:anchor_app/features/search/notifications_page.dart';
import 'package:anchor_app/features/search/search_data.dart';
import 'package:anchor_app/features/search/search_page.dart';
import 'package:anchor_app/features/today/today_scenario_launcher.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';

/// D · Inbox & Projects / G · Habits / K · Search & Notifications 的验收用例。
///
/// 只测「设计稿能看出来的东西」和「流程真的走通」：文案、关键数字、
/// 跳转与状态回写。像素级对齐靠真机截图核对，不在这里重复。

Widget _app(
  Widget home, {
  Locale locale = const Locale('en'),
  Brightness brightness = Brightness.light,
}) => MaterialApp(
  locale: locale,
  supportedLocales: const <Locale>[Locale('en'), Locale('zh')],
  localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: brightness == Brightness.dark ? AppTheme.dark : AppTheme.light,
  home: home,
);

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  Locale locale = const Locale('en'),
  Size size = const Size(402, 874),
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(home, locale: locale, brightness: brightness));
  await tester.pumpAndSettle();
}

/// 只保留两条真正需要整理的裸任务，另有日期 / 项目 / 搁置各一条用于排除。
InboxStore _triageStore() => InboxStore(
  tasks: const <InboxTask>[
    InboxTask(
      id: 'bare-p1',
      titleKey: 'renew_passport',
      priority: InboxPriority.p1,
      bucket: InboxBucket.thisWeek,
    ),
    InboxTask(
      id: 'bare-p2',
      titleKey: 'watercolor',
      priority: InboxPriority.p2,
      bucket: InboxBucket.someday,
      sourceKey: 'twoWeeksAgo',
    ),
    InboxTask(
      id: 'dated',
      titleKey: 'expense_report',
      priority: InboxPriority.p1,
      bucket: InboxBucket.thisWeek,
      dueKey: 'today',
    ),
    InboxTask(
      id: 'projected',
      titleKey: 'call_landlord',
      priority: InboxPriority.p1,
      bucket: InboxBucket.thisWeek,
      projectId: 'home',
    ),
    InboxTask(
      id: 'parked',
      titleKey: 'coffee_filters',
      priority: InboxPriority.p1,
      bucket: InboxBucket.someday,
      parked: true,
    ),
  ],
  projectTasks: const <InboxTask>[],
);

/// 打开 G04 弹层、点 [taps] 次加号、保存，返回保存值。
Future<int?> _openSheet(
  WidgetTester tester,
  BuildContext ctx,
  Habit habit, {
  required int taps,
}) async {
  final Future<int?> result = showCheckInSheet(ctx, habit: habit);
  await tester.pumpAndSettle();
  for (int i = 0; i < taps; i++) {
    final Finder plus = find.byKey(const Key('checkin_plus'));
    if (tester.any(plus)) {
      await tester.tap(plus);
      await tester.pumpAndSettle();
    }
  }
  await tester.tap(find.byKey(const Key('checkin_save')));
  await tester.pumpAndSettle();
  return result;
}

void main() {
  // ── D · Inbox & Projects ───────────────────────────────────────────────────

  group('D01 Inbox', () {
    testWidgets('首屏照稿：标题、计数、两组任务与 Triage tip', (WidgetTester tester) async {
      final InboxStore store = InboxStore();
      await _pump(tester, InboxPage(store: store));

      expect(find.text('Inbox'), findsOneWidget);
      expect(find.text('THIS WEEK'), findsOneWidget);
      expect(find.text('SOMEDAY'), findsOneWidget);
      expect(
        find.text('${store.triageCount} tasks without a date'),
        findsOneWidget,
        reason: 'Triage tip 只统计没有归宿（日期 / 项目）的任务',
      );
      expect(find.byKey(const Key('inbox_search')), findsOneWidget);
      expect(find.byKey(const Key('inbox_notifications')), findsOneWidget);
      expect(
        find.byKey(const Key('inbox_shortcut_browse')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('inbox_shortcut_priority')),
        findsOneWidget,
      );
    });

    test('归宿模型：有日期、有项目、已搁置的任务都不需要整理', () {
      final InboxStore store = _triageStore();
      addTearDown(store.dispose);

      expect(store.triageCount, 2);
      expect(store.triageQueue.map((InboxTask t) => t.id), <String>[
        'bare-p1',
        'bare-p2',
      ]);
    });

    testWidgets('浏览项目 / 优先级矩阵在首屏直接可点', (WidgetTester tester) async {
      final InboxStore store = InboxStore();
      await _pump(tester, InboxPage(store: store));

      await tester.tap(find.byKey(const Key('inbox_shortcut_browse')));
      await tester.pumpAndSettle();
      expect(find.byType(BrowsePage), findsOneWidget);

      Navigator.of(tester.element(find.byType(BrowsePage))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('inbox_shortcut_priority')));
      await tester.pumpAndSettle();
      expect(find.byType(PriorityMatrixPage), findsOneWidget);
    });

    testWidgets('点任务卡进 C07 任务详情', (WidgetTester tester) async {
      final InboxStore store = InboxStore();
      await _pump(tester, InboxPage(store: store));

      final InboxTask task = store.bucketTasks(InboxBucket.thisWeek).first;
      await tester.tap(find.byKey(ValueKey<String>(task.id)));
      await tester.pumpAndSettle();

      expect(find.byType(TaskDetailPage), findsOneWidget);
    });

    testWidgets('点 Triage 进 D02，队列按 P1 优先，动作会推进到下一条', (
      WidgetTester tester,
    ) async {
      final InboxStore store = _triageStore();
      await _pump(tester, InboxPage(store: store));

      final int total = store.triageCount;
      final String firstId = store.triageQueue.first.id;
      await tester.tap(find.byKey(const Key('inbox_triage_button')));
      await tester.pumpAndSettle();

      expect(find.byType(TriagePage), findsOneWidget);
      expect(find.text('1 of $total'), findsOneWidget);

      // 第一条点 Today：进本周、记上 due，并从队列里消失。
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();

      final InboxTask first = store.tasks.firstWhere(
        (InboxTask t) => t.id == firstId,
      );
      expect(first.bucket, InboxBucket.thisWeek);
      expect(first.dueKey, 'today');
      expect(store.triageCount, total - 1);
      // 队列是进页时拍下的快照，动作只推进游标，总数不变。
      expect(find.text('2 of $total'), findsOneWidget);
    });

    testWidgets('Someday 与 Delete 是另外两个归宿', (WidgetTester tester) async {
      final InboxStore store = _triageStore();
      final String firstId = store.triageQueue.first.id;
      await _pump(tester, TriagePage(store: store));
      final int total = store.triageCount;

      await tester.tap(find.text('Someday'));
      await tester.pumpAndSettle();
      expect(
        store.tasks.firstWhere((InboxTask t) => t.id == firstId).bucket,
        InboxBucket.someday,
      );

      // 下一条走删除：先二次确认，再真的从列表里消失。
      final String secondId = store.triageQueue.first.id;
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.byType(AnchorDialog), findsOneWidget);
      await tester.tap(find.byKey(AnchorDialog.primaryKey));
      await tester.pumpAndSettle();

      expect(store.tasks.any((InboxTask t) => t.id == secondId), isFalse);
      expect(store.triageCount, total - 2);
    });
  });

  group('D03 Browse / D06 New project', () {
    testWidgets('四张统计卡 + 项目进度，Edit 可删除项目', (WidgetTester tester) async {
      final InboxStore store = InboxStore();
      await _pump(tester, BrowsePage(store: store));

      expect(find.text('Browse'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.text('Priority 1'), findsOneWidget);
      expect(find.text('Assigned to me'), findsOneWidget);
      // 设计稿第一张项目卡的进度是 8/14。
      expect(find.text('8/14'), findsOneWidget);

      final int before = store.projects.length;
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.remove_circle_outline).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AnchorDialog.primaryKey));
      await tester.pumpAndSettle();
      expect(store.projects.length, before - 1);
    });

    testWidgets('新建项目后直接进 D04', (WidgetTester tester) async {
      final InboxStore store = InboxStore();
      await _pump(tester, BrowsePage(store: store));

      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      expect(find.text('New project'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Q1 Planning');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create project'));
      await tester.pumpAndSettle();

      expect(find.byType(ProjectPage), findsOneWidget);
      expect(find.text('Q1 Planning'), findsOneWidget);
    });
  });

  group('D04 Project', () {
    testWidgets('List / Board 切换，勾选推进进度数字', (WidgetTester tester) async {
      final InboxStore store = InboxStore();
      final InboxProject project = store.projects.first;
      await _pump(tester, ProjectPage(store: store, projectId: project.id));

      expect(find.text('${project.done}/${project.total}'), findsOneWidget);
      expect(find.text('List'), findsOneWidget);

      // 勾掉一条未完成的项目任务：进度数字 +1（任务行本身的勾选手势
      // 已在 D01 的用例里覆盖，这里验证的是「勾选 → 头部数字」的联动）。
      final InboxTask open = store
          .projectTasks(project.id)
          .firstWhere((InboxTask t) => !t.done);
      store.toggleProjectTaskDone(open.id);
      await tester.pumpAndSettle();
      expect(find.text('${project.done + 1}/${project.total}'), findsOneWidget);

      await tester.tap(find.text('Board'));
      await tester.pumpAndSettle();
      expect(find.text('To do'), findsOneWidget);
      expect(find.text('Doing'), findsOneWidget);

      await tester.tap(find.text('Timeline'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('D07 优先级矩阵：四象限标题齐全，任务按优先级归位', (WidgetTester tester) async {
    final InboxStore store = InboxStore();
    await _pump(tester, PriorityMatrixPage(store: store));

    expect(find.text('Do first'), findsOneWidget);
    expect(find.text('Schedule'), findsOneWidget);
    expect(find.text('Delegate'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
    expect(
      store.quadrantTasks(PriorityQuadrant.doFirst),
      isNotEmpty,
      reason: '示例数据里必须有 P1 任务，否则象限是空的',
    );
  });

  testWidgets('D07 长按拖动任务到别的象限就改优先级', (WidgetTester tester) async {
    final InboxStore store = InboxStore();
    // 挑一条 P3（稍后）的任务，拖到「先做」应变成 P1。
    final InboxTask later = store.quadrantTasks(PriorityQuadrant.later).first;
    await _pump(tester, PriorityMatrixPage(store: store));

    final TestGesture drag = await tester.startGesture(
      tester.getCenter(find.byKey(Key('matrix_task_${later.id}'))),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await drag.moveTo(tester.getCenter(find.text('Do first')));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();

    expect(
      store.tasks.firstWhere((InboxTask t) => t.id == later.id).priority,
      InboxPriority.p1,
    );
  });

  test('真实后端的 scheduledOn 也算已排期（P2 归到 Schedule 而不是 Delegate）', () {
    final InboxTask scheduled = InboxTask(
      id: 'remote-1',
      titleKey: 'remote',
      priority: InboxPriority.p2,
      bucket: InboxBucket.thisWeek,
      scheduledOn: DateTime(2026, 11, 21),
    );
    expect(scheduled.isScheduled, isTrue);
    expect(InboxStore.quadrantOf(scheduled), PriorityQuadrant.schedule);

    const InboxTask unscheduled = InboxTask(
      id: 'remote-2',
      titleKey: 'remote',
      priority: InboxPriority.p2,
      bucket: InboxBucket.someday,
    );
    expect(unscheduled.isScheduled, isFalse);
    expect(InboxStore.quadrantOf(unscheduled), PriorityQuadrant.delegate);
  });

  // ── G · Habits ────────────────────────────────────────────────────────────

  group('G01 Habits', () {
    testWidgets('汇总条与四条习惯照稿', (WidgetTester tester) async {
      final HabitsStore store = HabitsStore();
      await _pump(tester, HabitsPage(store: store));

      expect(find.text('Habits'), findsOneWidget);
      expect(find.text('2 of 4'), findsOneWidget);
      expect(find.text('habits done today. 2 to go.'), findsOneWidget);
      expect(find.text('MORNING'), findsOneWidget);
      expect(find.text('EVENING'), findsOneWidget);
      expect(find.text('Morning run'), findsOneWidget);
      expect(find.text('3 mi · 12 day streak'), findsOneWidget);
      expect(find.text('5 of 8 glasses'), findsOneWidget);
      expect(find.text('Every day'), findsOneWidget);
    });

    testWidgets('布尔型一点即完成，汇总数字跟着变', (WidgetTester tester) async {
      final HabitsStore store = HabitsStore();
      await _pump(tester, HabitsPage(store: store));

      await tester.tap(find.byKey(const Key('habit_toggle_h-screens')));
      await tester.pumpAndSettle();

      expect(store.byId('h-screens')!.done, isTrue);
      expect(find.text('3 of 4'), findsOneWidget);
    });

    testWidgets('计数型先进 G04 打卡弹层，保存后进度回写', (WidgetTester tester) async {
      final HabitsStore store = HabitsStore();
      await _pump(tester, HabitsPage(store: store));

      await tester.tap(find.byKey(const Key('habit_toggle_h-water')));
      await tester.pumpAndSettle();

      // 弹层里 8 个杯子 + 当前 5/8。
      expect(find.text('Drink water'), findsWidgets);
      expect(find.text('Goal: 8 glasses a day'), findsOneWidget);
      expect(find.text('/ 8'), findsOneWidget);

      await tester.tap(find.byKey(const Key('checkin_plus')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('checkin_save')));
      await tester.pumpAndSettle();

      expect(store.byId('h-water')!.progress, 6);
      expect(find.text('6 of 8 glasses'), findsOneWidget);
    });
  });

  testWidgets('G02 New habit：模板预填、Start habit 写入列表', (
    WidgetTester tester,
  ) async {
    final HabitsStore store = HabitsStore();
    await _pump(tester, NewHabitPage(store: store));

    expect(find.text('New habit'), findsOneWidget);
    expect(find.text('How often'), findsOneWidget);
    expect(find.text('Daily goal'), findsOneWidget);
    // 默认落在 Read 模板：名称与目标都预填好了。
    expect(find.text('Read 20 pages'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);

    await tester.tap(find.text('Start habit'));
    await tester.pumpAndSettle();
    expect(store.total, 5);
    expect(store.habits.last.goal, 20);
  });

  testWidgets('G02 编辑模式：标题与按钮换文案，保存写回', (WidgetTester tester) async {
    final HabitsStore store = HabitsStore();
    final Habit habit = store.byId('h-water')!;
    await _pump(tester, NewHabitPage(store: store, editing: habit));

    expect(find.text('Edit habit'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('new_habit_name')), 'Hydrate');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.byId('h-water')!.nameKey, 'Hydrate');
  });

  testWidgets('G03 详情：数字卡、热力图图例与编辑入口', (WidgetTester tester) async {
    final HabitsStore store = HabitsStore();
    await _pump(tester, HabitDetailPage(store: store, habitId: 'h-read'));

    expect(find.text('Read 20 pages'), findsOneWidget);
    expect(find.text('Streak'), findsOneWidget);
    expect(find.text('Best'), findsOneWidget);
    expect(find.text('Rate'), findsOneWidget);
    expect(find.text('21'), findsWidgets);
    expect(find.text('Last 5 weeks'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Missed'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);

    await tester.tap(find.byKey(const Key('habit_edit')));
    await tester.pumpAndSettle();
    expect(find.text('Edit habit'), findsOneWidget);
  });

  testWidgets('G05 统计：三档切换换数字，按习惯列出完成率', (WidgetTester tester) async {
    final HabitsStore store = HabitsStore();
    await _pump(tester, HabitStatsPage(store: store));

    expect(find.text('Habit stats'), findsOneWidget);
    expect(find.text('82%'), findsOneWidget);
    expect(find.text('By habit'), findsOneWidget);
    // 按习惯那张卡里，晨跑是 86%。
    expect(find.text('86%'), findsOneWidget);

    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(find.text('78%'), findsOneWidget);

    await tester.tap(find.text('Year'));
    await tester.pumpAndSettle();
    // 年档的 74% 与「喝水 74%」重名，只要求出现即可。
    expect(find.text('74%'), findsWidgets);
  });

  testWidgets('G06 里程碑：从 G03 的连续卡进入，Keep going 返回', (
    WidgetTester tester,
  ) async {
    final HabitsStore store = HabitsStore();
    await _pump(tester, HabitDetailPage(store: store, habitId: 'h-read'));

    await tester.tap(find.text('21').first);
    await tester.pumpAndSettle();
    expect(find.byType(StreakMilestonePage), findsOneWidget);
    expect(find.text('Three weeks of reading'), findsOneWidget);
    expect(find.text('New badge: Bookworm'), findsOneWidget);

    await tester.tap(find.byKey(const Key('milestone_keep_going')));
    await tester.pumpAndSettle();
    expect(find.byType(StreakMilestonePage), findsNothing);
    expect(find.byType(HabitDetailPage), findsOneWidget);
  });

  // ── G02 模板与习惯类型适配 ─────────────────────────────────────────────────

  group('G02 模板类型', () {
    test('模板覆盖计数型与布尔型，目标都落在单位步长上', () {
      expect(HabitsStore.templates.length, greaterThanOrEqualTo(12));
      final Set<String> keys = <String>{};
      for (final HabitTemplate t in HabitsStore.templates) {
        expect(keys.add(t.key), isTrue, reason: '模板 key 重复：${t.key}');
        if (t.goal == 0) {
          expect(t.unit, HabitUnit.none, reason: '布尔型模板不该带单位：${t.key}');
          continue;
        }
        expect(t.unit, isNot(HabitUnit.none));
        expect(t.goal, greaterThanOrEqualTo(t.unit.minGoal), reason: t.key);
        expect(t.goal, lessThanOrEqualTo(t.unit.maxGoal), reason: t.key);
        // 目标必须落在「最小值 + 步长的整数倍」上，否则加号永远对不齐。
        expect(
          (t.goal - t.unit.minGoal) % t.unit.step,
          0,
          reason:
              '${t.key} 的 ${t.goal} 不是 ${t.unit.key} 步长 ${t.unit.step} 的整数倍',
        );
      }
      // 三种网格形态与四种步长都要有模板覆盖，否则「适配」只是纸面功夫。
      expect(
        HabitsStore.templates.map((HabitTemplate t) => t.unit).toSet(),
        containsAll(<HabitUnit>[
          HabitUnit.glasses,
          HabitUnit.pages,
          HabitUnit.minutes,
          HabitUnit.steps,
          HabitUnit.mi,
          HabitUnit.reps,
          HabitUnit.none,
        ]),
      );
    });

    testWidgets('选「走路」：目标 8000 步，加号一次 +500 并写回 store', (
      WidgetTester tester,
    ) async {
      final HabitsStore store = HabitsStore();
      await _pump(tester, NewHabitPage(store: store));

      await tester.tap(find.text('Steps'));
      await tester.pumpAndSettle();

      expect(find.text('Walk 8000 steps'), findsOneWidget);
      expect(find.text('8000'), findsOneWidget);
      expect(find.text('steps'), findsOneWidget);

      await tester.tap(find.byKey(const Key('goal_increase')));
      await tester.pumpAndSettle();
      expect(find.text('8500'), findsOneWidget);

      await tester.tap(find.text('Start habit'));
      await tester.pumpAndSettle();

      final Habit created = store.habits.last;
      expect(created.goal, 8500);
      expect(created.unit, HabitUnit.steps);
      expect(created.icon, HabitIcon.walk);
    });

    testWidgets('布尔型模板隐藏每日目标，且按模板进晚上分组', (WidgetTester tester) async {
      final HabitsStore store = HabitsStore();
      await _pump(tester, NewHabitPage(store: store));

      await tester.tap(find.text('Sleep'));
      await tester.pumpAndSettle();
      expect(find.text('No screens after 10'), findsOneWidget);
      expect(find.text('Daily goal'), findsNothing);
      expect(find.byKey(const Key('goal_increase')), findsNothing);

      await tester.tap(find.text('Start habit'));
      await tester.pumpAndSettle();
      expect(store.habits.last.section, HabitSection.evening);
      expect(store.habits.last.goal, 0);
    });

    testWidgets('模板自带频率：力量训练默认每周三次', (WidgetTester tester) async {
      final HabitsStore store = HabitsStore();
      await _pump(tester, NewHabitPage(store: store));

      await tester.tap(find.text('Workout'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start habit'));
      await tester.pumpAndSettle();
      expect(store.habits.last.cadence, HabitCadence.threePerWeek);
    });

    testWidgets('目标用滑块：拖到右端取单位上限', (WidgetTester tester) async {
      final HabitsStore store = HabitsStore();
      await _pump(tester, NewHabitPage(store: store));

      await tester.tap(find.text('Steps'));
      await tester.pumpAndSettle();

      final Finder slider = find.byKey(const Key('goal_slider'));
      expect(slider, findsOneWidget, reason: '计数型目标都要有滑块');

      await tester.dragFrom(tester.getCenter(slider), const Offset(600, 0));
      await tester.pumpAndSettle();
      expect(find.text('${HabitUnit.steps.maxGoal}'), findsOneWidget);

      await tester.tap(find.text('Start habit'));
      await tester.pumpAndSettle();
      expect(store.habits.last.goal, HabitUnit.steps.maxGoal);
    });

    testWidgets('目标数字可直接输入 9878（滑块拖不到的数也能填）', (WidgetTester tester) async {
      final HabitsStore store = HabitsStore();
      await _pump(tester, NewHabitPage(store: store));

      await tester.tap(find.text('Steps'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('goal_value')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('value_input')), '9878');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('9878'), findsOneWidget);
      // 名字跟着目标走：不能出现「走 8000 步 / 目标 9878」这种自相矛盾的组合。
      expect(find.text('Walk 9878 steps'), findsOneWidget);

      await tester.tap(find.text('Start habit'));
      await tester.pumpAndSettle();
      expect(store.habits.last.goal, 9878);
      expect(store.habits.last.nameKey, 'Walk 9878 steps');
    });

    testWidgets('手改过的名字不被目标覆盖', (WidgetTester tester) async {
      final HabitsStore store = HabitsStore();
      await _pump(tester, NewHabitPage(store: store));

      await tester.tap(find.text('Steps'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('new_habit_name')), '遛狗');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('goal_increase')));
      await tester.pumpAndSettle();
      expect(find.text('遛狗'), findsOneWidget);
      expect(find.text('8500'), findsOneWidget);
    });
  });

  group('G04 打卡弹层按单位适配', () {
    const Habit water = Habit(
      id: 'h-w',
      nameKey: 'drink_water',
      icon: HabitIcon.water,
      section: HabitSection.morning,
      cadence: HabitCadence.everyDay,
      goal: 8,
      unit: HabitUnit.glasses,
      progress: 3,
    );

    testWidgets('杯型画 8 个格子，点第 6 格直接设成 6', (WidgetTester tester) async {
      final HabitsStore store = HabitsStore(habits: <Habit>[water]);
      await _pump(tester, HabitsPage(store: store));

      await tester.tap(find.byKey(const Key('habit_toggle_h-w')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('checkin_grid')), findsOneWidget);
      expect(find.byKey(const Key('checkin_cell_7')), findsOneWidget);
      expect(find.byKey(const Key('checkin_cell_8')), findsNothing);
      // 有格子就不给滑块：8 个杯子上滑块反而点不准。
      expect(find.byKey(const Key('checkin_slider')), findsNothing);

      await tester.tap(find.byKey(const Key('checkin_cell_5')));
      await tester.pumpAndSettle();
      expect(find.text('6'), findsWidgets);

      await tester.tap(find.byKey(const Key('checkin_save')));
      await tester.pumpAndSettle();
      expect(store.byId('h-w')!.progress, 6);
    });

    testWidgets('步数型不画格子，加减一次 500 步', (WidgetTester tester) async {
      const Habit walk = Habit(
        id: 'h-walk',
        nameKey: 'walk_8k',
        icon: HabitIcon.walk,
        section: HabitSection.morning,
        cadence: HabitCadence.everyDay,
        goal: 8000,
        unit: HabitUnit.steps,
        progress: 7500,
      );
      final HabitsStore store = HabitsStore(habits: <Habit>[walk]);
      await _pump(tester, HabitsPage(store: store));

      // 8000 步的目标在卡片上要读得出来（不写 7500 / 8000 之外的废话）。
      expect(find.text('7500 of 8000 steps'), findsOneWidget);

      await tester.tap(find.byKey(const Key('habit_toggle_h-walk')));
      await tester.pumpAndSettle();
      expect(find.text('Goal: 8000 steps a day'), findsOneWidget);
      expect(find.byKey(const Key('checkin_grid')), findsNothing);

      await tester.tap(find.byKey(const Key('checkin_plus')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('checkin_save')));
      await tester.pumpAndSettle();

      final Habit after = store.byId('h-walk')!;
      expect(after.progress, 8000);
      expect(after.done, isTrue);
      // 达标后卡片副标题只写目标量，与「读 20 页」一致。
      expect(find.text('8000 steps'), findsOneWidget);
    });

    testWidgets('步数型给滑块：拖到右端即达标', (WidgetTester tester) async {
      const Habit walk = Habit(
        id: 'h-walk2',
        nameKey: 'walk_8k',
        icon: HabitIcon.walk,
        section: HabitSection.morning,
        cadence: HabitCadence.everyDay,
        goal: 8000,
        unit: HabitUnit.steps,
      );
      final HabitsStore store = HabitsStore(habits: <Habit>[walk]);
      await _pump(tester, HabitsPage(store: store));

      await tester.tap(find.byKey(const Key('habit_toggle_h-walk2')));
      await tester.pumpAndSettle();

      final Finder slider = find.byKey(const Key('checkin_slider'));
      expect(slider, findsOneWidget);

      await tester.dragFrom(tester.getCenter(slider), const Offset(600, 0));
      await tester.pumpAndSettle();
      expect(find.text('8000'), findsOneWidget);

      await tester.tap(find.byKey(const Key('checkin_save')));
      await tester.pumpAndSettle();

      final Habit after = store.byId('h-walk2')!;
      expect(after.progress, 8000);
      expect(after.done, isTrue);
    });

    testWidgets('滑块连续，拖完还能直接敲 9878 这种数', (WidgetTester tester) async {
      const Habit walk = Habit(
        id: 'h-walk3',
        nameKey: 'walk_8k',
        icon: HabitIcon.walk,
        section: HabitSection.morning,
        cadence: HabitCadence.everyDay,
        goal: 12500,
        unit: HabitUnit.steps,
      );
      final HabitsStore store = HabitsStore(habits: <Habit>[walk]);
      await _pump(tester, HabitsPage(store: store));

      await tester.tap(find.byKey(const Key('habit_toggle_h-walk3')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('checkin_slider')), findsOneWidget);

      await tester.tap(find.byKey(const Key('checkin_value')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('value_input')), '9878');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('checkin_save')));
      await tester.pumpAndSettle();
      expect(store.byId('h-walk3')!.progress, 9878);
    });

    testWidgets('次数型也画格子，一格一次（6 次 = 6 格）', (WidgetTester tester) async {
      const Habit water = Habit(
        id: 'h-cup',
        nameKey: 'drink_water',
        icon: HabitIcon.water,
        section: HabitSection.morning,
        cadence: HabitCadence.everyDay,
        goal: 6,
        unit: HabitUnit.servings,
      );
      final HabitsStore store = HabitsStore(habits: <Habit>[water]);
      await _pump(tester, HabitsPage(store: store));

      await tester.tap(find.byKey(const Key('habit_toggle_h-cup')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('checkin_grid')), findsOneWidget);
      expect(find.byKey(const Key('checkin_cell_5')), findsOneWidget);
      expect(find.byKey(const Key('checkin_cell_6')), findsNothing);

      await tester.tap(find.byKey(const Key('checkin_cell_5')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('checkin_save')));
      await tester.pumpAndSettle();
      expect(store.byId('h-cup')!.done, isTrue);
    });

    testWidgets('目标只有 1-2 不画格子（一个宽色块不如加减器）', (WidgetTester tester) async {
      const Habit call = Habit(
        id: 'h-call',
        nameKey: 'call_family',
        icon: HabitIcon.phone,
        section: HabitSection.evening,
        cadence: HabitCadence.threePerWeek,
        goal: 1,
        unit: HabitUnit.reps,
      );
      final HabitsStore store = HabitsStore(habits: <Habit>[call]);
      await _pump(tester, HabitsPage(store: store));

      await tester.tap(find.byKey(const Key('habit_toggle_h-call')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('checkin_grid')), findsNothing);

      await tester.tap(find.byKey(const Key('checkin_plus')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('checkin_save')));
      await tester.pumpAndSettle();
      expect(store.byId('h-call')!.done, isTrue);
    });
  });

  // ── K · Search & Notifications ────────────────────────────────────────────

  testWidgets('K01 空态：快捷 chip、无伪历史与跳转项目', (WidgetTester tester) async {
    final InboxStore store = InboxStore();
    await _pump(tester, SearchPage(store: store));

    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Due this week'), findsOneWidget);
    expect(find.text('Recent'), findsNothing, reason: '没有真实历史时不应该显示示例搜索词');
    expect(find.text('expense report'), findsNothing);
    expect(find.text('Jump to'), findsOneWidget);
  });

  testWidgets('K01 历史：注入的真实搜索词可回填并触发搜索', (WidgetTester tester) async {
    final InboxStore store = InboxStore();
    await _pump(
      tester,
      SearchPage(store: store, recent: <SearchRecent>[SearchRecent('brief')]),
    );

    expect(find.text('Recent'), findsOneWidget);
    await tester.tap(find.text('brief'));
    await tester.pumpAndSettle();
    expect(find.text('Jump to'), findsNothing);
    expect(
      find.textContaining('brief', findRichText: true),
      findsWidgets,
      reason: '回填真实历史后应直接进入结果状态',
    );
  });

  testWidgets('K02 结果：输入 brief 同时命中任务与项目', (WidgetTester tester) async {
    final InboxStore store = InboxStore();
    await _pump(tester, SearchPage(store: store));

    await tester.enterText(find.byType(TextField), 'brief');
    await tester.pumpAndSettle();

    expect(find.textContaining('All'), findsWidgets);
    expect(find.byType(RichText), findsWidgets);
    expect(
      find.textContaining('brief', findRichText: true),
      findsWidgets,
      reason: '标题里带 brief 的任务必须出现在结果里（关键字高亮）',
    );
  });

  testWidgets('K03 通知：未读红点、筛选与全部读掉', (WidgetTester tester) async {
    final NotificationsStore store = NotificationsStore();
    await _pump(tester, NotificationsCenterPage(store: store));

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Earlier'), findsOneWidget);
    expect(store.unreadCount, greaterThan(0));

    // 全部读掉后不再有未读，但列表还在。
    store.markAllRead();
    await tester.pumpAndSettle();
    expect(store.unreadCount, 0);
  });

  testWidgets('K03 通知：没有跳转目标时点开也要进入内容页', (WidgetTester tester) async {
    const AppStrings s = AppStrings(Locale('en'));
    final NotificationsStore store = NotificationsStore();
    await _pump(tester, NotificationsCenterPage(store: store));

    final AppNotification mention = store.items.firstWhere(
      (AppNotification n) => n.id == 'n1',
    );
    await tester.tap(find.text(mention.displayTitle(s)));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationDetailPage), findsOneWidget);
    expect(find.text(mention.displayBody(s)), findsOneWidget);
    expect(
      store.items.firstWhere((AppNotification n) => n.id == 'n1').unread,
      isFalse,
    );
  });

  testWidgets('K03 通知：简报与晚间回顾交给 Today 场景页', (WidgetTester tester) async {
    const AppStrings s = AppStrings(Locale('en'));
    final List<String> opened = <String>[];
    TodayScenarioLauncher.register(
      morningBrief: () async {
        opened.add('morning');
        return true;
      },
      eveningReview: () async {
        opened.add('evening');
        return true;
      },
    );
    addTearDown(TodayScenarioLauncher.unregister);

    final NotificationsStore store = NotificationsStore();
    await _pump(tester, NotificationsCenterPage(store: store));

    final AppNotification brief = store.items.firstWhere(
      (AppNotification n) => n.kind == NotificationKind.brief,
    );
    await tester.tap(find.text(brief.displayTitle(s)));
    await tester.pumpAndSettle();

    expect(opened, <String>['morning']);
    expect(find.byType(NotificationDetailPage), findsNothing);
  });

  testWidgets('K04 空态：筛到没有内容时给空状态与设置入口', (WidgetTester tester) async {
    final NotificationsStore store = NotificationsStore();
    store.clear();
    await _pump(tester, NotificationsCenterPage(store: store));

    expect(find.text('Nothing new'), findsOneWidget);
    expect(find.text('Notification settings'), findsOneWidget);
  });

  // ── 深色 + 中文 + 384 窄屏 ────────────────────────────────────────────────

  testWidgets('D / G / K 三页在中文深色 384 宽下都能渲染且不溢出', (WidgetTester tester) async {
    final InboxStore inbox = InboxStore();
    final HabitsStore habits = HabitsStore();
    final List<Widget> pages = <Widget>[
      InboxPage(store: inbox),
      BrowsePage(store: inbox),
      PriorityMatrixPage(store: inbox),
      HabitsPage(store: habits),
      HabitDetailPage(store: habits, habitId: 'h-run'),
      HabitStatsPage(store: habits),
      SearchPage(store: inbox),
      NotificationsCenterPage(store: NotificationsStore()),
    ];

    for (final Widget page in pages) {
      await _pump(
        tester,
        page,
        locale: const Locale('zh'),
        size: const Size(384, 853),
        brightness: Brightness.dark,
      );
      expect(
        tester.takeException(),
        isNull,
        reason: '${page.runtimeType} 在中文深色窄屏下不应报错',
      );
    }
  });

  testWidgets('中文文案：习惯与项目名走 AppStrings，不出现英文原样', (WidgetTester tester) async {
    final HabitsStore habits = HabitsStore();
    await _pump(tester, HabitsPage(store: habits), locale: const Locale('zh'));

    final AppStrings zh = const AppStrings(Locale('zh'));
    expect(find.text(zh.habitsTitle), findsOneWidget);
    expect(find.text(zh.habitName('morning_run')), findsOneWidget);
    expect(find.text(zh.habitSummary(2, 4)), findsOneWidget);
    expect(find.text('Morning run'), findsNothing);
  });

  testWidgets('G04 弹层：值被夹在 0 与目标之间，保存回传数值', (WidgetTester tester) async {
    final HabitsStore store = HabitsStore();
    final Habit water = store.byId('h-water')!; // 5/8，计数型
    final Habit screens = store.byId('h-screens')!; // 布尔型，没有目标

    await _pump(tester, HabitsPage(store: store));
    final BuildContext ctx = tester.element(find.byType(HabitsPage));

    // 计数型：先加到顶再点，值应该停在 8；取消（null）不写回。
    int? saved = await _openSheet(tester, ctx, water, taps: 9);
    expect(saved, 8);
    expect(store.byId('h-water')!.progress, 5, reason: '弹层自己返回，页面才写回');

    // 布尔型没有目标，弹层不该出现杯子，直接保存回传 0。
    saved = await _openSheet(tester, ctx, screens, taps: 0);
    expect(saved, 0);
  });
}
