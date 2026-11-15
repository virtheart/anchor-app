import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// B07 的三张统计卡（2h 10m / 3/3 / 12），B08 Step 3 复用同一套。
///
/// 设计稿 116×84、圆角 20、白底，数字 24 号、标签 12 号居中。
class ReviewStatCard extends StatelessWidget {
  const ReviewStatCard({
    super.key,
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      height: 84,
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: AppTextStyles.numberMedium.copyWith(color: c.textPrimary),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 三张统计卡并排，间距 8。
class ReviewStatRow extends StatelessWidget {
  const ReviewStatRow({
    super.key,
    required this.values,
    required this.labels,
  });

  final List<String> values;
  final List<String> labels;

  @override
  Widget build(BuildContext context) => Row(
        children: <Widget>[
          for (int i = 0; i < values.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: ReviewStatCard(value: values[i], label: labels[i]),
            ),
          ],
        ],
      );
}
