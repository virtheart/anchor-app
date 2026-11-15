import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// M03 Loading（node 2032:8323 / 2044:15310）。
///
/// 骨架屏：所有占位块都是设计稿已有的 `bg/muted`（外层）与 `bg/subtle`
/// （白卡内）语义色，深色下自动变成深灰；底部是 145×32 的
/// 「Syncing your day」胶囊。没有真实文字，也没有可点击控件。
class LoadingStatePage extends StatelessWidget {
  const LoadingStatePage({super.key, required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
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
          children: <Widget>[
            // Header 骨架：头像 + 两行文字 + 右侧两个圆。
            Row(
              children: <Widget>[
                _Block(width: 44, height: 44, radius: 22, color: c.bgMuted),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _Block(width: 110, height: 10, radius: 5, color: c.bgMuted),
                    const SizedBox(height: 8),
                    _Block(width: 160, height: 14, radius: 7, color: c.bgMuted),
                  ],
                ),
                const Spacer(),
                _Block(width: 40, height: 40, radius: 20, color: c.bgMuted),
                const SizedBox(width: 8),
                _Block(width: 40, height: 40, radius: 20, color: c.bgMuted),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                _Block(width: 120, height: 32, radius: 10, color: c.bgMuted),
                const Spacer(),
                _Block(width: 90, height: 32, radius: 16, color: c.bgMuted),
              ],
            ),
            const SizedBox(height: 16),
            _SkeletonCard(
              colors: c,
              height: 110,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _Block(width: 90, height: 12, radius: 6, color: c.bgSubtle),
                  const SizedBox(height: 12),
                  _Block(width: 330, height: 32, radius: 10, color: c.bgSubtle),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      _Block(
                        width: 70,
                        height: 10,
                        radius: 5,
                        color: c.bgSubtle,
                      ),
                      const SizedBox(width: 12),
                      _Block(
                        width: 80,
                        height: 10,
                        radius: 5,
                        color: c.bgSubtle,
                      ),
                      const SizedBox(width: 12),
                      _Block(
                        width: 60,
                        height: 10,
                        radius: 5,
                        color: c.bgSubtle,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: _Block(
                width: 140,
                height: 14,
                radius: 7,
                color: c.bgMuted,
              ),
            ),
            const SizedBox(height: 16),
            for (final double width in const <double>[
              200,
              170,
              220,
              150,
            ]) ...<Widget>[
              _SkeletonCard(
                colors: c,
                height: 62,
                child: Row(
                  children: <Widget>[
                    _Block(
                      width: 22,
                      height: 22,
                      radius: 11,
                      color: c.bgSubtle,
                    ),
                    const SizedBox(width: 12),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _Block(
                          width: width,
                          height: 12,
                          radius: 6,
                          color: c.bgSubtle,
                        ),
                        const SizedBox(height: 8),
                        _Block(
                          width: 120,
                          height: 10,
                          radius: 5,
                          color: c.bgSubtle,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            const Spacer(),
            Center(
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: c.bgPrimary,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.sync, size: 14, color: c.textOnPrimary),
                    const SizedBox(width: 8),
                    Text(
                      strings.syncingLabel,
                      style: AppTextStyles.bodySmallMedium.copyWith(
                        color: c.textOnPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({
    required this.colors,
    required this.height,
    required this.child,
  });

  final AppSemanticColors colors;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: colors.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
    ),
    child: child,
  );
}

class _Block extends StatelessWidget {
  const _Block({
    required this.width,
    required this.height,
    required this.radius,
    required this.color,
  });

  final double width;
  final double height;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}
