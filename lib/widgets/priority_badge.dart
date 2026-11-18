import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// P1–P4 的统一配色：P1 红、P2 橙、P3 蓝、P4 中性灰。
Color priorityAccentColor(int priority, AppSemanticColors c) =>
    switch (priority.clamp(1, 4)) {
      1 => c.accentRed,
      2 => c.accentOrange,
      3 => c.accentSky,
      _ => c.textTertiary,
    };

Color prioritySoftColor(int priority, AppSemanticColors c) =>
    switch (priority.clamp(1, 4)) {
      1 => c.accentRedSubtle,
      2 => c.accentOrangeSubtle,
      3 => c.accentSkySubtle,
      _ => c.bgSubtle,
    };

/// 任务卡右上角 / 列表里的 `P1`–`P4` 色标。
///
/// 底色取对应优先级的浅色，文字与图标用主色，扫一眼就能区分档位。
class PriorityBadge extends StatelessWidget {
  const PriorityBadge({
    super.key,
    required this.priority,
    this.width = 31,
    this.height = 22,
    this.style,
  });

  /// 1–4；越界按 P4 处理。
  final int priority;
  final double width;
  final double height;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final int value = priority.clamp(1, 4);
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: prioritySoftColor(value, c),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        'P$value',
        style: (style ?? AppTextStyles.labelSmallSemiBold).copyWith(
          color: priorityAccentColor(value, c),
        ),
      ),
    );
  }
}
