import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// C02 的声波（设计稿 24 根 6 宽的竖条、间距 4、最高 80）。
///
/// 没有接真实录音电平，用固定的一组高度 + 一条正弦相位让它们此起彼伏：
/// 每条的高度 = 设计稿高度 × (0.72 + 0.28·sin)，看起来就是「在说话」。
/// 中段 9 条用 `text/primary`、两侧用 `border/strong`，与设计稿的深浅一致。
class VoiceWaveform extends StatefulWidget {
  const VoiceWaveform({super.key, this.active = true});

  static const Key waveformKey = Key('voice_waveform');

  /// 设计稿 24 根竖条的高度，直接照抄。
  static const List<double> bars = <double>[
    10, 18, 28, 40, 56, 72, 58, 44, 30, 64, 80, 62, //
    40, 24, 36, 52, 30, 18, 12, 22, 34, 20, 12, 8,
  ];

  static const double barWidth = 6;
  static const double barGap = 4;

  /// 中段高亮的下标区间（设计稿 8–16 是深色）。
  static const int darkFrom = 8;
  static const int darkTo = 16;

  final bool active;

  @override
  State<VoiceWaveform> createState() => _VoiceWaveformState();
}

class _VoiceWaveformState extends State<VoiceWaveform>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void didUpdateWidget(covariant VoiceWaveform oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.active && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return SizedBox(
      key: VoiceWaveform.waveformKey,
      height: 120,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? _) {
          final double t = _controller.value * 2 * math.pi;
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              for (int i = 0; i < VoiceWaveform.bars.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: VoiceWaveform.barGap),
                Container(
                  width: VoiceWaveform.barWidth,
                  height: math.max(
                    6,
                    VoiceWaveform.bars[i] *
                        (0.72 + 0.28 * math.sin(t + i * 0.55)),
                  ),
                  decoration: BoxDecoration(
                    color:
                        i >= VoiceWaveform.darkFrom && i <= VoiceWaveform.darkTo
                        ? c.textPrimary
                        : c.borderStrong,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
