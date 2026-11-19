import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/insights_api.dart';
import 'package:anchor_app/core/insights_store.dart';
import 'package:anchor_app/features/insights/completed_log_page.dart';
import 'package:anchor_app/features/insights/trends_page.dart';
import 'package:anchor_app/features/insights/widgets/insights_kit.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/anchor_skeleton.dart';

/// I01 Weekly insights（node 2028:6111）。
///
/// 数字全部来自服务端按用户时区聚合的完成记录：完成任务、活跃天数、
/// 三件事达成天数、最佳时段与每日柱状图同源，翻周会一起变化。
class WeeklyInsightsPage extends StatefulWidget {
  const WeeklyInsightsPage({super.key, this.store});

  /// 测试注入；不传时从 [InsightsScope] 取全局 store。
  final InsightsStore? store;

  static const Key shareKey = Key('insights_share');
  static const Key weekEarlierKey = Key('insights_week_earlier');
  static const Key weekLaterKey = Key('insights_week_later');
  static const Key tasksDoneCardKey = Key('insights_tasks_done_card');
  static const Key tasksByDayKey = Key('insights_tasks_by_day');
  static const Key blockItKey = Key('insights_block_it');
  static const Key retryKey = Key('insights_retry');

  @override
  State<WeeklyInsightsPage> createState() => _WeeklyInsightsPageState();
}

class _WeeklyInsightsPageState extends State<WeeklyInsightsPage> {
  InsightsStore? _store;
  int _weekOffset = 0;

  /// 按周记录「已留出」，翻回上一周不会把本周的状态带过去。
  final Set<int> _blockedWeeks = <int>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final InsightsStore store = widget.store ?? InsightsScope.of(context);
    if (!identical(store, _store)) {
      _store = store;
      scheduleMicrotask(store.ensureWeeks);
    }
  }

  void _shiftWeek(int delta, int count) {
    final int next = _weekOffset + delta;
    if (next < 0 || next >= count) return;
    setState(() => _weekOffset = next);
  }

  void _openTrends() => Navigator.of(context)
      .push<void>(MaterialPageRoute<void>(builder: (_) => const TrendsPage()));

  void _openCompleted() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => const CompletedLogPage()),
  );

  static String _signed(int value) => value > 0 ? '+$value' : '$value';

  Future<void> _share(AppStrings s, InsightsWeekData week) async {
    final String range = s.calendarWeekRange(week.weekStart);
    final String peak = week.peakStartHour == null
        ? '—'
        : s.insightsPeakValue(week.peakStartHour!, week.peakEndHour!);
    await Clipboard.setData(
      ClipboardData(
        text: s.insightsShareText(
          range: range,
          tasks: '${week.tasksDone}',
          tasksDelta: _signed(week.tasksDelta),
          activeDays: '${week.activeDays}',
          activeDelta: _signed(week.activeDaysDelta),
          top3: '${week.top3Days}/${week.top3Target}',
          peak: peak,
        ),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.insightsShareCopied),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _block(AppStrings s, InsightsWeekData week) {
    setState(() => _blockedWeeks.add(_weekOffset));
    final String window = week.peakStartHour == null
        ? '—'
        : s.insightsPeakValue(week.peakStartHour!, week.peakEndHour!);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.insightsBlockedSnack(window)),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final InsightsStore? store = _store;
    if (store == null) return const SizedBox.shrink();

    return ListenableBuilder(
      listenable: store,
      builder: (BuildContext context, Widget? _) {
        final List<InsightsWeekData> weeks = store.weeks;
        if (weeks.isEmpty) {
          return InsightsPageScaffold(
            title: s.insightsTitle,
            children: <Widget>[
              if (store.weeksFailed)
                _ErrorRetry(strings: s, onRetry: () => store.refreshWeeks())
              else
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: SkeletonList(rows: 3, rowHeight: 88),
                ),
            ],
          );
        }

        final int offset = _weekOffset.clamp(0, weeks.length - 1);
        final InsightsWeekData week = weeks[offset];
        final AppSemanticColors c = AppSemanticColors.of(context);
        final int maxDay = week.days.fold<int>(
          0,
          (int a, int b) => a > b ? a : b,
        );

        return InsightsPageScaffold(
          title: s.insightsTitle,
          trailing: <Widget>[
            InsightsCircleButton(
              key: WeeklyInsightsPage.shareKey,
              icon: Icons.ios_share_rounded,
              label: s.insightsShareCopied,
              onTap: () => _share(s, week),
            ),
          ],
          children: <Widget>[
            _WeekSwitcher(
              offset: offset,
              range: s.calendarWeekRange(week.weekStart),
              onEarlier: () => _shiftWeek(1, weeks.length),
              onLater: offset == 0 ? null : () => _shiftWeek(-1, weeks.length),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: _StatCard(
                    key: WeeklyInsightsPage.tasksDoneCardKey,
                    label: s.insightsStatTasksDone,
                    value: '${week.tasksDone}',
                    delta: s.insightsVsLastWeek(_signed(week.tasksDelta)),
                    positive: week.tasksDelta >= 0,
                    onTap: _openCompleted,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: s.insightsStatActiveDays,
                    value: '${week.activeDays}',
                    delta: s.insightsVsLastWeek(_signed(week.activeDaysDelta)),
                    positive: week.activeDaysDelta >= 0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: _StatCard(
                    label: s.insightsStatTop3,
                    value: '${week.top3Days}/${week.top3Target}',
                    delta: s.insightsTop3Note,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: s.insightsStatPeak,
                    value: week.peakStartHour == null
                        ? '—'
                        : s.insightsPeakValue(
                            week.peakStartHour!,
                            week.peakEndHour!,
                          ),
                    delta: s.insightsPeakNote(week.peakCount),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _TasksByDayCard(
              week: week,
              barHeights: <int>[
                for (final int count in week.days) _barHeight(count, maxDay),
              ],
              strings: s,
              colors: c,
              onTap: _openTrends,
            ),
            const SizedBox(height: 14),
            _InsightCard(
              week: week,
              strings: s,
              blocked: _blockedWeeks.contains(offset),
              onBlock: () => _block(s, week),
            ),
          ],
        );
      },
    );
  }

  /// 设计稿柱高 6–88：0 保持 6 的基线，最高的一天到 88。
  static int _barHeight(int count, int max) {
    if (count <= 0 || max <= 0) return 6;
    return 18 + (70 * count / max).round();
  }
}

class _ErrorRetry extends StatelessWidget {
  const _ErrorRetry({required this.strings, required this.onRetry});

  final AppStrings strings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return SizedBox(
      height: 240,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            strings.insightsLoadFailed,
            style: AppTextStyles.bodyMediumRegular.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            key: WeeklyInsightsPage.retryKey,
            onPressed: onRetry,
            child: Text(strings.insightsRetry),
          ),
        ],
      ),
    );
  }
}

