import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/habit_api.dart';
import 'package:anchor_app/features/habits/habits_data.dart';
import 'package:anchor_app/features/habits/widgets/habit_icon_tile.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// G05 Habit stats：周 / 月 / 年三档的完成率视图。
///
/// 设计稿只有 Month 一档的数值（82% / +9% vs Oct / 12 根柱子），Week 与 Year
/// 的数值放在 [HabitStatsRangeX] 里，切换只换数字与对比文案，版式不变。
/// 右上角分享没有对应的设计稿弹层，所以这里做成「复制一段统计摘要」+
/// 轻提示，比放一个点不动的按钮诚实。
class HabitStatsPage extends StatefulWidget {
  const HabitStatsPage({super.key, required this.store});

  final HabitsStore store;

  @override
  State<HabitStatsPage> createState() => _HabitStatsPageState();
}

class _HabitStatsPageState extends State<HabitStatsPage> {
  HabitStatsRange _range = HabitStatsRange.month;

  @override
  void initState() {
    super.initState();
    // 首次拉取会 notifyListeners，放到微任务里避开构建期间的通知。
    scheduleMicrotask(widget.store.ensureStats);
  }

  int get _bars => _range == HabitStatsRange.week ? 7 : 12;

  int get _completion =>
      widget.store.statsFor(_range)?.completion ?? _range.completion;

