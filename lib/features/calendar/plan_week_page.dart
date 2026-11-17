import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';

/// E06 Plan the week：一周负载 + 一条可执行的调整建议 + 本周前三 + 锁定按钮。
///
/// 设计稿标题是 `Plan next week`（在周日规划下一周）。这一版的入口在日历标题
/// 菜单里，规的始终是「当前正在看的那一周」，所以标题按实际情况在
/// `规划下周` / `规划这一周` 之间切换，日期范围也取真实的那一周。
///
/// 柱状图的数字不是写死的：按每天的日程 + 专注时长算；`Fix` 会把最重那天
/// 没完成的任务挪到相邻工作日（真实改数据），挪完柱子会立刻变。
class PlanWeekPage extends StatefulWidget {
  const PlanWeekPage({super.key, this.store});

  /// 日历 Tab 传自己的 store，规划结果与日历共用一份；从 Profile 的 Goals
  /// 直接进来时为空，由页面自己创建并释放。
  final CalendarStore? store;

  @override
  State<PlanWeekPage> createState() => _PlanWeekPageState();
}

class _PlanWeekPageState extends State<PlanWeekPage> {
  late final CalendarStore _store = widget.store ?? CalendarStore();
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final TaskStore? tasks = TaskStoreScope.maybeOf(context);
    if (tasks != null) _store.attach(tasks);
  }

  @override
  void dispose() {
    if (widget.store == null) _store.dispose();
    super.dispose();
  }

  Future<void> _fix() async {
    if (_busy) return;
    setState(() => _busy = true);
    final AppStrings s = AppStrings.of(context);
    try {
      final int moved = await _store.applyPlanFix();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            moved == 0 ? s.calendarBalanced : s.calendarTasksMoved(moved),
          ),
        ),
      );
    } catch (_) {
      if (mounted) _showSyncError();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _lockIn() async {
    if (_busy) return;
    setState(() => _busy = true);
    final AppStrings s = AppStrings.of(context);
    // 先拿到 messenger 再 pop：pop 之后这一页的 Scaffold 已经从树上摘掉，
    // 提示要落在下面那层（日历页）的 Scaffold 上。
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final int moved = await _store.lockInWeek();
      if (!mounted) return;
      Navigator.of(context).maybePop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            moved > 0
                ? '${s.calendarWeekLocked} · ${s.calendarTasksMoved(moved)}'
                : s.calendarWeekLocked,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        _showSyncError();
      }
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

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double systemBottom = MediaQuery.viewPaddingOf(context).bottom;

    return AnimatedBuilder(
      animation: _store,
      builder: (BuildContext context, Widget? _) {
        final WeekPlan plan = _store.planWeek();
        final DateTime monday = weekDays(_store.focusDate).first;
        final bool nextWeek = !isSameDay(weekStart(_store.today), monday);
        final DateTime friday = addDays(monday, 4);

        return Scaffold(
          backgroundColor: c.bgCanvas,
          body: Column(
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(20, systemTop + 8, 20, 0),
                child: SizedBox(
                  height: 40,
                  child: Row(
                    children: <Widget>[
                      GestureDetector(
                        key: const Key('plan_close'),
                        onTap: () => Navigator.of(context).maybePop(),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: c.bgSurface,
                            shape: BoxShape.circle,
                            border: Border.all(color: c.borderDefault),
                          ),
                          child: Icon(
                            Icons.close,
                            size: 20,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            nextWeek
                                ? s.calendarPlanTitle
                                : s.calendarPlanThisWeek,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.headingH5.copyWith(
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 92,
                        child: Text(
                          s.calendarDateRangeShort(monday, friday),
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmallMedium.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Column(
                    children: <Widget>[
                      _LoadCard(plan: plan, strings: s, colors: c),
                      if (!plan.balanced) ...<Widget>[
                        const SizedBox(height: 12),
                        _InsightRow(
                          plan: plan,
                          strings: s,
                          colors: c,
                          onFix: () => unawaited(_fix()),
                        ),
                      ],
                      const SizedBox(height: 12),
                      _GoalsCard(
                        goals: _store.weekGoals(),
                        strings: s,
                        colors: c,
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, systemBottom + 16),
                child: GestureDetector(
                  key: const Key('plan_lock_in'),
                  onTap: _busy ? null : () => unawaited(_lockIn()),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      color: c.bgPrimary,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          Icons.lock_outline,
                          size: 20,
                          color: c.textOnPrimary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          s.calendarLockIn,
                          style: AppTextStyles.labelLarge.copyWith(
                            color: c.textOnPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 负载卡：标题行 + 五根柱 + 「你通常每天 X 小时」图例。
class _LoadCard extends StatelessWidget {
  const _LoadCard({
    required this.plan,
    required this.strings,
    required this.colors,
  });

  final WeekPlan plan;
  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    int maxMinutes = 1;
    for (final DayLoad load in plan.loads) {
      if (load.minutes > maxMinutes) maxMinutes = load.minutes;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  strings.calendarWeekGlance,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Text(
                strings.calendarHoursPlanned(plan.totalMinutes),
                style: AppTextStyles.bodySmallMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                for (final DayLoad load in plan.loads)
                  Expanded(
                    child: _LoadBar(
                      load: load,
                      maxMinutes: maxMinutes,
                      // 只有「确实偏重」时才标红：挪完任务进入平衡状态后，
                      // 最高的那根柱子仍是最大值，但已经不该报警了。
                      heaviest:
                          !plan.balanced &&
                          plan.heaviest != null &&
                          isSameDay(plan.heaviest!.date, load.date),
                      strings: strings,
                      colors: colors,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Container(
                width: 16,
                height: 2,
                decoration: BoxDecoration(
                  color: colors.borderStrong,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                strings.calendarUsualPerDay(plan.usualMinutes),
                style: AppTextStyles.captionRegular.copyWith(
                  color: colors.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LoadBar extends StatelessWidget {
  const _LoadBar({
    required this.load,
    required this.maxMinutes,
    required this.heaviest,
    required this.strings,
    required this.colors,
  });

  final DayLoad load;
  final int maxMinutes;
  final bool heaviest;
  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    // 柱区可用高度 = 140 − 数值(16) − 间距(6+6) − 星期(16)。
    const double maxBar = 96;
    final double ratio = maxMinutes == 0 ? 0 : load.minutes / maxMinutes;
    final double height = load.minutes == 0
        ? 4
        : (ratio * maxBar).clamp(6, maxBar);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        Text(
          load.minutes == 0 ? '0' : strings.calendarHours(load.minutes),
          maxLines: 1,
          style: AppTextStyles.labelSmall.copyWith(
            color: heaviest ? colors.textDanger : colors.textSecondary,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          key: Key(
            'plan_bar_${load.date.year}_${load.date.month}_${load.date.day}',
          ),
          width: 46,
          height: height,
          decoration: BoxDecoration(
            color: heaviest ? colors.bgDanger : colors.textDisabled,
            borderRadius: BorderRadius.circular(AppRadius.sm + 2),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          strings.weekdayShort(load.date),
          maxLines: 1,
          style: AppTextStyles.labelSmall.copyWith(
            color: colors.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

/// 洞察条：`周四偏重，把 2 项任务挪到周三？` + 一个 Fix。
class _InsightRow extends StatelessWidget {
  const _InsightRow({
    required this.plan,
    required this.strings,
    required this.colors,
    required this.onFix,
  });

  final WeekPlan plan;
  final AppStrings strings;
  final AppSemanticColors colors;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final DayLoad heaviest = plan.heaviest!;
    final DateTime target = plan.fixTarget!;
    final int count = plan.movableTasks.length > 2
        ? 2
        : plan.movableTasks.length;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: colors.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: colors.highlightMarker,
              borderRadius: BorderRadius.circular(7),
            ),
            alignment: Alignment.center,
            child: Icon(Icons.bolt, size: 14, color: colors.highlightOnMarker),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              strings.calendarHeavyInsight(heaviest.date, count, target),
              style: AppTextStyles.bodySmallMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            key: const Key('plan_fix'),
            onTap: onFix,
            behavior: HitTestBehavior.opaque,
            child: Text(
              strings.calendarFix,
              style: AppTextStyles.labelMedium.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 本周前三：真实的 P1 高亮任务，没有就给一行空态说明。
class _GoalsCard extends StatelessWidget {
  const _GoalsCard({
    required this.goals,
    required this.strings,
    required this.colors,
  });

  final List<CalendarEntry> goals;
  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: colors.bgPrimary,
              borderRadius: BorderRadius.circular(AppRadius.xs),
            ),
            child: Text(
              strings.calendarTopThree,
              style: AppTextStyles.labelMedium.copyWith(
                color: colors.textOnPrimary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (goals.isEmpty)
            Text(
              strings.calendarNoGoals,
              style: AppTextStyles.bodySmallMedium.copyWith(
                color: colors.textTertiary,
              ),
            )
          else
            for (int i = 0; i < goals.length; i++)
              SizedBox(
                height: 32,
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.bgSubtle,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        goals[i].title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmallMedium.copyWith(
                          color: goals[i].done
                              ? colors.textTertiary
                              : colors.textPrimary,
                          decoration: goals[i].done
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: colors.textTertiary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
