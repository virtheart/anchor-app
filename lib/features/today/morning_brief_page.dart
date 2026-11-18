import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/today/today_scenarios.dart';
import 'package:anchor_app/features/today/today_task.dart';
import 'package:anchor_app/features/today/widgets/task_card.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';

/// B03 Morning brief（node 2009:574 / 2044:6239）。
///
/// 早间简报是「当天第一次打开」的全屏页：顶部标题 + 日期 + 一句当天概览，
/// 下面依次是 Start with 任务卡、两个统计卡、连续记录行，底部一颗主按钮。
/// 按 2026-11-15 的产品决策，设计稿的 `Plan my day` 改为 `Start my day`，
/// 次要按钮 `Just show my list` 直接删掉（只有 B01 一种视图）。
class MorningBriefPage extends StatelessWidget {
  const MorningBriefPage({
    super.key,
    required this.data,
    this.onStart,
    this.onClose,
  });

  static const Key closeKey = Key('morning_brief_close');
  static const Key primaryKey = Key('morning_brief_primary');

  final MorningBriefData data;

  /// 「Start my day」的回调；不传就关闭本页。
  final VoidCallback? onStart;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double top = systemTop > 0 ? systemTop + 8 : 70;
    final double systemBottom = MediaQuery.viewPaddingOf(context).bottom;
    final double bottom = systemBottom > 0
        ? systemBottom + 8
        : AppSplashMetrics.homeIndicatorHeight;

    void start() {
      if (onStart != null) {
        onStart!();
      } else {
        Navigator.of(context).maybePop();
      }
    }

    void close() {
      if (onClose != null) {
        onClose!();
      } else {
        Navigator.of(context).maybePop();
      }
    }

    // 全屏路由必须有 Material 祖先：否则 debug 构建会给所有 Text 画黄色
    // 「缺少 Material」提示线（真机上很显眼）。
    return Material(
      color: c.bgCanvas,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenMargin,
          top,
          AppSpacing.screenMargin,
          bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Header：黄色符号块 + 标题 + 右上关闭。
            Row(
              children: <Widget>[
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: c.highlightMarker,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.visibility_outlined,
                    size: 18,
                    color: c.highlightOnMarker,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  s.briefTitle,
                  style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
                ),
                const Spacer(),
                Semantics(
                  button: true,
                  label: s.closeLabel,
                  child: GestureDetector(
                    key: closeKey,
                    onTap: close,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: c.bgSurface,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(Icons.close, size: 20, color: c.textPrimary),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      data.dateTimeLabel,
                      style: AppTextStyles.bodyMediumRegular.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      data.headline,
                      style: AppTextStyles.headingH3.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _StartWithCard(strings: s, colors: c, task: data.startTask),
                    const SizedBox(height: 16),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _BriefStatCard(
                            strings: s,
                            colors: c,
                            icon: Icons.schedule,
                            value: '${data.overdueCount}',
                            label: s.briefOverdue,
                            detail: s.briefOverdueDetail,
                            accent: data.overdueCount > 0 ? c.textDanger : null,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _BriefStatCard(
                            strings: s,
                            colors: c,
                            icon: Icons.calendar_today_outlined,
                            value: '${data.remainingCount}',
                            label: s.briefToday,
                            detail: s.briefTodayDetail(data.remainingCount),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _BriefStreakCard(
                      strings: s,
                      colors: c,
                      days: data.focusStreak,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            AnchorActionButton(
              key: primaryKey,
              label: s.morningBriefPrimary,
              icon: Icons.auto_awesome,
              onTap: start,
            ),
          ],
        ),
      ),
    );
  }
}

/// Start with 白卡：复用 B01 的 TaskCard，下面接一句为什么先做它。
class _StartWithCard extends StatelessWidget {
  const _StartWithCard({
    required this.strings,
    required this.colors,
    required this.task,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final TodayTask task;

  @override
  Widget build(BuildContext context) => Container(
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
            Icon(Icons.track_changes, size: 16, color: colors.textSecondary),
            const SizedBox(width: 6),
            Text(
              strings.briefStartWith,
              style: AppTextStyles.bodySmallMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TaskCard(task: task, strings: strings, onToggle: () {}),
        const SizedBox(height: 12),
        Text(
          strings.briefWhy,
          style: AppTextStyles.bodyMediumRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    ),
  );
}

/// 两个并排的统计卡：图标 → 数字 → 标签 → 说明。
class _BriefStatCard extends StatelessWidget {
  const _BriefStatCard({
    required this.strings,
    required this.colors,
    required this.icon,
    required this.value,
    required this.label,
    required this.detail,
    this.accent,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final IconData icon;
  final String value;
  final String label;
  final String detail;

  /// 需要强调的指标（当前为「超时未处理」）用突出色。
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final Color foreground = accent ?? colors.textPrimary;
    return Container(
      height: 176,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent == null ? colors.bgSurface : colors.bgDangerSubtle,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: accent == null ? colors.borderDefault : accent!,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: foreground),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTextStyles.numberMedium.copyWith(color: foreground),
          ),
          Text(
            label,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: accent ?? colors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            detail,
            maxLines: 2,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// 连续记录行：左侧闪电图标 + 两行说明，右侧大数字。
class _BriefStreakCard extends StatelessWidget {
  const _BriefStreakCard({
    required this.strings,
    required this.colors,
    required this.days,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final int days;

  @override
  Widget build(BuildContext context) => Container(
    height: 64,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: colors.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
    ),
    child: Row(
      children: <Widget>[
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: colors.borderDefault),
          ),
          alignment: Alignment.center,
          child: Icon(Icons.bolt_outlined, size: 20, color: colors.textPrimary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                strings.briefFocusStreak,
                maxLines: 1,
                style: AppTextStyles.bodySmallMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              Text(
                strings.briefFocusStreakDetail(days),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmallRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Text(
          '$days',
          style: AppTextStyles.numberMedium.copyWith(color: colors.textPrimary),
        ),
      ],
    ),
  );
}
