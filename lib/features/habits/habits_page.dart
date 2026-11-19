import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/desktop_layout.dart';
import 'package:anchor_app/features/habits/check_in_sheet.dart';
import 'package:anchor_app/features/habits/habit_detail_page.dart';
import 'package:anchor_app/features/habits/habit_scope.dart';
import 'package:anchor_app/features/habits/habit_stats_page.dart';
import 'package:anchor_app/features/habits/habits_data.dart';
import 'package:anchor_app/features/habits/new_habit_page.dart';
import 'package:anchor_app/features/habits/widgets/habit_icon_tile.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_skeleton.dart';

/// G01 Habits today：Habits Tab 的首屏。
///
/// 流程（设计稿没有原型连线，按控件语义推断）：
///   标题右侧柱状图标 → G05 Habit stats
///   标题右侧加号     → G02 New habit
///   点习惯卡         → G03 Habit detail
///   点右侧圆钮：
///     · 布尔型（晨跑 / 不看屏幕）→ 直接完成，圆变实心勾
///     · 计数型（喝水 5/8）→ G04 打卡弹层，圆环按进度画弧
///
/// 为什么要区分两种圆钮：设计稿里晨跑是实心勾、喝水是「环 + 加号」，
/// 环的外圈是当前进度，所以计数型必须先进弹层加数，不能一点就完成。
class HabitsPage extends StatefulWidget {
  const HabitsPage({super.key, this.store});

  final HabitsStore? store;

  @override
  State<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends State<HabitsPage> {
  HabitsStore? _store;
  HabitsStore? _fallback;
  bool _requested = false;

  HabitsStore get _s => _store!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final HabitsStore next =
        widget.store ??
        HabitStoreScope.maybeOf(context) ??
        (_fallback ??= HabitsStore());
    if (!identical(next, _store)) {
      _store = next;
      _requested = false;
    }
    if (_requested) return;
    _requested = true;
    // 初次加载会 notifyListeners，放到微任务里避开构建期间的 setState。
    scheduleMicrotask(_s.ensureLoaded);
  }

  @override
  void dispose() {
    _fallback?.dispose();
    super.dispose();
  }

