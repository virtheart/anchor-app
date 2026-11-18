import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// C02 的声波（设计稿 24 根 6 宽的竖条、间距 4、最高 80）。
///
/// 接了真实录音后，竖条高度乘以实时音量 [level]，说话时起伏、安静时收缩；
/// 没有电平（比如测试里的假会话）时退回固定的正弦相位，看起来仍是「在说话」。
/// 中段 9 条用 `text/primary`、两侧用 `border/strong`，与设计稿的深浅一致。
class VoiceWaveform extends StatefulWidget {
  const VoiceWaveform({super.key, this.active = true, this.level});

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

  /// 实时音量 0–1；null 时用内置的正弦起伏。
  final ValueListenable<double>? level;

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
        animation: Listenable.merge(<Listenable>[
          _controller,
          if (widget.level != null) widget.level!,
        ]),
        builder: (BuildContext context, Widget? _) {
          final double t = _controller.value * 2 * math.pi;
          final double? level = widget.level?.value;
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
                        (level == null
                            ? 0.72 + 0.28 * math.sin(t + i * 0.55)
                            : (0.28 + 0.72 * level) *
                                  (0.86 + 0.14 * math.sin(t + i * 0.55))),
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
