import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/widgets/anchor_skeleton.dart';

/// 首页加载态：按真实版面先铺一层灰块。
///
/// 结构与 [TodayPage] 一致（问候 → 大标题 → 日视图 → 任务卡），数据回来后
/// 位置不跳；底部胶囊说明"还在等同步"，比一个孤零零的转圈更能解释现在的状态。
class TodaySkeleton extends StatelessWidget {
  const TodaySkeleton({super.key, required this.top, required this.bottom});

  static const Key skeletonKey = Key('today_skeleton');

  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    return ColoredBox(
      key: skeletonKey,
      color: c.bgCanvas,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenMargin,
          top,
          AppSpacing.screenMargin,
          bottom,
        ),
        children: <Widget>[
          ExcludeSemantics(
            child: SkeletonShimmer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const SkeletonBox.circle(size: 44),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            SkeletonBox(width: 124, height: 12),
                            SizedBox(height: 8),
                            SkeletonBox(width: 168, height: 18),
                          ],
                        ),
                      ),
                      const SkeletonBox(width: 70, height: 44, radius: 22),
                      const SizedBox(width: 8),
                      const SkeletonBox.circle(size: 40),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: const <Widget>[
                      SkeletonBox(width: 118, height: 34),
                      Spacer(),
                      SkeletonBox(width: 96, height: 36, radius: 18),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const SkeletonBox(
                    width: double.infinity,
                    height: 88,
                    radius: AppRadius.xl,
                  ),
                  const SizedBox(height: 16),
                  const SkeletonBox(
                    width: double.infinity,
                    height: 132,
                    radius: AppRadius.xl,
                  ),
                  const SizedBox(height: 20),
                  const SkeletonBox(width: 88, height: 14),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          for (int i = 0; i < 3; i++) ...<Widget>[
            ExcludeSemantics(
              child: SkeletonShimmer(
                child: Container(
                  height: 76,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: c.bgSurface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Row(
                    children: const <Widget>[
                      SkeletonBox.circle(size: 22),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            SkeletonBox(width: 180, height: 13),
                            SizedBox(height: 9),
                            SkeletonBox(width: 108, height: 11),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (i < 2) const SizedBox(height: 8),
          ],
          const SizedBox(height: 24),
          Center(child: _SyncingPill(label: s.syncingToday)),
        ],
      ),
    );
  }
}

class _SyncingPill extends StatelessWidget {
  const _SyncingPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 1.6,
              valueColor: AlwaysStoppedAnimation<Color>(c.textOnPrimary),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: AppTextStyles.labelSmallSemiBold.copyWith(
              color: c.textOnPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
