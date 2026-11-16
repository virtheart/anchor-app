import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';
import 'package:anchor_app/features/calendar/calendar_page.dart';
import 'package:anchor_app/features/calendar/widgets/calendar_header.dart';
import 'package:anchor_app/features/calendar/widgets/calendar_metrics.dart';
import 'package:anchor_app/features/calendar/widgets/day_timeline.dart';
import 'package:anchor_app/features/calendar/widgets/month_board.dart';

/// E · Calendar 的验收用例。
///
/// 分两段：前半段是纯日期数学（跨月、跨年、闰年、周一为一周起点），
/// 后半段是界面与流程（三视图、详情、待安排拖拽、规划一周）。
/// 时间一律注入固定时钟 `2026-11-16 11:15`（周一），不依赖跑测试的当天。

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
  // 真实 App 里 Tab 页外面还有 shell 的 Scaffold，SnackBar 要有 Scaffold
  // 才能落地，所以测试也照这个层级包一层（不能直接拿 CalendarPage 当 home）。
  await tester.pumpWidget(
    _app(Scaffold(body: home), locale: locale, brightness: brightness),
  );
  await tester.pumpAndSettle();
}

final DateTime _now = DateTime(2026, 11, 16, 11, 15);

CalendarStore _store() => CalendarStore(clock: () => _now);

