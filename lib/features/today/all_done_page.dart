import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/today/today_scenarios.dart';
import 'package:anchor_app/features/today/widgets/review_stat_card.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';

/// B07 All done（node 2010:913 / 2061:8979）。
///
/// 全完成态：顶部完成清单 + 黄色徽标、标题与说明、三张统计卡、
/// 明天的预览卡，底部「Start evening review」主按钮与「Plan tomorrow」次按钮。
/// 设计稿这一页没有底部 Tab Bar，所以由全屏路由承载，不放在 HomePage 的
/// IndexedStack 里。
class AllDonePage extends StatelessWidget {
  const AllDonePage({
    super.key,
    required this.data,
    this.onStartReview,
    this.onPlanTomorrow,
  });

  static const Key primaryKey = Key('all_done_primary');
  static const Key secondaryKey = Key('all_done_secondary');
  static const Key tomorrowCardKey = Key('all_done_tomorrow');

  final AllDoneData data;
  final VoidCallback? onStartReview;
  final VoidCallback? onPlanTomorrow;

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
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const SizedBox(height: 40),
                    _CompletedList(
                      strings: s,
                      colors: c,
                      titles: data.completedTitles,
                      total: data.total,
                    ),
                    const SizedBox(height: 28),
                    Text(
                      s.allDoneTitle(data.total),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.headingH1.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.allDoneSubtitle,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyLargeRegular.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 28),
                    ReviewStatRow(
                      values: <String>[
                        s.focusMinutesShort(data.focusMinutes),
                        '${data.topThreeDone}/${data.topThreeTotal}',
                        '${data.streak}',
                      ],
                      labels: <String>[
                        s.focusLabel,
                        s.topThreeLabel,
                        s.streakDays,
                      ],
                    ),
                    const SizedBox(height: 24),
                    _TomorrowPreview(
                      strings: s,
                      colors: c,
                      count: data.tomorrowCount,
                      first: data.tomorrowFirst,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            AnchorActionButton(
              key: primaryKey,
              label: s.startEveningReview,
              icon: Icons.nightlight_round,
              onTap: onStartReview ?? () {},
            ),
            AnchorTextAction(
              key: secondaryKey,
              label: s.planTomorrow,
              onTap: onPlanTomorrow ?? () {},
            ),
          ],
        ),
      ),
    );
  }
}

/// 完成清单：带删除线的任务，右上角悬浮黄色完成徽标。
class _CompletedList extends StatelessWidget {
  const _CompletedList({
    required this.strings,
    required this.colors,
    required this.titles,
    required this.total,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final List<String> titles;
  final int total;

  @override
  Widget build(BuildContext context) {
    final List<String> rows = titles;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Container(
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          child: Column(
            children: <Widget>[
              for (int i = 0; i < rows.length; i++) ...<Widget>[
                if (i > 0)
                  Container(
                    height: 1,
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    color: colors.borderSubtle,
                  ),
                SizedBox(
                  height: 52,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: colors.bgPrimary,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.check,
                            size: 14,
                            color: colors.textOnPrimary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            rows[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodyLargeRegular.copyWith(
                              color: colors.textSecondary,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Positioned(
          right: 12,
          top: -16,
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: colors.highlightMarker,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            alignment: Alignment.center,
            child: Text(
              '$total/$total',
              style: AppTextStyles.labelLarge.copyWith(
                color: colors.highlightOnMarker,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 明天的预览卡（设计稿 362×76）。
class _TomorrowPreview extends StatelessWidget {
  const _TomorrowPreview({
    required this.strings,
    required this.colors,
    required this.count,
    required this.first,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final int count;
  final String? first;

  @override
  Widget build(BuildContext context) => Container(
    key: AllDonePage.tomorrowCardKey,
    height: 76,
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
          child: Icon(
            Icons.upload_outlined,
            size: 20,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                count > 0
                    ? strings.tomorrowHas(count)
                    : strings.tomorrowNothing,
                maxLines: 1,
                style: AppTextStyles.bodyMediumMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              Text(
                first == null
                    ? strings.tomorrowNothing
                    : strings.tomorrowFirstTask(first!),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMediumRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Icon(Icons.chevron_right, size: 20, color: colors.textSecondary),
      ],
    ),
  );
}
