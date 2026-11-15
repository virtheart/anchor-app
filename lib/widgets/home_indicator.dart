import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// 设计稿的 Home Indicator：144 × 5、radius full、距底 8。
/// Splash（浅色条）与 Welcome（深色条）共用。
/// 返回的是 Positioned，必须放在 Stack 的 children 里。
class HomeIndicator extends StatelessWidget {
  const HomeIndicator({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: AppSplashMetrics.homeIndicatorBottom,
      child: Center(
        child: Container(
          width: AppSplashMetrics.homeIndicatorWidth,
          height: AppSplashMetrics.homeIndicatorThickness,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
        ),
      ),
    );
  }
}
