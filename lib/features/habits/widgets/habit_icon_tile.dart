import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/habits/habits_data.dart';

/// 习惯的小图标方块（白底 + 细描边 + 圆角）。
///
/// G01/G02/G03/G05/G06 里尺寸各不相同（44 / 40 / 52 / 32），但「白底描边方块
/// 里放一个线性图标」的形态一致，所以收成一个控件，尺寸走参数。
class HabitIconTile extends StatelessWidget {
  const HabitIconTile({
    super.key,
    required this.icon,
    this.size = 44,
    this.iconSize = 22,
    this.radius = 13,
  });

  final HabitIcon icon;
  final double size;
  final double iconSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Icon(icon.data, size: iconSize, color: c.textPrimary),
    );
  }
}
