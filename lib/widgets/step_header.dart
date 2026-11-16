import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// A05/A07 与 A08–A11 共用的「Active step」：28×28 图标 → 14 → 30/38 标题
/// → 8 → 16/24 描述。设计稿 y 坐标分别是 214 / 256 / 302。
class StepHeader extends StatelessWidget {
  const StepHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          icon,
          size: AppOnboardingMetrics.stepIconSize,
          color: c.textPrimary,
        ),
        const SizedBox(height: 14),
        Text(
          title,
          style: AppTextStyles.headingH1.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          description,
          style: AppTextStyles.bodyLargeRegular.copyWith(color: c.textTertiary),
        ),
      ],
    );
  }
}