  void _openStats() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => HabitStatsPage(store: _s)),
  );

  Future<void> _openNewHabit() async {
    final bool? created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => NewHabitPage(store: _s)),
    );
    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).newHabitStarted)),
      );
    }
  }

  void _openDetail(Habit habit) => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => HabitDetailPage(store: _s, habitId: habit.id),
    ),
  );

  Future<void> _onControlTap(Habit habit) async {
    try {
      if (!habit.counted) {
        await _s.toggle(habit.id);
        return;
      }
      final int? value = await showCheckInSheet(context, habit: habit);
      if (value != null) await _s.checkIn(habit.id, value);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).habitActionFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double top = systemTop > 0 ? systemTop + 8 : 70;
    // 桌面没有悬浮的底部胶囊，不需要给它留位。
    final double bottom = useDesktopLayout(context)
        ? 24
        : AppTabBarMetrics.height +
              AppTabBarMetrics.bottomInset +
              AppSplashMetrics.homeIndicatorHeight +
              16;

    return AnimatedBuilder(
      animation: _s,
      builder: (BuildContext context, Widget? _) {
        final HabitWeek week = _s.week ?? HabitWeek.of(DateTime.now());
        final bool failed = _s.failed && !_s.loaded;
        final bool firstLoad = !_s.isDemo && !_s.loaded && !failed;
        return ColoredBox(
          color: c.bgCanvas,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              useDesktopLayout(context) ? 32 : 20,
              top,
              useDesktopLayout(context) ? 32 : 20,
              bottom,
            ),
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      s.habitsTitle,
                      style: AppTextStyles.headingH1.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  AnchorRoundIconButton(
                    key: const Key('habits_stats'),
                    icon: Icons.bar_chart_rounded,
                    label: s.habitStatsTitle,
                    onTap: _openStats,
                  ),
                  const SizedBox(width: 8),
                  AnchorRoundIconButton(
                    key: const Key('habits_new'),
                    icon: Icons.add,
                    label: s.newHabitTitle,
                    onTap: _openNewHabit,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (firstLoad)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: SkeletonList(rows: 4, rowHeight: 64),
                )
              else if (failed)
                _LoadFailed(
                  message: s.habitLoadFailed,
                  retryLabel: s.habitRetry,
                  onRetry: _s.refresh,
                )
              else if (_s.total == 0)
                _EmptyState(strings: s, onStart: _openNewHabit)
              else ...<Widget>[
                _DateStrip(week: week, strings: s),
                const SizedBox(height: 16),
                _SummaryBar(
                  done: _s.doneCount,
                  total: _s.total,
                  streak: _s.longestStreak,
                  strings: s,
                ),
                const SizedBox(height: 24),
                if (useDesktopLayout(context))
                  // 桌面：早 / 晚两组并排。
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: _Section(
                          label: s.habitsMorning,
                          habits: _s.section(HabitSection.morning),
                          strings: s,
                          onOpen: _openDetail,
                          onControl: _onControlTap,
                        ),
                      ),
                      const SizedBox(width: 32),
                      Expanded(
                        child: _Section(
                          label: s.habitsEvening,
                          habits: _s.section(HabitSection.evening),
                          strings: s,
                          onOpen: _openDetail,
                          onControl: _onControlTap,
                        ),
                      ),
                    ],
                  )
                else ...<Widget>[
                  _Section(
                    label: s.habitsMorning,
                    habits: _s.section(HabitSection.morning),
                    strings: s,
                    onOpen: _openDetail,
                    onControl: _onControlTap,
                  ),
                  const SizedBox(height: 24),
                  _Section(
                    label: s.habitsEvening,
                    habits: _s.section(HabitSection.evening),
                    strings: s,
                    onOpen: _openDetail,
                    onControl: _onControlTap,
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 80),
      child: Column(
        children: <Widget>[
          Icon(Icons.cloud_off, size: 32, color: c.textTertiary),
          const SizedBox(height: 12),
          Text(
            message,
            style: AppTextStyles.bodySmallMedium.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: Text(retryLabel)),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.strings, required this.onStart});

  final AppStrings strings;
  final Future<void> Function() onStart;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: <Widget>[
          Icon(Icons.self_improvement, size: 40, color: c.textTertiary),
          const SizedBox(height: 14),
          Text(
            strings.habitEmptyTitle,
            style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            strings.habitEmptyBody,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmallMedium.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(onPressed: onStart, child: Text(strings.newHabitTitle)),
        ],
      ),
    );
  }
}

/// 本周日期条：`M 10 / T 11 / W 12`，过去的实心、今天描边、未来灰环。
class _DateStrip extends StatelessWidget {
  const _DateStrip({required this.week, required this.strings});

