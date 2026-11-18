import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/today/widgets/day_ribbon_data.dart';

/// B01 的 Day Ribbon（node 2009:205）：362×136、圆角 20。
///
/// 轨道范围来自用户引导里填写的工作时间，色块来自真实任务与今日已完成的
/// 专注会话；「空档」= 现在到下班之间还没被占用的时间。没有任务 / 专注时
/// 只剩轨道和 now line，不再画设计稿里的示例块。
class DayRibbon extends StatelessWidget {
  const DayRibbon({super.key, required this.strings, required this.data});

  final AppStrings strings;
  final DayRibbonData data;

  Color _colorOf(DayRibbonKind kind, AppSemanticColors c) => switch (kind) {
    DayRibbonKind.meeting => c.bgMuted,
    DayRibbonKind.focus => c.highlightMarker,
    DayRibbonKind.task => c.bgContrast,
  };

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
                    strings.dayRibbonFree(data.freeMinutes),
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
                    for (final DayRibbonBlock block in data.blocks)
                      Positioned(
                        left: width * data.fractionOf(block.start),
                        top: 0,
                        width:
                            (width *
                                    (data.fractionOf(block.end) -
                                        data.fractionOf(block.start)))
                                .clamp(3.0, width),
                        height: 32,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: _colorOf(block.kind, c),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    if (data.nowFraction != null) ...<Widget>[
                      Positioned(
                        left: width * data.nowFraction! - 1,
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
                        left: width * data.nowFraction! - 4,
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
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 16,
                child: Stack(
                  children: <Widget>[
                    for (final DateTime tick in data.tickMarks)
                      Positioned.fill(
                        child: Align(
                          alignment: Alignment(
                            data.fractionOf(tick) * 2 - 1,
                            0,
                          ),
                          child: Text(
                            strings.dayRibbonClock(
                              TimeOfDay.fromDateTime(tick),
                            ),
                            maxLines: 1,
                            style: AppTextStyles.captionRegular.copyWith(
                              color: c.textTertiary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              _Legend(strings: strings, data: data, colors: c),
            ],
          );
        },
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.strings,
    required this.data,
    required this.colors,
  });

  final AppStrings strings;
  final DayRibbonData data;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    final List<(Color, String)> items = <(Color, String)>[
      if (data.meetingCount > 0)
        (colors.bgMuted, strings.dayRibbonMeeting(data.meetingCount)),
      if (data.focusMinutes > 0)
        (colors.highlightMarker, strings.dayRibbonFocus(data.focusMinutes)),
      if (data.taskCount > 0)
        (colors.bgContrast, strings.dayRibbonTasks(data.taskCount)),
    ];
    if (items.isEmpty) return const SizedBox.shrink();

    // 中文 / 测试字体下三项可能比轨道宽，整体等比缩小而不裁字。
    return SizedBox(
      width: double.infinity,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (int i = 0; i < items.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 16),
              _LegendItem(
                color: items[i].$1,
                label: items[i].$2,
                textColor: colors.textSecondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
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
