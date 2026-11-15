import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// B01 的 Day Ribbon（node 2009:205）：362×136、圆角 20。
///
/// 时间感不靠 B02 的 Morning / Afternoon 分组：一根 8→20 点的轨道 + 会议 /
/// 专注 / 任务色块 + now line 就够了。色块位置按设计稿相对轨道宽度的比例，
/// 所以宽屏窄屏都能自适应；颜色全部走语义色，Light / Dark 自动取值。
class DayRibbon extends StatelessWidget {
  const DayRibbon({super.key, required this.strings});

  final AppStrings strings;

  // 设计稿轨道 330 宽，四个色块与 now line 的相对位置。
  static const List<_Block> _blocks = <_Block>[
    _Block(0.0864, 0.0773, _BlockKind.event),
    _Block(0.2114, 0.1189, _BlockKind.focus),
    _Block(0.4197, 0.0773, _BlockKind.task),
    _Block(0.6280, 0.0773, _BlockKind.event),
  ];
  static const double _nowFraction = 0.2678;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double width = constraints.maxWidth;
          final List<Color> legendColors = <Color>[
            c.bgMuted,
            c.highlightMarker,
            c.bgContrast,
          ];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    strings.yourDay,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    strings.freeTimeValue,
                    style: AppTextStyles.labelSmallSemiBold.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    strings.freeTimeSuffix,
                    style: AppTextStyles.captionRegular.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 32,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.bgSubtle,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    for (final _Block b in _blocks)
                      Positioned(
                        left: width * b.start,
                        top: 0,
                        width: width * b.width,
                        height: 32,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: b.colorOf(c),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    // now line：上下各超出轨道 6，顶端再叠一个 8×8 圆点。
                    Positioned(
                      left: width * _nowFraction - 1,
                      top: -6,
                      width: 2,
                      height: 44,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.textPrimary,
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                    ),
                    Positioned(
                      left: width * _nowFraction - 4,
                      top: -10,
                      width: 8,
                      height: 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.textPrimary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  for (final String hour in const <String>[
                    '8',
                    '10',
                    '12',
                    '2',
                    '4',
                    '6',
                    '8',
                  ])
                    Text(
                      hour,
                      style: AppTextStyles.captionRegular.copyWith(
                        color: c.textTertiary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              // 中文 / 测试字体下三项可能比轨道宽，整体等比缩小而不裁字。
              SizedBox(
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      for (int i = 0; i < 3; i++) ...<Widget>[
                        if (i > 0) const SizedBox(width: 16),
                        _LegendItem(
                          color: legendColors[i],
                          label: strings.dayLegend[i],
                          textColor: c.textSecondary,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

enum _BlockKind { event, focus, task }

class _Block {
  const _Block(this.start, this.width, this.kind);

  final double start;
  final double width;
  final _BlockKind kind;

  Color colorOf(AppSemanticColors c) => switch (kind) {
    _BlockKind.event => c.bgMuted,
    _BlockKind.focus => c.highlightMarker,
    _BlockKind.task => c.bgContrast,
  };
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.textColor,
  });

  final Color color;
  final String label;
  final Color textColor;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
        child: const SizedBox(width: 10, height: 10),
      ),
      const SizedBox(width: 6),
      Text(
        label,
        style: AppTextStyles.captionRegular.copyWith(color: textColor),
      ),
    ],
  );
}
