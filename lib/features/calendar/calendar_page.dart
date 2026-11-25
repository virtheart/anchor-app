import 'package:anchor_app/widgets/anchor_sheet.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/desktop_layout.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';
import 'package:anchor_app/features/calendar/plan_week_page.dart';
import 'package:anchor_app/features/calendar/widgets/calendar_header.dart';
import 'package:anchor_app/features/calendar/widgets/calendar_metrics.dart';
import 'package:anchor_app/features/calendar/widgets/day_timeline.dart';
import 'package:anchor_app/features/calendar/widgets/month_board.dart';
import 'package:anchor_app/features/calendar/widgets/unscheduled_sheet.dart';
import 'package:anchor_app/features/calendar/widgets/week_timeline.dart';
import 'package:anchor_app/features/capture/task_detail_bridge.dart';
import 'package:anchor_app/features/capture/reminder_limit_guard.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/capture/task_detail_page.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/search/search_page.dart';

/// E · Calendar 的 Tab 首屏。
///
/// 三个视图（设计稿没有原型连线，流程按控件语义推断）：
///   E01 Day —— 周条选日期 + 8:00 起的时间轴，点块进 E04，点快任务条进 E05
///   E02 Week —— 分段控件切 Day / Week / Month，7 列窄块，点列头回到那天的日视图
///   E03 Month —— 正确月网格 + 选中日议程，点日期选日、点卡片进 E04
/// 日视图没有分段控件（设计稿 E01 的位置被周条占了），所以「切视图 / 回到今天 /
/// 规划这一周」都收在标题旁的下拉菜单里；左右滑动按当前粒度翻页（日 / 周 / 月）。
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key, this.store, this.inboxStore});

  final CalendarStore? store;

  /// 搜索复用 K01 的任务库；不传时退回一份单页示例数据（仅测试）。
  final InboxStore? inboxStore;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late final CalendarStore _store = widget.store ?? CalendarStore();

  /// 拖拽落位时悬停的时刻：抽屉里的拖拽浮层读它显示「2:00 PM」。
  final ValueNotifier<DateTime?> _hover = ValueNotifier<DateTime?>(null);

  TaskStore? _tasks;
  final TaskDetailStore _details = TaskDetailStore();
  Future<void> _persistQueue = Future<void>.value();

  bool _sheetOpen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final TaskStore? tasks = TaskStoreScope.maybeOf(context);
    if (identical(tasks, _tasks)) return;
    _tasks = tasks;
    _store.attach(tasks);
    if (tasks != null && !tasks.loaded) unawaited(tasks.load());
  }

  @override
  void dispose() {
    _hover.dispose();
    // 页面自己创建的 store 才由页面释放（取消实时时钟心跳）；
    // 外部注入的（测试 / 上层共享）由创建方负责。
    if (widget.store == null) _store.dispose();
    super.dispose();
  }

  String _title(AppStrings s) => switch (_store.view) {
    CalendarView.week => s.calendarWeekRange(weekDays(_store.focusDate).first),
    CalendarView.day ||
    CalendarView.month => s.calendarMonthTitle(_store.focusDate, _store.today),
  };

  Future<void> _openEntry(CalendarEntry entry) async {
    final TaskStore? tasks = _tasks;
    final TaskData? data = tasks?.taskById(entry.taskId ?? entry.id);
    if (tasks == null || data == null) return;
    final DateTime day = entry.date ?? entry.start;
    await TaskDetailPage.push(
      context,
      task: todayTaskFromData(data, on: day),
      store: _details,
      now: day,
      initialDetail: detailFromData(
        data,
        on: day,
        fallbackTime: entry.allDay ? null : TimeOfDay.fromDateTime(entry.start),
      ),
      onChanged: (TaskDetail detail) => _queueDetailSave(data.id, detail, day),
      onSkip: data.seriesId == null
          ? null
          : () => _skipOccurrence(tasks, data.id, day),
    );
  }

  void _queueDetailSave(String taskId, TaskDetail detail, DateTime day) {
    final TaskStore? tasks = _tasks;
    if (tasks == null) return;
    final Map<String, dynamic> patch = detailPatch(
      detail,
      fallbackDate: day,
      strings: AppStrings.of(context),
    )..['on'] = formatApiDate(day);
    _persistQueue = _persistQueue
        .then((_) async {
          await tasks.updateTask(taskId, patch);
        })
        .catchError((Object error) async {
          if (!mounted) return;
          if (error is ApiException &&
              await handleReminderLimitError(context, error)) {
            unawaited(tasks.load(force: true));
            return;
          }
          if (mounted) _showSyncError();
        });
  }

  Future<void> _skipOccurrence(TaskStore tasks, String id, DateTime day) async {
    try {
      await tasks.setSkipped(id, on: day);
    } catch (_) {
      if (mounted) _showSyncError();
    }
  }

  Future<void> _toggleEntry(CalendarEntry entry) async {
    try {
      await _store.toggleTask(entry.id);
    } catch (_) {
      if (mounted) _showSyncError();
    }
  }

  void _showSyncError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.of(context).networkErrorTitle),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openSearch() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => SearchPage(store: widget.inboxStore ?? InboxStore()),
    ),
  );

  void _openPlan() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => PlanWeekPage(store: _store)),
  );

  Future<void> _openMenu(AppStrings s) async {
    final CalendarView? picked = await AnchorSheet.showAdaptive<CalendarView>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _ViewMenu(
        current: _store.view,
        strings: s,
        onToday: () {
          Navigator.of(context).pop();
          _store.goToday();
        },
        onPlan: () {
          Navigator.of(context).pop();
          _openPlan();
        },
      ),
    );
    if (picked != null) _store.setView(picked);
  }

  Future<void> _schedule(CalendarEntry entry, AppStrings s) async {
    final DateTime? slot;
    try {
      slot = await _store.scheduleNextFree(entry.id);
    } catch (_) {
      if (mounted) _showSyncError();
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          slot == null
              ? s.calendarSlotTaken
              : s.calendarScheduledAt(s.calendarTime(slot)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double systemBottom = MediaQuery.viewPaddingOf(context).bottom;
    final double top = systemTop > 0 ? systemTop + 8 : 70;

    final bool desktop = useDesktopLayout(context);
    if (desktop) return _buildDesktop(context, s, c, top);

    // 与 HomePage 同一套底部换算：胶囊底边 + 安全区。
    final double barBottom =
        (systemBottom > AppSplashMetrics.homeIndicatorHeight
            ? systemBottom
            : AppSplashMetrics.homeIndicatorHeight) +
        AppTabBarMetrics.bottomInset;
    final double contentBottom = barBottom + AppTabBarMetrics.height + 16;

    return AnimatedBuilder(
      animation: _store,
      builder: (BuildContext context, Widget? _) => ColoredBox(
        color: c.bgCanvas,
        child: Stack(
          children: <Widget>[
            Column(
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.fromLTRB(20, top, 20, 0),
                  child: CalendarHeader(
                    title: _title(s),
                    strings: s,
                    onMenu: () => _openMenu(s),
                    onSearch: _openSearch,
                    onToday: _store.goToday,
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _store.view == CalendarView.day
                      ? CalendarWeekStrip(
                          store: _store,
                          strings: s,
                          onSelect: _store.select,
                        )
                      : CalendarViewSwitch(
                          current: _store.view,
                          strings: s,
                          onChanged: _store.setView,
                        ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: GestureDetector(
                    onHorizontalDragEnd: (DragEndDetails details) {
                      final double v = details.primaryVelocity ?? 0;
                      if (v.abs() < 220) return;
                      _store.shift(v < 0 ? 1 : -1);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _body(s, contentBottom),
                    ),
                  ),
                ),
              ],
            ),
            if (_sheetOpen)
              Positioned(
                left: 0,
                right: 0,
                bottom: desktop ? 16 : barBottom + AppTabBarMetrics.height + 8,
                child: UnscheduledSheet(
                  store: _store,
                  strings: s,
                  hover: _hover,
                  onClose: () => setState(() => _sheetOpen = false),
                  onSchedule: (CalendarEntry entry) =>
                      unawaited(_schedule(entry, s)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 桌面布局：左侧月历导航（选日 + 当日议程），右侧时间轴 / 周视图 / 月视图。
  ///
  /// 待安排抽屉仍留在右侧时间轴的 Stack 里：拖拽排期需要和时间轴共享同一个
  /// DragTarget 作用域，挪到侧栏会让「拖到空闲时段」失效。
  Widget _buildDesktop(
    BuildContext context,
    AppStrings s,
    AppSemanticColors c,
    double top,
  ) {
    const double sidebarWidth = 340;

    return AnimatedBuilder(
      animation: _store,
      builder: (BuildContext context, Widget? _) => ColoredBox(
        color: c.bgCanvas,
        child: Column(
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(24, top, 24, 0),
              child: CalendarHeader(
                title: _title(s),
                strings: s,
                onMenu: () => _openMenu(s),
                onSearch: _openSearch,
                onToday: _store.goToday,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: sidebarWidth,
                    child: Container(
                      decoration: BoxDecoration(
                        color: c.bgSurface,
                        border: Border(
                          right: BorderSide(color: c.borderSubtle),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                            child: CalendarViewSwitch(
                              current: _store.view,
                              strings: s,
                              onChanged: _store.setView,
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: MonthBoard(
                                store: _store,
                                strings: s,
                                // 侧栏选日后直接落到日视图，右侧同步显示这一天的日程。
                                onSelectDay: (DateTime day) {
                                  _store.select(day);
                                  if (_store.view != CalendarView.day) {
                                    _store.setView(CalendarView.day);
                                  }
                                },
                                onOpen: _openEntry,
                                bottomPadding: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Stack(
                      children: <Widget>[
                        Positioned.fill(
                          child: GestureDetector(
                            onHorizontalDragEnd: (DragEndDetails details) {
                              final double v = details.primaryVelocity ?? 0;
                              if (v.abs() < 220) return;
                              _store.shift(v < 0 ? 1 : -1);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: _body(s, 24),
                            ),
                          ),
                        ),
                        if (_sheetOpen)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 16,
                            child: UnscheduledSheet(
                              store: _store,
                              strings: s,
                              hover: _hover,
                              onClose: () => setState(() => _sheetOpen = false),
                              onSchedule: (CalendarEntry entry) =>
                                  unawaited(_schedule(entry, s)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(AppStrings s, double bottom) {
    switch (_store.view) {
      case CalendarView.day:
        return DayTimeline(
          store: _store,
          strings: s,
          onOpen: _openEntry,
          onToggleTask: _toggleEntry,
          onOpenUnscheduled: () => setState(() => _sheetOpen = true),
          hover: _hover,
          bottomPadding: bottom,
        );
      case CalendarView.week:
        return WeekTimeline(
          store: _store,
          strings: s,
          onOpen: _openEntry,
          onSelectDay: (DateTime day) {
            _store.select(day);
            _store.setView(CalendarView.day);
          },
          bottomPadding: bottom,
        );
      case CalendarView.month:
        return MonthBoard(
          store: _store,
          strings: s,
          onSelectDay: _store.select,
          onOpen: _openEntry,
          bottomPadding: bottom,
        );
    }
  }
}

/// 标题旁的下拉菜单：视图三选一 + 回到今天 + 规划这一周。
class _ViewMenu extends StatelessWidget {
  const _ViewMenu({
    required this.current,
    required this.strings,
    required this.onToday,
    required this.onPlan,
  });

  final CalendarView current;
  final AppStrings strings;
  final VoidCallback onToday;
  final VoidCallback onPlan;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double systemBottom = MediaQuery.viewPaddingOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppCalendarSheet.radius),
        ),
      ),
      padding: EdgeInsets.fromLTRB(20, 10, 20, systemBottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Center(
            child: Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: c.borderStrong,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            strings.calendarMenuTitle,
            style: AppTextStyles.bodySmallMedium.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          for (final CalendarView view in CalendarView.values)
            _MenuRow(
              key: Key('calendar_menu_${view.name}'),
              icon: switch (view) {
                CalendarView.day => Icons.view_day_outlined,
                CalendarView.week => Icons.view_week_outlined,
                CalendarView.month => Icons.calendar_view_month,
              },
              label: strings.calendarViewName(view.name),
              selected: view == current,
              colors: c,
              onTap: () => Navigator.of(context).pop(view),
            ),
          Divider(height: 17, color: c.borderSubtle),
          _MenuRow(
            key: const Key('calendar_menu_today'),
            icon: Icons.today_outlined,
            label: strings.calendarJumpToday,
            colors: c,
            onTap: onToday,
          ),
          _MenuRow(
            key: const Key('calendar_menu_plan'),
            icon: Icons.auto_awesome_outlined,
            label: strings.calendarPlanMenu,
            colors: c,
            onTap: onPlan,
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    super.key,
    required this.icon,
    required this.label,
    required this.colors,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final AppSemanticColors colors;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 48,
        child: Row(
          children: <Widget>[
            Icon(
              icon,
              size: 20,
              color: selected ? colors.textPrimary : colors.textSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.labelMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
            if (selected)
              Icon(Icons.check, size: 18, color: colors.textPrimary),
          ],
        ),
      ),
    );
  }
}
