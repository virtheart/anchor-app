import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/insights/completed_log_page.dart';
import 'package:anchor_app/features/insights/insights_data.dart';
import 'package:anchor_app/features/insights/trends_page.dart';
import 'package:anchor_app/features/insights/widgets/insights_kit.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

/// I01 Weekly insights（node 2028:6111）。
///
/// 结构：周切换 42 + 2×2 统计卡（176×104）+「每日任务」柱状卡 362×174
/// + 洞察卡 362×110，块间距 14。
///
/// 交互：
///   ‹ › 翻到更早的周（本周不能再往后），所有数字与柱高一起变；
///   分享复制本周摘要（沿用 G 的 Clipboard + SnackBar 回执）；
///   「完成任务」卡 → I03 Completed log；
///   「每日任务」卡 → I02 Trends；
///   「Block it」把洞察卡切成已留出，并给一条回执。
class WeeklyInsightsPage extends StatefulWidget {
  const WeeklyInsightsPage({super.key, this.today});

  /// 注入固定日期便于测试周区间；不传用真实今天。
  final DateTime? today;

  static const Key shareKey = Key('insights_share');
  static const Key weekEarlierKey = Key('insights_week_earlier');
  static const Key weekLaterKey = Key('insights_week_later');
  static const Key tasksDoneCardKey = Key('insights_tasks_done_card');
  static const Key tasksByDayKey = Key('insights_tasks_by_day');
  static const Key blockItKey = Key('insights_block_it');

  @override
  State<WeeklyInsightsPage> createState() => _WeeklyInsightsPageState();
}

class _WeeklyInsightsPageState extends State<WeeklyInsightsPage> {
  int _weekOffset = 0;

  /// 按周记录「已留出」，翻回上一周不会把本周的状态带过去。
  final Set<int> _blockedWeeks = <int>{};

  DateTime get _today => widget.today ?? DateTime.now();

  void _shiftWeek(int delta) {
    final int next = _weekOffset + delta;
    if (next < 0 || next >= insightsWeeks.length) return;
    setState(() => _weekOffset = next);
  }

  void _openTrends() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => TrendsPage(today: _today)),
  );

  void _openCompleted() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => CompletedLogPage(today: _today)),
  );

  Future<void> _share(AppStrings s, InsightsWeek week) async {
    final String range = s.calendarWeekRange(
      insightsWeekStart(_today, _weekOffset),
    );
    await Clipboard.setData(
      ClipboardData(
        text: s.insightsShareText(
          range: range,
          tasks: '${week.tasksDone}',
          tasksDelta: week.tasksDelta,
          focus: week.focus,
          focusDelta: week.focusDelta,
          top3: week.top3,
          habits: week.habits,
          habitsDelta: week.habitsDelta,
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

  void _block(AppStrings s) {
    setState(() => _blockedWeeks.add(_weekOffset));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.insightsBlockedSnack),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final InsightsWeek week = insightsWeekAt(_weekOffset);
    final DateTime start = insightsWeekStart(_today, _weekOffset);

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
          offset: _weekOffset,
          range: s.calendarWeekRange(start),
          onEarlier: () => _shiftWeek(1),
          onLater: _weekOffset == 0 ? null : () => _shiftWeek(-1),
        ),
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            Expanded(
              child: _StatCard(
                key: WeeklyInsightsPage.tasksDoneCardKey,
                label: s.insightsStatTasksDone,
                value: '${week.tasksDone}',
                delta: s.insightsVsLastWeek(week.tasksDelta),
                positive: !week.tasksDelta.startsWith('-'),
                onTap: _openCompleted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: s.insightsStatFocus,
                value: week.focus,
                delta: s.insightsVsLastWeek(week.focusDelta),
                positive: !week.focusDelta.startsWith('-'),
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
                value: week.top3,
                delta: s.insightsTop3Note,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: s.insightsStatHabits,
                value: week.habits,
                delta: s.insightsVsLastWeek(week.habitsDelta),
                positive: week.habitsUp,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _TasksByDayCard(week: week, strings: s, colors: c, onTap: _openTrends),
        const SizedBox(height: 14),
        _InsightCard(
          week: week,
          strings: s,
          blocked: _blockedWeeks.contains(_weekOffset),
          onBlock: () => _block(s),
        ),
      ],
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
    required this.strings,
    required this.colors,
    required this.onTap,
  });

  final InsightsWeek week;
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
                    for (int i = 0; i < week.bars.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(width: 13),
                      Expanded(
                        child: _Bar(
                          height: week.bars[i],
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

  final InsightsWeek week;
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