  Future<void> _share() async {
    final AppStrings s = AppStrings.of(context);
    final DateTime now = DateTime.now();
    final String text =
        '${s.habitStatsTitle} · ${s.monthName(now.month)} '
        '$_completion%';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.habitStatsCopied)));
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double top = MediaQuery.viewPaddingOf(context).top;
    final double bottom = 24 + MediaQuery.viewPaddingOf(context).bottom;

    return AnimatedBuilder(
      animation: widget.store,
      builder: (BuildContext context, Widget? _) {
        // 这些值都依赖 store，必须在 builder 内求值，否则通知到达时仍是旧值。
        final DateTime now = DateTime.now();
        final HabitStatsRangeData? stats = widget.store.statsFor(_range);
        final bool demo = widget.store.isDemo;
        final bool loading =
            !demo && stats == null && !widget.store.statsFailed;
        final bool failed = !demo && stats == null && widget.store.statsFailed;
        final List<double> series =
            stats?.series ??
            habitChartSeries(_range, widget.store.habits.length + _range.index);
        final int completion = stats?.completion ?? _range.completion;
        final int delta = stats?.delta ?? _range.delta;
        final DateTime start = _range == HabitStatsRange.year
            ? DateTime(now.year, now.month - (_bars - 1))
            : now.subtract(Duration(days: _bars - 1));
        final DateTime prev = _range == HabitStatsRange.year
            ? DateTime(now.year, now.month - 12)
            : (now.month == 1
                  ? DateTime(now.year - 1, 12)
                  : DateTime(now.year, now.month - 1));

        return Scaffold(
          backgroundColor: c.bgCanvas,
          body: Column(
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(20, top > 0 ? top + 6 : 62, 20, 0),
                child: AnchorPageTopBar(
                  title: s.habitStatsTitle,
                  onBack: () => Navigator.of(context).pop(),
                  trailing: <Widget>[
                    AnchorRoundIconButton(
                      key: const Key('habit_stats_share'),
                      icon: Icons.ios_share,
                      label: s.habitShare,
                      onTap: _share,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(20, 14, 20, bottom),
                  children: <Widget>[
                    _RangeSwitch(
                      value: _range,
                      labels: <HabitStatsRange, String>{
                        HabitStatsRange.week: s.habitRangeWeek,
                        HabitStatsRange.month: s.habitRangeMonth,
                        HabitStatsRange.year: s.habitRangeYear,
                      },
                      onChanged: (HabitStatsRange v) =>
                          setState(() => _range = v),
                    ),
                    const SizedBox(height: 14),
                    if (failed)
                      _StatsFailed(
                        message: s.habitStatsFailed,
                        retryLabel: s.habitRetry,
                        onRetry: () => widget.store.loadStats(force: true),
                      )
                    else if (loading)
                      const Padding(
                        padding: EdgeInsets.only(top: 60),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else ...<Widget>[
                      _OverviewCard(
                        title: s.habitCompletionIn(
                          _range == HabitStatsRange.year
                              ? '${now.year}'
                              : s.monthName(now.month),
                        ),
                        value: '$completion%',
                        deltaLabel: s.habitDelta(
                          delta,
                          _range == HabitStatsRange.year
                              ? '${now.year - 1}'
                              : s.monthShort(prev.month),
                        ),
                        series: series,
                        startLabel: _range == HabitStatsRange.year
                            ? s.monthShort(start.month)
                            : '${s.monthShort(start.month)} ${start.day}',
                        endLabel: _range == HabitStatsRange.year
                            ? s.monthShort(now.month)
                            : '${s.monthShort(now.month)} ${now.day}',
                      ),
                      const SizedBox(height: 14),
                      _ByHabitCard(
                        habits: widget.store.habits,
                        title: s.habitByHabit,
                        strings: s,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatsFailed extends StatelessWidget {
  const _StatsFailed({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 60),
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

/// 三档切换：选中项是实心黑药丸，与设计稿一致（不是描边）。
class _RangeSwitch extends StatelessWidget {
  const _RangeSwitch({
    required this.value,
    required this.labels,
    required this.onChanged,
  });

  final HabitStatsRange value;
  final Map<HabitStatsRange, String> labels;
  final ValueChanged<HabitStatsRange> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      height: 40,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        children: <Widget>[
          for (final MapEntry<HabitStatsRange, String> e in labels.entries)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(e.key),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: e.key == value ? c.bgPrimary : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    e.value,
                    style:
                        (e.key == value
                                ? AppTextStyles.labelSmallSemiBold
                                : AppTextStyles.labelSmall)
                            .copyWith(
                              color: e.key == value
                                  ? c.textOnPrimary
                                  : c.textSecondary,
                            ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 完成率概览：大数字 + 对比胶囊 + 柱状图 + 首尾日期。
class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.title,
    required this.value,
    required this.deltaLabel,
    required this.series,
    required this.startLabel,
    required this.endLabel,
  });

  final String title;
  final String value;
  final String deltaLabel;
  final List<double> series;
  final String startLabel;
  final String endLabel;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: AppTextStyles.captionMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 2),
          Row(
            children: <Widget>[
              Text(
                value,
                key: const Key('habit_stats_value'),
                style: AppTextStyles.numberLarge.copyWith(color: c.textPrimary),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.fromLTRB(6, 4, 8, 4),
                decoration: BoxDecoration(
                  color: c.bgSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.trending_up, size: 12, color: c.textPrimary),
                    const SizedBox(width: 4),
                    Text(
                      deltaLabel,
                      style: AppTextStyles.labelSmallSemiBold.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                for (int i = 0; i < series.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: Container(
                      // 60–105 的高度区间：最矮的柱子也看得出是一根柱子。
                      height: 60 + series[i].clamp(0.0, 1.0) * 45,
                      decoration: BoxDecoration(
                        color: i == series.length - 1
                            ? c.bgPrimary
                            : c.borderDefault,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Text(
                startLabel,
                style: AppTextStyles.bodySmallMedium.copyWith(
                  color: c.textTertiary,
                ),
              ),
              const Spacer(),
              Text(
                endLabel,
                style: AppTextStyles.bodySmallMedium.copyWith(
                  color: c.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 按习惯拆分的完成率：名称 + 百分比 + 细进度条。
class _ByHabitCard extends StatelessWidget {
  const _ByHabitCard({
    required this.habits,
    required this.title,
    required this.strings,
  });

  final List<Habit> habits;
  final String title;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: AppTextStyles.labelMedium.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 14),
          for (int i = 0; i < habits.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 14),
            _HabitRateRow(habit: habits[i], strings: strings),
          ],
        ],
      ),
    );
  }
}

class _HabitRateRow extends StatelessWidget {
  const _HabitRateRow({required this.habit, required this.strings});

  final Habit habit;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Row(
      children: <Widget>[
        HabitIconTile(icon: habit.icon, size: 32, iconSize: 16, radius: 10),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      strings.habitName(habit.nameKey),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmallMedium.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${habit.rate}%',
                    style: AppTextStyles.numberXSmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: Stack(
                  children: <Widget>[
                    Container(height: 6, color: c.bgSubtle),
                    FractionallySizedBox(
                      widthFactor: (habit.rate / 100).clamp(0.0, 1.0),
                      child: Container(height: 6, color: c.bgPrimary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
