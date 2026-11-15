import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// Tab Bar 最右侧的 Capture 按钮：48 × 48 白底圆形 + 加号。
///
/// 和 Tab 的激活胶囊同尺寸同圆角，所以直接复用 [AppTabBarMetrics.itemSize]。
class AnchorCaptureButton extends StatelessWidget {
  const AnchorCaptureButton({
    super.key,
    required this.onTap,
    required this.label,
  });

  final VoidCallback onTap;

  /// 无障碍文案。
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: AppTabBarMetrics.itemSize,
          height: AppTabBarMetrics.itemSize,
          decoration: BoxDecoration(
            color: AppTabBarColors.pill,
            borderRadius: BorderRadius.circular(AppTabBarMetrics.itemRadius),
          ),
          child: Center(
            child: Image.asset(
              'assets/icons/nav/plus.png',
              width: AppTabBarMetrics.captureIconSize,
              height: AppTabBarMetrics.captureIconSize,
              color: AppTabBarColors.content,
              colorBlendMode: BlendMode.srcIn,
            ),
          ),
        ),
      ),
    );
  }
}
