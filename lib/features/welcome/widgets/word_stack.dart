import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// 上半 5 行词堆栈：第 3 行为黄色高亮块和当前词，其余淡化为未激活词。
/// [index] 是当前状态；窗口以当前词为第 3 行循环取词。
class WordStack extends StatelessWidget {
  const WordStack({
    super.key,
    required this.index,
    required this.strings,
    required this.x,
    required this.y,
  });

  static const List<double> _rowY = <double>[92, 146, 200, 274, 328];

  final int index;
  final AppStrings strings;
  final double Function(double) x;
  final double Function(double) y;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final int count = strings.words.length;
    final String word = strings.words[index];
    final double width = strings.markWidths[index];

    return Stack(
      children: <Widget>[
        // 以当前词为第 3 行，前后各取 2 个，循环取词。
        for (int i = 0; i < count; i++)
          if (i != 2)
            Positioned(
              left: x(20),
              top: y(_rowY[i]),
              width: x(362),
              child: Text(
                strings.words[(index + i - 2) % count],
                style: AppTextStyles.displayMedium.copyWith(
                  color: AppWelcomeColors.inactiveWordOf(context),
                ),
              ),
            ),
        Positioned(
          left: x(20),
          top: y(200),
          width: x(width),
          height: y(64),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.highlightMarker,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
        Positioned(
          left: x(26),
          top: y(204),
          width: x(width - 12),
          height: y(56),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              word,
              // 黄色 Highlight Mark 上的激活词两态都是 ink，见 highlight/on-marker。
              style: AppTextStyles.displayLarge.copyWith(
                color: c.highlightOnMarker,
              ),
            ),
          ),
        ),
        Positioned(
          left: x(width + 32),
          top: y(221),
          child: Text(
            (index + 1).toString().padLeft(2, '0'),
            style: AppTextStyles.numberSmall.copyWith(color: c.textTertiary),
          ),
        ),
      ],
    );
  }
}
