import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/habits/widgets/habit_icon_tile.dart';
import 'package:anchor_app/features/habits/habits_data.dart';

/// G06 Streak milestone：连续打卡达成里程碑时的庆祝页。
///
/// 入口：G03 点「连续」那张数字卡（里程碑是连续天数的成果，放在它的
/// 详情里最顺），以及计数型习惯打卡后连续天数刚好处在 7 的倍数时自动弹出。
///
/// 版式照设计稿：黄色高亮块里的大数字、下面 7 个小方块（最后一格是今天）、
/// 一行标题 + 两行说明、徽章卡、底部 Share / Keep going。
class StreakMilestonePage extends StatelessWidget {
  const StreakMilestonePage({
    super.key,
    this.days = 21,
    this.badge = HabitIcon.book,
  });

  final int days;
  final HabitIcon badge;

  Future<void> _share(BuildContext context) async {
    final AppStrings s = AppStrings.of(context);
    await Clipboard.setData(
      ClipboardData(text: '${s.milestoneHeadline} · ${s.milestoneBadgeBody}'),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.habitStatsCopied)));
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double top = MediaQuery.viewPaddingOf(context).top;
    final double bottom = 16 + MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, top, 20, bottom),
          child: Column(
            children: <Widget>[
              const Spacer(flex: 3),
              Container(
                width: 151,
                height: 100,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.highlightMarker,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: Text(
                      '$days',
                      style: AppTextStyles.numberHero.copyWith(
                        color: c.highlightOnMarker,
                        height: 1,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  for (int i = 0; i < 7; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 8),
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: i == 6 ? c.highlightMarker : c.bgPrimary,
                        borderRadius: BorderRadius.circular(7),
                        border: i == 6
                            ? Border.all(color: c.highlightOnMarker, width: 1)
                            : null,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 22),
              Text(
                s.milestoneHeadline,
                textAlign: TextAlign.center,
                style: AppTextStyles.headingH2.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                s.milestoneBody,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyLargeRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: c.bgSurface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: c.borderSubtle),
                ),
                child: Row(
                  children: <Widget>[
                    HabitIconTile(
                      icon: badge,
                      size: 44,
                      iconSize: 22,
                      radius: 13,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            s.milestoneBadgeTitle,
                            style: AppTextStyles.labelMedium.copyWith(
                              color: c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.milestoneBadgeBody,
                            style: AppTextStyles.captionRegular.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(flex: 4),
              Row(
                children: <Widget>[
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: OutlinedButton.icon(
                        key: const Key('milestone_share'),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: c.bgSurface,
                          foregroundColor: c.textPrimary,
                          side: BorderSide(color: c.borderDefault),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => _share(context),
                        icon: const Icon(Icons.ios_share, size: 18),
                        label: Text(
                          s.habitShare,
                          style: AppTextStyles.headingH5.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: FilledButton(
                        key: const Key('milestone_keep_going'),
                        style: FilledButton.styleFrom(
                          backgroundColor: c.bgPrimary,
                          foregroundColor: c.textOnPrimary,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          s.milestoneKeepGoing,
                          style: AppTextStyles.headingH5.copyWith(
                            color: c.textOnPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