void main() {
  // 复制会议链接会走 SystemChannels.platform；测试环境没有平台实现，
  // 不打桩的话那个 Future 永远不会回来，后面的 SnackBar 就出不来了。
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (
          MethodCall call,
        ) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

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
        minutesBetween(DateTime(2026, 11, 16, 9), DateTime(2026, 11, 16, 10, 30)),
        90,
      );
    });
  });

  // ── E01 日视图 ────────────────────────────────────────────────────────────
  group('E01 日视图', () {
    testWidgets('标题、周条七天、今天选中、事件块都在', (WidgetTester tester) async {
      final CalendarStore store = _store();
      await _pump(tester, CalendarPage(store: store));

      expect(find.text('November'), findsOneWidget);
      expect(find.byType(CalendarWeekStrip), findsOneWidget);
      expect(
        find.byKey(const Key('calendar_day_2026_11_16')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('calendar_day_2026_11_22')), findsOneWidget);

      // 周一那块深度工作的专注块与两条任务
      expect(
        find.byKey(const Key('calendar_entry_c-mon-deep')),
        findsOneWidget,
      );
      expect(
        find.text('Deep work: Q4 launch brief'),
        findsOneWidget,
      );
      expect(find.text('Standup'), findsOneWidget);
    });

    testWidgets('点任务块勾选，再点取消', (WidgetTester tester) async {
      final CalendarStore store = _store();
      await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.byKey(const Key('calendar_entry_c-mon-review')));
      await tester.pumpAndSettle();
      expect(store.byId('c-mon-review')!.done, isTrue);

      await tester.tap(find.byKey(const Key('calendar_entry_c-mon-review')));
      await tester.pumpAndSettle();
      expect(store.byId('c-mon-review')!.done, isFalse);
    });

    testWidgets('点周条换天，标题仍是月份', (WidgetTester tester) async {
      final CalendarStore store = _store();
      await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.byKey(const Key('calendar_day_2026_11_18')));
      await tester.pumpAndSettle();
      expect(store.focusDate, DateTime(2026, 11, 18));
      expect(find.text('November'), findsOneWidget);
    });

    testWidgets('左右滑动按天翻页', (WidgetTester tester) async {
      final CalendarStore store = _store();
      await _pump(tester, CalendarPage(store: store));

      await tester.fling(
        find.byType(DayTimeline),
        const Offset(-300, 0),
        800,
      );
      await tester.pumpAndSettle();
      expect(store.focusDate, DateTime(2026, 11, 17));
    });
  });

  // ── 视图切换与 E02 / E03 ──────────────────────────────────────────────────
  // ── 实时「现在」指示线 ────────────────────────────────────────────────────
  // 用户要求：红色杠必须跟着手机当前时间走，不固定在启动那一刻、也不用手动刷新。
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
      final CalendarStore store = _store();
      await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.text('November'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('calendar_menu_week')));
      await tester.pumpAndSettle();

      expect(store.view, CalendarView.week);
      expect(find.byType(CalendarViewSwitch), findsOneWidget);
      expect(find.text('Nov 16 - 22'), findsOneWidget);
      // 周视图用 10/600 的窄块，Focus 是专注块
      expect(find.text('Focus: launch brief'), findsOneWidget);

      // 五个工作日都有 9:00 的站会：纵向位置必须一致（每列各按当天 8:00 起算），
      // 早先 origin 固定成周一，周二以后的块会被算到隔天、跑到可视区外。
      final Finder standups = find.text('Standup');
      expect(standups, findsNWidgets(5));
      final Set<double> tops = <double>{
        for (int i = 0; i < 5; i++) tester.getTopLeft(standups.at(i)).dy,
      };
      expect(tops.length, 1, reason: '五天站会都该落在 9:00 那条线上');
    });

    testWidgets('菜单切到月视图：网格 + 选中日议程', (WidgetTester tester) async {
      final CalendarStore store = _store();
      await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.text('November'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('calendar_menu_month')));
      await tester.pumpAndSettle();

      expect(store.view, CalendarView.month);
      expect(find.byType(MonthBoard), findsOneWidget);
      // 周一那天的议程：Standup 与 Deep work
      expect(find.text('Monday, Nov 16'), findsOneWidget);
      expect(find.textContaining('9:00 - 9:30 AM'), findsOneWidget);
    });

    testWidgets('月视图点日期换议程，点卡片进详情', (WidgetTester tester) async {
      final CalendarStore store = _store();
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
      expect(find.text('Google Calendar · Work'), findsOneWidget);
      expect(find.text('5 guests'), findsOneWidget);
      expect(find.text('Join with Zoom'), findsOneWidget);
    });

    testWidgets('回到今天：从下周跳回本周', (WidgetTester tester) async {
      final CalendarStore store = _store();
      await _pump(tester, CalendarPage(store: store));

      store.shift(1);
      await tester.pumpAndSettle();
      expect(store.focusDate, DateTime(2026, 11, 17));

      await tester.tap(find.byKey(const Key('calendar_today')));
      await tester.pumpAndSettle();
      expect(store.focusDate, DateTime(2026, 11, 16));
    });
  });

  // ── E04 事件详情 ──────────────────────────────────────────────────────────
  group('E04 事件详情', () {
    testWidgets('会前任务勾选写回 store，复制链接有轻提示', (WidgetTester tester) async {
      final CalendarStore store = _store()..select(DateTime(2026, 11, 18));
      await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.byKey(const Key('calendar_entry_c-wed-design')));
      await tester.pumpAndSettle();

      final bool before = store
          .byId('c-wed-design')!
          .prep
          .firstWhere((PrepTask p) => p.key == 'review_copy')
          .done;
      await tester.tap(find.byKey(const Key('event_prep_review_copy')));
      await tester.pumpAndSettle();
      expect(
        store
            .byId('c-wed-design')!
            .prep
            .firstWhere((PrepTask p) => p.key == 'review_copy')
            .done,
        !before,
      );

      await tester.tap(find.byKey(const Key('event_copy_link')));
      await tester.pumpAndSettle();
      expect(find.text('Meeting link copied'), findsOneWidget);
    });

    testWidgets('铃铛切提醒状态', (WidgetTester tester) async {
      final CalendarStore store = _store()..select(DateTime(2026, 11, 18));
      await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.byKey(const Key('calendar_entry_c-wed-design')));
      await tester.pumpAndSettle();
      final bool before = store.byId('c-wed-design')!.reminder;

      await tester.tap(find.byKey(const Key('event_reminder')));
      await tester.pumpAndSettle();
      expect(store.byId('c-wed-design')!.reminder, !before);
    });

    testWidgets('编辑弹层改时长后回写', (WidgetTester tester) async {
      final CalendarStore store = _store()..select(DateTime(2026, 11, 18));
      await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.byKey(const Key('calendar_entry_c-wed-design')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('event_edit')));
      await tester.pumpAndSettle();

      // 时长 chip 的文案是 `1h 30m`（`calendarDuration`），不是 `90 min`。
      await tester.tap(find.text('1h 30m'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('event_save')));
      await tester.pumpAndSettle();

      expect(store.byId('c-wed-design')!.minutes, 90);
      expect(find.text('Event updated'), findsOneWidget);
    });

    testWidgets('删除事件：二次确认后从 store 移除并返回', (WidgetTester tester) async {
      final CalendarStore store = _store()..select(DateTime(2026, 11, 18));
      await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.byKey(const Key('calendar_entry_c-wed-design')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('event_more')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete event'));
      await tester.pumpAndSettle();
      expect(store.byId('c-wed-design'), isNull);
      expect(find.text('Design review'), findsNothing);
    });
  });

  // ── E05 待安排 ────────────────────────────────────────────────────────────
  group('E05 待安排', () {
    testWidgets('点快任务条开抽屉，点卡片排到第一个空闲整点', (WidgetTester tester) async {
      final CalendarStore store = _store();
      await _pump(tester, CalendarPage(store: store));

      expect(find.byKey(const Key('calendar_unscheduled_tray')), findsOneWidget);
      await tester.tap(find.byKey(const Key('calendar_unscheduled_tray')));
      await tester.pumpAndSettle();

      expect(find.text('Unscheduled'), findsOneWidget);
      expect(find.text('Call landlord'), findsOneWidget);

      await tester.tap(find.byKey(const Key('calendar_unscheduled_b-landlord')));
      await tester.pumpAndSettle();

      expect(store.backlog.length, 2);
      final CalendarEntry scheduled = store
          .entriesOn(DateTime(2026, 11, 16))
          .firstWhere((CalendarEntry e) => e.id == 'b-landlord');
      // 11:15 之后第一个空着的整点（11 点已过，12 点被午餐占，13 点被任务占）
      expect(scheduled.start.hour, 14);
    });

    testWidgets('把卡片拖到 10 点那一格', (WidgetTester tester) async {
      final CalendarStore store = _store();
      await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.byKey(const Key('calendar_unscheduled_tray')));
      await tester.pumpAndSettle();

      final Finder card = find.byKey(
        const Key('calendar_unscheduled_b-vet'),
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

      expect(store.backlog.length, 2);
      final CalendarEntry scheduled = store
          .entriesOn(DateTime(2026, 11, 16))
          .firstWhere((CalendarEntry e) => e.id == 'b-vet');
      expect(scheduled.start.hour, 10);
      expect(scheduled.start.minute, 0);
    });
  });

  // ── E06 规划一周 ──────────────────────────────────────────────────────────
  group('E06 规划一周', () {
    testWidgets('负载柱按真实数据算，洞察指出最重的一天', (WidgetTester tester) async {
      final CalendarStore store = _store();
      await _pump(tester, CalendarPage(store: store));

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
      // 周四 7.5h（450 分钟）是最重的一天
      final WeekPlan plan = store.planWeek();
      expect(plan.heaviest!.date, DateTime(2026, 11, 19));
      expect(plan.heaviest!.minutes, 450);
      expect(find.textContaining('Thursday is heavy'), findsOneWidget);

      await tester.tap(find.byKey(const Key('plan_fix')));
      await tester.pumpAndSettle();

      // 两条任务挪到周三，周四不再最重，洞察条整条消失（不会再指向周三）
      expect(
        store.byId('c-thu-review')!.start.day,
        18,
      );
      expect(find.byKey(const Key('plan_fix')), findsNothing);
    });

    testWidgets('锁定本周后返回日历', (WidgetTester tester) async {
      final CalendarStore store = _store();
      await _pump(tester, CalendarPage(store: store));

      await tester.tap(find.text('November'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('calendar_menu_plan')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('plan_lock_in')));
      await tester.pumpAndSettle();

      expect(store.weekLocked, isTrue);
      // 锁定时如果还有偏重的一天，会顺带挪任务，提示后面会多一段「Moved N tasks」。
      expect(find.textContaining('Week locked in'), findsOneWidget);
      expect(find.byType(CalendarWeekStrip), findsOneWidget);
    });
  });

  // ── 中文 / 深色 / 窄屏 ────────────────────────────────────────────────────
  group('中文深色 384 宽', () {
    testWidgets('三视图都渲染中文文案且不溢出', (WidgetTester tester) async {
      final CalendarStore store = _store();
      await _pump(
        tester,
        CalendarPage(store: store),
        locale: const Locale('zh'),
        size: const Size(384, 830),
        brightness: Brightness.dark,
      );

      expect(find.text('11 月'), findsOneWidget);
      expect(find.text('站会'), findsOneWidget);
      expect(find.text('今天'), findsOneWidget);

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

    testWidgets('详情页中文：参与者与会前任务都翻译', (WidgetTester tester) async {
      final CalendarStore store = _store()..select(DateTime(2026, 11, 18));
      await _pump(
        tester,
        CalendarPage(store: store),
        locale: const Locale('zh'),
        size: const Size(384, 830),
      );

      await tester.tap(find.byKey(const Key('calendar_entry_c-wed-design')));
      await tester.pumpAndSettle();

      expect(find.text('设计评审'), findsOneWidget);
      expect(find.text('5 位参与者'), findsOneWidget);
      expect(find.text('会前任务'), findsOneWidget);
      expect(find.text('加入 Zoom 会议'), findsOneWidget);
      expect(find.text('组织者'), findsOneWidget);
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
      expect(zh.calendarWeekRange(DateTime(2026, 11, 30)), '11 月 30 - 12 月 6 日');
    });

    test('月份标题跨年时带年份', () {
      final AppStrings en = AppStrings(const Locale('en'));
      expect(en.calendarMonthTitle(DateTime(2026, 11, 16), _now), 'November');
      expect(
        en.calendarMonthTitle(DateTime(2027, 1, 4), _now),
        'January 2027',
      );
      final AppStrings zh = AppStrings(const Locale('zh'));
      expect(zh.calendarMonthTitle(DateTime(2026, 11, 16), _now), '11 月');
      expect(zh.calendarMonthTitle(DateTime(2027, 1, 4), _now), '2027 年 1 月');
    });

    test('E06 标题右侧的一周范围：同月只写一次月份', () {
      final AppStrings en = AppStrings(const Locale('en'));
      expect(
        en.calendarDateRangeShort(DateTime(2026, 11, 16), DateTime(2026, 11, 20)),
        'Nov 16 - 20',
      );
      expect(
        en.calendarDateRangeShort(DateTime(2026, 11, 30), DateTime(2026, 12, 4)),
        'Nov 30 - Dec 4',
      );
      // 中文用短写法，否则在 40 高的标题栏里会被截成「11 月 16 日 - 11」。
      final AppStrings zh = AppStrings(const Locale('zh'));
      expect(
        zh.calendarDateRangeShort(DateTime(2026, 11, 16), DateTime(2026, 11, 20)),
        '11/16 - 11/20',
      );
    });
  });
}