  final HabitWeek week;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        for (final HabitDay day in week.days)
          SizedBox(
            width: 44,
            child: Column(
              children: <Widget>[
                Text(
                  strings.weekdayLetter(day.date.weekday),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: day.isToday ? c.textPrimary : c.textTertiary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: day.hasRing ? c.bgPrimary : Colors.transparent,
                    border: day.hasRing
                        ? null
                        : Border.all(
                            color: day.isToday
                                ? c.textPrimary
                                : c.borderDefault,
                            width: 1.5,
                          ),
                  ),
                  child: Text(
                    '${day.date.day}',
                    style: AppTextStyles.numberXSmall.copyWith(
                      color: day.hasRing
                          ? c.textOnPrimary
                          : (day.isToday ? c.textPrimary : c.textTertiary),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 黑色汇总条：左边 `2 of 4` + 一句说明，右边白色胶囊显示最长连续天数。
class _SummaryBar extends StatelessWidget {
  const _SummaryBar({
    required this.done,
    required this.total,
    required this.streak,
    required this.strings,
  });

  final int done;
  final int total;
  final int streak;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  strings.habitSummary(done, total),
                  style: AppTextStyles.headingH3.copyWith(
                    color: c.textOnPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  strings.habitSummaryLine(done, total),
                  style: AppTextStyles.bodySmallMedium.copyWith(
                    color: c.textOnPrimary.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.bolt, size: 14, color: c.textPrimary),
                const SizedBox(width: 5),
                Text(
                  strings.dayStreak(streak),
                  style: AppTextStyles.labelSmallSemiBold.copyWith(
                    color: c.textPrimary,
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

/// 一个分组（MORNING / EVENING）：大写小标题 + 一串习惯卡。
class _Section extends StatelessWidget {
  const _Section({
    required this.label,
    required this.habits,
    required this.strings,
    required this.onOpen,
    required this.onControl,
  });

  final String label;
  final List<Habit> habits;
  final AppStrings strings;
  final ValueChanged<Habit> onOpen;
  final ValueChanged<Habit> onControl;

  @override
  Widget build(BuildContext context) {
    if (habits.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AnchorSectionLabel(label),
        const SizedBox(height: 12),
        for (int i = 0; i < habits.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 8),
          _HabitCard(
            habit: habits[i],
            strings: strings,
            onTap: () => onOpen(habits[i]),
            onControl: () => onControl(habits[i]),
          ),
        ],
      ],
    );
  }
}

/// 习惯卡：图标 + 名称 + 第二行说明 + 右侧状态圆钮。
class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.habit,
    required this.strings,
    required this.onTap,
    required this.onControl,
  });

  final Habit habit;
  final AppStrings strings;
  final VoidCallback onTap;
  final VoidCallback onControl;

  String _subtitle() => strings.habitSubtitle(
    progress: habit.progress,
    goal: habit.goal,
    unit: strings.habitUnit(habit.unit.key),
    cadence: strings.habitCadence(habit.cadence.key),
    goalText: habit.goalText == null
        ? null
        : strings.habitGoalText(habit.goalText!),
    streak: habit.streak,
    usesStreak: habit.subtitleUsesStreak,
  );

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Material(
      color: c.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: c.borderSubtle),
          ),
          child: Row(
            children: <Widget>[
              HabitIconTile(icon: habit.icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      strings.habitName(habit.nameKey),
                      style: AppTextStyles.headingH5.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _subtitle(),
                      style: AppTextStyles.bodySmallMedium.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              KeyedSubtree(
                key: Key('habit_toggle_${habit.id}'),
                child: _HabitControl(habit: habit, onTap: onControl),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 右侧 40 的状态圆钮，三种形态对应设计稿的三条习惯。
class _HabitControl extends StatelessWidget {
  const _HabitControl({required this.habit, required this.onTap});

  final Habit habit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    if (habit.counted && !habit.done) {
      return Semantics(
        button: true,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                SizedBox(
                  width: 40,
                  height: 40,
                  child: CircularProgressIndicator(
                    value: habit.ratio.clamp(0, 1),
                    strokeWidth: 2.5,
                    backgroundColor: c.accentSkySubtle,
                    valueColor: AlwaysStoppedAnimation<Color>(c.accentSky),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Icon(Icons.add, size: 14, color: c.textPrimary),
              ],
            ),
          ),
        ),
      );
    }

    final bool done = habit.done;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? c.bgPrimary : Colors.transparent,
            border: done ? null : Border.all(color: c.borderStrong, width: 2),
          ),
          child: done
              ? Icon(Icons.check, size: 18, color: c.textOnPrimary)
              : null,
        ),
      ),
    );
  }
}

/// 习惯的 `3 mi` / `8 glasses` 之类的目标文案，散落在几处，收在 AppStrings。