/// 顶部周切换：左圆钮 + 周标题 / 日期区间 + 右圆钮。
class _WeekSwitcher extends StatelessWidget {
  const _WeekSwitcher({
    required this.offset,
    required this.range,
    required this.onEarlier,
    required this.onLater,
  });

  final int offset;
  final String range;
  final VoidCallback onEarlier;
  final VoidCallback? onLater;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    return SizedBox(
      height: 42,
      child: Row(
        children: <Widget>[
          InsightsCircleButton(
            key: WeeklyInsightsPage.weekEarlierKey,
            icon: Icons.chevron_left,
            label: s.insightsEarlierWeek,
            onTap: onEarlier,
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  s.insightsWeekTitle(offset),
                  maxLines: 1,
                  style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
                ),
                Text(
                  range,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    height: 18 / 12,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          InsightsCircleButton(
            key: WeeklyInsightsPage.weekLaterKey,
            icon: Icons.chevron_right,
            label: s.insightsLaterWeek,
            onTap: onLater,
          ),
        ],
      ),
    );
  }
}

/// 176×104 白卡：标签 / 24px 数字 / 差值。差值颜色 null 时为中性灰。
class _StatCard extends StatelessWidget {
  const _StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.delta,
    this.positive,
    this.onTap,
  });

  final String label;
  final String value;
  final String delta;
  final bool? positive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Color deltaColor = switch (positive) {
      true => c.textSuccess,
      false => c.textDanger,
      null => c.textSecondary,
    };

    final Widget card = Container(
      height: 104,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSmall.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.numberMedium.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            delta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSmall.copyWith(color: deltaColor),
          ),
        ],
      ),
    );

    if (onTap == null) return card;
    return Semantics(
      button: true,
      label: '$label, $value, $delta',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: card,
      ),
    );
  }
}

/// 362×174 柱状卡：标题 + 最佳日期 + 7 根 36 宽、圆角 8 的柱子。
class _TasksByDayCard extends StatelessWidget {
  const _TasksByDayCard({
    required this.week,
    required this.barHeights,
    required this.strings,
    required this.colors,
    required this.onTap,
  });

  final InsightsWeekData week;
  final List<int> barHeights;
  final AppStrings strings;
  final AppSemanticColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          '${strings.insightsTasksByDay}, ${strings.insightsBestDay(week.bestDay)}',
      excludeSemantics: true,
      child: GestureDetector(
        key: WeeklyInsightsPage.tasksByDayKey,
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 174,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      strings.insightsTasksByDay,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMediumMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    strings.insightsBestDay(week.bestDay),
                    maxLines: 1,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 110,
                child: Row(
                  children: <Widget>[
                    for (int i = 0; i < barHeights.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(width: 13),
                      Expanded(
                        child: _Bar(
                          height: barHeights[i],
                          label: strings.weekdayLetter(i + 1),
                          highlight: i + 1 == week.bestDay,
                          colors: colors,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.height,
    required this.label,
    required this.highlight,
    required this.colors,
  });

  final int height;
  final String label;
  final bool highlight;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    final bool empty = height <= 6;
    final Color color = highlight
        ? colors.bgPrimary
        : (empty ? colors.bgSubtle : colors.bgMuted);
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        Container(
          height: height.toDouble(),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}

/// 362×110 洞察卡：黄色品牌符号 + 标题 / 两行建议 + Block it。
class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.week,
    required this.strings,
    required this.blocked,
    required this.onBlock,
  });

  final InsightsWeekData week;
  final AppStrings strings;
  final bool blocked;
  final VoidCallback onBlock;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      height: 110,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const ProGlyph(size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.insightsInsightTitle(week.insightKey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  strings.insightsInsightBody(week.insightKey),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmallRegular.copyWith(
                    height: 16 / 12,
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Semantics(
                  button: true,
                  enabled: !blocked,
                  label: blocked
                      ? strings.insightsBlocked
                      : strings.insightsBlockIt,
                  child: GestureDetector(
                    key: WeeklyInsightsPage.blockItKey,
                    onTap: blocked ? null : onBlock,
                    behavior: HitTestBehavior.opaque,
                    child: SizedBox(
                      height: 18,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (blocked) ...<Widget>[
                            Icon(Icons.check, size: 14, color: c.textPrimary),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            blocked
                                ? strings.insightsBlocked
                                : strings.insightsBlockIt,
                            style: AppTextStyles.labelSmall.copyWith(
                              height: 18 / 12,
                              color: c.textPrimary,
                            ),
                          ),
                        ],
                      ),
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
