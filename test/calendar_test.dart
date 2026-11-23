import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';
import 'package:anchor_app/features/calendar/calendar_page.dart';
import 'package:anchor_app/features/calendar/widgets/calendar_header.dart';
import 'package:anchor_app/features/calendar/widgets/calendar_metrics.dart';
import 'package:anchor_app/features/calendar/widgets/day_timeline.dart';
import 'package:anchor_app/features/calendar/widgets/month_board.dart';
import 'package:anchor_app/features/capture/task_detail_page.dart';

/// E · Calendar 的验收用例。
///
/// 日历只认真实任务：每个用例先装一份 [TaskStore]，再断言视图与写回。
/// 时间一律注入固定时钟 `2026-11-16 11:15`（周一），不依赖跑测试的当天。

final DateTime _now = DateTime(2026, 11, 16, 11, 15);

Widget _app(
  TaskStore tasks,
  Widget home, {
  Locale locale = const Locale('en'),
  Brightness brightness = Brightness.light,
}) => TaskStoreScope(
  store: tasks,
  child: MaterialApp(
    locale: locale,
    supportedLocales: const <Locale>[Locale('en'), Locale('zh')],
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: brightness == Brightness.dark ? AppTheme.dark : AppTheme.light,
    home: home,
  ),
);

Future<TaskStore> _pump(
  WidgetTester tester,
  Widget home, {
  List<TaskData>? tasks,
  Locale locale = const Locale('en'),
  Size size = const Size(402, 874),
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final _FakeTaskApi api = _FakeTaskApi(tasks: tasks ?? _baseTasks());
  final TaskStore store = TaskStore(api, clock: () => _now);
  addTearDown(store.dispose);
  await store.load();

  // 真实 App 里 Tab 页外面还有 shell 的 Scaffold，SnackBar 要有 Scaffold
  // 才能落地，所以测试也照这个层级包一层（不能直接拿 CalendarPage 当 home）。
  await tester.pumpWidget(
    _app(
      store,
      Scaffold(body: home),
      locale: locale,
      brightness: brightness,
    ),
  );
  await tester.pumpAndSettle();
  return store;
}

CalendarStore _calendar() {
  final CalendarStore store = CalendarStore(clock: () => _now);
  addTearDown(store.dispose);
  return store;
}

TaskData _task(
  String id, {
  required String title,
  DateTime? scheduledOn,
  String? scheduledTime,
  int durationMinutes = 30,
  int priority = 3,
  bool done = false,
  bool highlighted = false,
  String? projectId,
  String? projectName,
}) => TaskData(
  id: id,
  title: title,
  description: '',
  projectId: projectId,
  projectName: projectName,
  priority: priority,
  done: done,
  triaged: true,
  todayGroup: 'later',
  isHighlighted: highlighted,
  scheduledOn: scheduledOn,
  scheduledTime: scheduledTime,
  durationMinutes: durationMinutes,
  reminder: 'ten_minutes_before',
  remindAtPlace: false,
  repeatKind: 'never',
  repeatWeekdays: const <int>[],
  repeatEnd: 'never',
  labels: const <String>[],
  position: 0,
  subtasks: const <SubtaskData>[],
);

DateTime _day(int day) => DateTime(2026, 11, day);

/// 一周的真实任务：工作日各一条站会、周一一条全天任务、
/// 周四故意堆到 8 小时，用来验证 E06 的负载与 Fix。
List<TaskData> _baseTasks() => <TaskData>[
  _task(
    'mon-standup',
    title: 'Standup',
    scheduledOn: _day(16),
    scheduledTime: '09:00',
    projectId: 'p1',
    projectName: 'Studio',
  ),
  _task(
    'mon-lunch',
    title: 'Lunch with Sam',
    scheduledOn: _day(16),
    scheduledTime: '12:00',
    durationMinutes: 60,
    projectId: 'p1',
    projectName: 'Studio',
  ),
  _task(
    'mon-focus',
    title: 'Focus: homepage copy',
    scheduledOn: _day(16),
    scheduledTime: '13:00',
    durationMinutes: 60,
    priority: 1,
    projectId: 'p1',
    projectName: 'Studio',
  ),
  _task(
    'mon-recap',
    title: 'Send recap',
    scheduledOn: _day(16),
    durationMinutes: 30,
    projectId: 'p1',
    projectName: 'Studio',
  ),
  _task(
    'tue-standup',
    title: 'Standup',
    scheduledOn: _day(17),
    scheduledTime: '09:00',
    projectId: 'p1',
    projectName: 'Studio',
  ),
  _task(
    'wed-standup',
    title: 'Standup',
    scheduledOn: _day(18),
    scheduledTime: '09:00',
    projectId: 'p1',
    projectName: 'Studio',
  ),
  _task(
    'wed-review',
    title: 'Design review',
    scheduledOn: _day(18),
    scheduledTime: '10:00',
    durationMinutes: 60,
    priority: 1,
    highlighted: true,
    projectId: 'p1',
    projectName: 'Studio',
  ),
  _task(
    'thu-standup',
    title: 'Standup',
    scheduledOn: _day(19),
    scheduledTime: '09:00',
    projectId: 'p1',
    projectName: 'Studio',
  ),
  _task(
    'thu-review',
    title: 'Review launch brief',
    scheduledOn: _day(19),
    scheduledTime: '09:30',
    durationMinutes: 120,
    projectId: 'p1',
    projectName: 'Studio',
  ),
  _task(
    'thu-client',
    title: 'Client call',
    scheduledOn: _day(19),
    scheduledTime: '12:00',
    durationMinutes: 90,
    projectId: 'p1',
    projectName: 'Studio',
  ),
  _task(
    'thu-brief',
    title: 'Write Q4 brief',
    scheduledOn: _day(19),
    scheduledTime: '14:00',
    durationMinutes: 120,
    projectId: 'p1',
    projectName: 'Studio',
  ),
  _task(
    'thu-retro',
    title: 'Retro',
    scheduledOn: _day(19),
    scheduledTime: '16:00',
    durationMinutes: 120,
    projectId: 'p1',
    projectName: 'Studio',
  ),
  _task(
    'fri-standup',
    title: 'Standup',
    scheduledOn: _day(20),
    scheduledTime: '09:00',
    projectId: 'p1',
    projectName: 'Studio',
  ),
  _task('backlog-landlord', title: 'Call landlord'),
  _task('backlog-vet', title: 'Book vet'),
];

class _FakeTaskApi implements TaskApi {
  _FakeTaskApi({required List<TaskData> tasks})
    : tasks = List<TaskData>.of(tasks);

  final List<TaskData> tasks;

  @override
  Future<List<ProjectData>> listProjects() async => <ProjectData>[
    const ProjectData(
      id: 'p1',
      name: 'Studio',
      icon: 'hash',
      color: 'blue',
      defaultView: 'list',
      position: 0,
      memberCount: 1,
      taskCount: 14,
      doneCount: 0,
      sections: <ProjectSectionData>[],
    ),
  ];

  @override
  Future<List<TaskData>> listTasks() async => List<TaskData>.of(tasks);

  @override
  Future<List<TaskData>> listProjectTasks(String projectId) async =>
      List<TaskData>.of(tasks.where((TaskData t) => t.projectId == projectId));

  @override
  Future<TaskData> createTask(Map<String, dynamic> payload) async =>
      throw UnimplementedError();

  @override
  Future<List<TaskData>> setTop3(DateTime day, List<String> taskIds) async =>
      throw UnimplementedError();

  @override
  Future<Top3Annotations> fetchTop3Annotations(DateTime day) async =>
      Top3Annotations.none;

  @override
  Future<TaskData> updateTask(String taskId, Map<String, dynamic> patch) async {
    final int index = tasks.indexWhere((TaskData t) => t.id == taskId);
    if (index < 0) throw StateError('unknown task $taskId');
    final TaskData task = tasks[index];
    final DateTime? scheduled = patch.containsKey('scheduled_on')
        ? parseApiDate(patch['scheduled_on'] as String?)
        : task.scheduledOn;
    final TaskData updated = task.copyWith(
      title: patch['title'] as String?,
      priority: patch['priority'] as int?,
      done: patch['done'] as bool?,
      scheduledOn: scheduled,
      clearSchedule: patch.containsKey('scheduled_on') && scheduled == null,
      scheduledTime: patch['scheduled_time'] as String?,
      clearScheduledTime:
          patch.containsKey('scheduled_time') &&
          patch['scheduled_time'] == null,
    );
    tasks[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteTask(String taskId, {String scope = 'this'}) async {
    tasks.removeWhere((TaskData t) => t.id == taskId);
  }

  @override
  Future<ProjectData> createProject({
    required String name,
    String icon = 'hash',
    String color = 'blue',
    String defaultView = 'list',
    DateTime? dueOn,
  }) async => throw UnimplementedError();

  @override
  Future<ProjectData> updateProject(
    String projectId,
    Map<String, dynamic> patch,
  ) async => throw UnimplementedError();

  @override
  Future<void> deleteProject(String projectId) async {}
}

void main() {
  // ── 日期数学 ──────────────────────────────────────────────────────────────
  group('日期数学', () {
    test('一周从周一开始，周日归到上一个周一', () {
      expect(weekStart(DateTime(2026, 11, 16)), DateTime(2026, 11, 16));
      expect(weekStart(DateTime(2026, 11, 22)), DateTime(2026, 11, 16));
      expect(weekStart(DateTime(2026, 11, 18, 23, 59)), DateTime(2026, 11, 16));
    });

    test('月网格：2026 年 11 月是 6 行，首格与末格都落在周一 / 周日', () {
      final List<DateTime> cells = monthCells(DateTime(2026, 11, 16));
      expect(cells.length, 42);
      expect(cells.first, DateTime(2026, 10, 26));
      expect(cells.first.weekday, DateTime.monday);
      expect(cells.last, DateTime(2026, 12, 6));
      expect(cells.last.weekday, DateTime.sunday);
      expect(cells.length % 7, 0);
    });

    test('月网格：2025 年 11 月只占 5 行（不硬凑 42 格）', () {
      final List<DateTime> cells = monthCells(DateTime(2025, 11, 12));
      expect(cells.length, 35);
      expect(cells.first, DateTime(2025, 10, 27));
      expect(cells.last, DateTime(2025, 11, 30));
    });

    test('当月天数与闰年', () {
      expect(daysInMonth(2026, 2), 28);
      expect(daysInMonth(2028, 2), 29);
      expect(daysInMonth(2026, 11), 30);
      expect(daysInMonth(2026, 12), 31);
    });

    test('翻月：31 号不会溢出到下下个月，跨年也对', () {
      expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
      expect(addMonths(DateTime(2028, 1, 31), 1), DateTime(2028, 2, 29));
      expect(addMonths(DateTime(2026, 12, 15), 1), DateTime(2027, 1, 15));
      expect(addMonths(DateTime(2026, 1, 15), -1), DateTime(2025, 12, 15));
    });

    test('加减天数跨年', () {
      expect(addDays(DateTime(2026, 12, 31), 1), DateTime(2027, 1, 1));
      expect(addDays(DateTime(2027, 1, 1), -1), DateTime(2026, 12, 31));
    });

    test('时间差按毫秒算，不看 DST', () {
      expect(
        minutesBetween(
          DateTime(2026, 11, 16, 9),
          DateTime(2026, 11, 16, 10, 30),
        ),
        90,
      );
    });
  });

  // ── 真实数据映射 ──────────────────────────────────────────────────────────
  group('真实任务映射', () {
    test('有时间进时间轴、没时间进全天、没日期进待安排', () async {
      final _FakeTaskApi api = _FakeTaskApi(tasks: _baseTasks());
      final TaskStore tasks = TaskStore(api, clock: () => _now);
      addTearDown(tasks.dispose);
      await tasks.load();
      final CalendarStore store = _calendar()..attach(tasks);

      expect(store.entriesOn(_day(16)).first.title, 'Standup');
      expect(store.allDayOn(_day(16)).single.title, 'Send recap');
      expect(store.dayEntries(_day(16)).first.title, 'Send recap');
      expect(store.backlog.map((CalendarEntry e) => e.title), <String>[
        'Call landlord',
        'Book vet',
      ]);
      expect(store.countOn(_day(16)), 4);
      expect(store.byId('mon-focus')!.title, 'Focus: homepage copy');
      expect(store.byId('missing'), isNull);
    });

    test('完成态写回 TaskStore，日历立刻跟着变', () async {
      final _FakeTaskApi api = _FakeTaskApi(tasks: _baseTasks());
      final TaskStore tasks = TaskStore(api, clock: () => _now);
      addTearDown(tasks.dispose);
      await tasks.load();
      final CalendarStore store = _calendar()..attach(tasks);

      await store.toggleTask('mon-focus');

      expect(tasks.taskById('mon-focus')!.done, isTrue);
      expect(store.byId('mon-focus')!.done, isTrue);
    });
  });

  // ── E01 日视图 ────────────────────────────────────────────────────────────
  group('E01 日视图', () {
    testWidgets('标题、周条七天、真实任务块与全天条', (WidgetTester tester) async {
      await _pump(tester, CalendarPage(store: _calendar()));

      expect(find.text('November'), findsOneWidget);
      expect(find.byType(CalendarWeekStrip), findsOneWidget);
      expect(find.byKey(const Key('calendar_day_2026_11_16')), findsOneWidget);
      expect(find.byKey(const Key('calendar_day_2026_11_22')), findsOneWidget);
      expect(find.byKey(const Key('calendar_entry_mon-focus')), findsOneWidget);
      expect(find.text('Focus: homepage copy'), findsOneWidget);
      expect(find.text('Standup'), findsOneWidget);
      expect(
        find.byKey(const Key('calendar_all_day_mon-recap')),
        findsOneWidget,
      );
    });

    testWidgets('点任务块勾选，再点取消', (WidgetTester tester) async {
      final CalendarStore store = _calendar();
      final TaskStore tasks = await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.byKey(const Key('calendar_entry_mon-focus')));
      await tester.pumpAndSettle();
      expect(tasks.taskById('mon-focus')!.done, isTrue);
      expect(store.byId('mon-focus')!.done, isTrue);

      await tester.tap(find.byKey(const Key('calendar_entry_mon-focus')));
      await tester.pumpAndSettle();
      expect(tasks.taskById('mon-focus')!.done, isFalse);
    });

    testWidgets('长按任务块打开真实任务详情', (WidgetTester tester) async {
      await _pump(tester, CalendarPage(store: _calendar()));

      await tester.longPress(find.byKey(const Key('calendar_entry_mon-focus')));
      await tester.pumpAndSettle();

      expect(find.byType(TaskDetailPage), findsOneWidget);
      expect(find.text('Focus: homepage copy'), findsWidgets);
    });

    testWidgets('点周条换天，标题仍是月份', (WidgetTester tester) async {
      final CalendarStore store = _calendar();
      await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.byKey(const Key('calendar_day_2026_11_18')));
      await tester.pumpAndSettle();
      expect(store.focusDate, DateTime(2026, 11, 18));
      expect(find.text('November'), findsOneWidget);
    });

    testWidgets('左右滑动按天翻页', (WidgetTester tester) async {
      final CalendarStore store = _calendar();
      await _pump(tester, CalendarPage(store: store));

      await tester.fling(find.byType(DayTimeline), const Offset(-300, 0), 800);
      await tester.pumpAndSettle();
      expect(store.focusDate, DateTime(2026, 11, 17));
    });
  });

  // ── 实时「现在」指示线 ────────────────────────────────────────────────────
  group('实时「现在」指示线', () {
    test('分钟级心跳：同一分钟不重建，跨分钟只通知一次', () {
      DateTime fake = DateTime(2026, 11, 16, 9, 0);
      final CalendarStore store = CalendarStore(clock: () => fake);
      addTearDown(store.dispose);
      int notifications = 0;
      store.addListener(() => notifications++);

      fake = DateTime(2026, 11, 16, 9, 0, 45);
      store.refreshNow();
      expect(notifications, 0, reason: '同一分钟里不该反复重建整页');
      fake = DateTime(2026, 11, 16, 9, 1);
      store.refreshNow();
      expect(notifications, 1);
      store.refreshNow();
      expect(notifications, 1);

      fake = DateTime(2026, 11, 17, 9, 1);
      store.refreshNow();
      expect(notifications, 2, reason: '跨天也要刷新，红线要按新的今天重算');
    });

    testWidgets('日视图红线与时刻胶囊跟着时间往下走', (WidgetTester tester) async {
      DateTime fake = DateTime(2026, 11, 16, 9, 15);
      final CalendarStore store = CalendarStore(clock: () => fake);
      addTearDown(store.dispose);
      await _pump(
        tester,
        CalendarPage(store: store),
        locale: const Locale('zh'),
      );

      final NowIndicator first = tester.widget<NowIndicator>(
        find.byKey(const Key('calendar_now_indicator')),
      );
      expect(first.label, '09:15');

      fake = DateTime(2026, 11, 16, 10, 45);
      store.refreshNow();
      await tester.pump();
      final NowIndicator later = tester.widget<NowIndicator>(
        find.byKey(const Key('calendar_now_indicator')),
      );
      expect(later.label, '10:45');
      // 90 分钟 × 64/60 = 96 px，红线确实往下移而不是停在原地。
      expect(later.lineY - first.lineY, closeTo(96, 0.01));

      fake = DateTime(2026, 11, 16, 21, 5);
      store.refreshNow();
      await tester.pump();
      expect(find.byKey(const Key('calendar_now_indicator')), findsNothing);

      fake = DateTime(2026, 11, 17, 9, 15);
      store.refreshNow();
      await tester.pump();
      expect(
        find.byKey(const Key('calendar_now_indicator')),
        findsNothing,
        reason: '翻到别的日期后不该还画今天的红线',
      );
    });

    testWidgets('周视图红线同样跟着时间走', (WidgetTester tester) async {
      DateTime fake = DateTime(2026, 11, 16, 9, 15);
      final CalendarStore store = CalendarStore(clock: () => fake);
      addTearDown(store.dispose);
      await _pump(tester, CalendarPage(store: store));
      store.setView(CalendarView.week);
      await tester.pumpAndSettle();

      final Positioned first = tester.widget<Positioned>(
        find.byKey(const Key('calendar_now_line_week')),
      );
      fake = DateTime(2026, 11, 16, 11, 45);
      store.refreshNow();
      await tester.pump();
      final Positioned later = tester.widget<Positioned>(
        find.byKey(const Key('calendar_now_line_week')),
      );
      // 150 分钟 × 64/60 = 160 px。
      expect(later.top! - first.top!, closeTo(160, 0.01));
    });
  });

  group('E02 / E03', () {
    testWidgets('菜单切到周视图：分段控件出现、标题变周范围', (WidgetTester tester) async {
      final CalendarStore store = _calendar();
      await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.text('November'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('calendar_menu_week')));
      await tester.pumpAndSettle();

      expect(store.view, CalendarView.week);
      expect(find.byType(CalendarViewSwitch), findsOneWidget);
      expect(find.text('Nov 16 - 22'), findsOneWidget);

      // 五个工作日都有 9:00 的站会：纵向位置必须一致（每列各按当天 8:00 起算）。
      final Finder standups = find.text('Standup');
      expect(standups, findsNWidgets(5));
      final Set<double> tops = <double>{
        for (int i = 0; i < 5; i++) tester.getTopLeft(standups.at(i)).dy,
      };
      expect(tops.length, 1, reason: '五天站会都该落在 9:00 那条线上');

      // 只有日期没有时间的任务进入周视图顶部的「全天」行。
      expect(
        find.byKey(const Key('calendar_week_all_day_2026_11_16')),
        findsOneWidget,
      );
    });

    testWidgets('菜单切到月视图：网格 + 选中日议程', (WidgetTester tester) async {
      final CalendarStore store = _calendar();
      await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.text('November'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('calendar_menu_month')));
      await tester.pumpAndSettle();

      expect(store.view, CalendarView.month);
      expect(find.byType(MonthBoard), findsOneWidget);
      expect(find.text('Monday, Nov 16'), findsOneWidget);
      expect(find.text('Send recap'), findsOneWidget);
      expect(find.textContaining('9:00 - 9:30 AM'), findsOneWidget);
    });

    testWidgets('月视图点日期换议程，点卡片进真实详情', (WidgetTester tester) async {
      final CalendarStore store = _calendar();
      await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.text('November'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('calendar_menu_month')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('calendar_cell_2026_11_18')));
      await tester.pumpAndSettle();
      expect(store.focusDate, DateTime(2026, 11, 18));
      expect(find.text('Wednesday, Nov 18'), findsOneWidget);

      await tester.tap(find.text('Design review'));
      await tester.pumpAndSettle();
      expect(find.byType(TaskDetailPage), findsOneWidget);
    });

    testWidgets('回到今天：从下周跳回本周', (WidgetTester tester) async {
      final CalendarStore store = _calendar();
      await _pump(tester, CalendarPage(store: store));

      store.shift(1);
      await tester.pumpAndSettle();
      expect(store.focusDate, DateTime(2026, 11, 17));

      await tester.tap(find.byKey(const Key('calendar_today')));
      await tester.pumpAndSettle();
      expect(store.focusDate, DateTime(2026, 11, 16));
    });
  });

  // ── E05 待安排 ────────────────────────────────────────────────────────────
  group('E05 待安排', () {
    testWidgets('点快任务条开抽屉，点卡片排到第一个空闲整点', (WidgetTester tester) async {
      final CalendarStore store = _calendar();
      final TaskStore tasks = await _pump(tester, CalendarPage(store: store));

      expect(
        find.byKey(const Key('calendar_unscheduled_tray')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('calendar_unscheduled_tray')));
      await tester.pumpAndSettle();

      expect(find.text('Unscheduled'), findsOneWidget);
      expect(find.text('Call landlord'), findsOneWidget);

      await tester.tap(
        find.byKey(const Key('calendar_unscheduled_backlog-landlord')),
      );
      await tester.pumpAndSettle();

      expect(store.backlog.length, 1);
      expect(tasks.taskById('backlog-landlord')!.scheduledOn, _day(16));
      // 11:15 之后第一个空着的整点（11 点已过，12 点被午餐占，13 点被任务占）
      expect(tasks.taskById('backlog-landlord')!.scheduledAt!.hour, 14);
    });

    testWidgets('把卡片拖到 10 点那一格', (WidgetTester tester) async {
      final CalendarStore store = _calendar();
      final TaskStore tasks = await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.byKey(const Key('calendar_unscheduled_tray')));
      await tester.pumpAndSettle();

      final Finder card = find.byKey(
        const Key('calendar_unscheduled_backlog-vet'),
      );
      final Offset from = tester.getCenter(card);
      final Offset to = tester.getCenter(
        find.byKey(const Key('calendar_slot_10')),
      );
      final TestGesture gesture = await tester.startGesture(from);
      await gesture.moveBy(const Offset(0, -20));
      await gesture.moveTo(to);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(store.backlog.length, 1);
      final TaskData scheduled = tasks.taskById('backlog-vet')!;
      expect(scheduled.scheduledOn, _day(16));
      expect(scheduled.scheduledAt!.hour, 10);
      expect(scheduled.scheduledAt!.minute, 0);
    });
  });

  // ── E06 规划一周 ──────────────────────────────────────────────────────────
  group('E06 规划一周', () {
    testWidgets('负载柱按真实数据算，Fix 把任务挪到最空的一天', (WidgetTester tester) async {
      final CalendarStore store = _calendar();
      final TaskStore tasks = await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.text('November'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('calendar_menu_plan')));
      await tester.pumpAndSettle();

      expect(find.text('Plan this week'), findsOneWidget);
      for (int i = 16; i <= 20; i++) {
        expect(
          find.byKey(Key('plan_bar_2026_11_$i')),
          findsOneWidget,
          reason: '周一到周五各一根柱子',
        );
      }
      // 周四 8 小时（480 分钟）是最重的一天。
      final WeekPlan plan = store.planWeek();
      expect(plan.heaviest!.date, _day(19));
      expect(plan.heaviest!.minutes, 480);
      expect(find.textContaining('Thursday is heavy'), findsOneWidget);

      await tester.tap(find.byKey(const Key('plan_fix')));
      await tester.pumpAndSettle();

      // 两条最长的任务挪去了最空的周二，周四回落到 4 小时以内。
      final WeekPlan after = store.planWeek();
      expect(after.balanced, isTrue);
      expect(
        after.heaviest!.minutes,
        lessThanOrEqualTo(after.usualMinutes + 60),
      );
      expect(tasks.taskById('thu-standup')!.scheduledOn, _day(19));
      expect(
        tasks.tasks
            .where(
              (TaskData t) =>
                  t.id.startsWith('thu-') && t.scheduledOn == _day(19),
            )
            .length,
        lessThan(5),
        reason: '周四原本 5 条任务，Fix 后至少挪走 1 条',
      );
      expect(find.byKey(const Key('plan_fix')), findsNothing);
    });

    testWidgets('锁定本周后返回日历', (WidgetTester tester) async {
      final CalendarStore store = _calendar();
      await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.text('November'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('calendar_menu_plan')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('plan_lock_in')));
      await tester.pumpAndSettle();

      expect(store.weekLocked, isTrue);
      expect(find.textContaining('Week locked in'), findsOneWidget);
      expect(find.byType(CalendarWeekStrip), findsOneWidget);
    });
  });

  // ── 中文 / 深色 / 窄屏 ────────────────────────────────────────────────────
  group('中文深色 384 宽', () {
    testWidgets('三视图都渲染中文文案且不溢出', (WidgetTester tester) async {
      final CalendarStore store = _calendar();
      await _pump(
        tester,
        CalendarPage(store: store),
        locale: const Locale('zh'),
        size: const Size(384, 830),
        brightness: Brightness.dark,
      );

      expect(find.text('11 月'), findsOneWidget);
      expect(find.text('今天'), findsOneWidget);
      expect(find.text('Standup'), findsOneWidget);

      await tester.tap(find.text('11 月'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('calendar_menu_week')));
      await tester.pumpAndSettle();
      expect(find.text('11 月 16 - 22 日'), findsOneWidget);

      await tester.tap(find.text('11 月 16 - 22 日'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('calendar_menu_month')));
      await tester.pumpAndSettle();
      expect(find.byType(MonthBoard), findsOneWidget);
    });

    testWidgets('全天任务在中文界面显示「全天」', (WidgetTester tester) async {
      await _pump(
        tester,
        CalendarPage(store: _calendar()),
        locale: const Locale('zh'),
        size: const Size(384, 830),
      );

      expect(find.text('全天'), findsOneWidget);
    });
  });

  // ── 文案格式 ──────────────────────────────────────────────────────────────
  group('日期与时间格式化', () {
    test('英文 12 小时制，同一半天只写一次 AM/PM', () {
      final AppStrings en = AppStrings(const Locale('en'));
      expect(en.calendarTime(DateTime(2026, 11, 16, 9, 5)), '9:05 AM');
      expect(en.calendarTime(DateTime(2026, 11, 16, 0, 30)), '12:30 AM');
      expect(en.calendarTime(DateTime(2026, 11, 16, 12, 30)), '12:30 PM');
      expect(
        en.calendarTimeRange(DateTime(2026, 11, 16, 9), 30),
        '9:00 - 9:30 AM',
      );
      expect(
        en.calendarTimeRange(DateTime(2026, 11, 16, 11, 30), 90),
        '11:30 AM - 1:00 PM',
      );
    });

    test('中文 24 小时制', () {
      final AppStrings zh = AppStrings(const Locale('zh'));
      expect(zh.calendarTime(DateTime(2026, 11, 16, 9, 5)), '09:05');
      expect(
        zh.calendarTimeRange(DateTime(2026, 11, 16, 15, 30), 60),
        '15:30 - 16:30',
      );
      expect(zh.calendarHourLabel(8), '08:00');
      expect(zh.calendarHourShort(13), '13');
    });

    test('周范围跨月、跨年分别写清月份与年份', () {
      final AppStrings en = AppStrings(const Locale('en'));
      expect(en.calendarWeekRange(DateTime(2026, 11, 16)), 'Nov 16 - 22');
      expect(en.calendarWeekRange(DateTime(2026, 11, 30)), 'Nov 30 - Dec 6');
      expect(
        en.calendarWeekRange(DateTime(2026, 12, 28)),
        'Dec 28, 2026 - Jan 3, 2027',
      );

      final AppStrings zh = AppStrings(const Locale('zh'));
      expect(
        zh.calendarWeekRange(DateTime(2026, 11, 30)),
        '11 月 30 - 12 月 6 日',
      );
    });

    test('月份标题跨年时带年份', () {
      final AppStrings en = AppStrings(const Locale('en'));
      expect(en.calendarMonthTitle(DateTime(2026, 11, 16), _now), 'November');
      expect(en.calendarMonthTitle(DateTime(2027, 1, 4), _now), 'January 2027');
      final AppStrings zh = AppStrings(const Locale('zh'));
      expect(zh.calendarMonthTitle(DateTime(2026, 11, 16), _now), '11 月');
      expect(zh.calendarMonthTitle(DateTime(2027, 1, 4), _now), '2027 年 1 月');
    });

    test('E06 标题右侧的一周范围：同月只写一次月份', () {
      final AppStrings en = AppStrings(const Locale('en'));
      expect(
        en.calendarDateRangeShort(
          DateTime(2026, 11, 16),
          DateTime(2026, 11, 20),
        ),
        'Nov 16 - 20',
      );
      expect(
        en.calendarDateRangeShort(
          DateTime(2026, 11, 30),
          DateTime(2026, 12, 4),
        ),
        'Nov 30 - Dec 4',
      );
      // 中文用短写法，否则在 40 高的标题栏里会被截成「11 月 16 日 - 11」。
      final AppStrings zh = AppStrings(const Locale('zh'));
      expect(
        zh.calendarDateRangeShort(
          DateTime(2026, 11, 16),
          DateTime(2026, 11, 20),
        ),
        '11/16 - 11/20',
      );
    });
  });
}
