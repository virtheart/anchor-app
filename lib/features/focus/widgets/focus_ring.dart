import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// F01–F03 的大圆环：外圈刻度、底环 + 剩余进度弧 + 弧尾黄点。
///
/// [progress] 是「剩余比例」：开始 1.0，倒计时结束 0.0，与设计稿 F02 一致。
class FocusRing extends StatelessWidget {
  const FocusRing({
    super.key,
    required this.progress,
    required this.child,
    this.size = 232,
  });

  final double progress;
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _FocusRingPainter(
          progress: progress.clamp(0, 1),
          track: c.bgSubtle,
          active: c.bgPrimary,
          tick: c.borderDefault,
          endpoint: c.highlightMarker,
          surface: c.bgSurface,
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _FocusRingPainter extends CustomPainter {
  _FocusRingPainter({
    required this.progress,
    required this.track,
    required this.active,
    required this.tick,
    required this.endpoint,
    required this.surface,
  });

  final double progress;
  final Color track;
  final Color active;
  final Color tick;
  final Color endpoint;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double radius = size.width / 2 - 16;
    final double tickRadius = size.width / 2 - 2;

    final Paint tickPaint = Paint()
      ..color = tick
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 60; i++) {
      final double angle = -math.pi / 2 + i * math.pi / 30;
      final Offset direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + direction * (tickRadius - 7),
        center + direction * tickRadius,
        tickPaint,
      );
    }

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..color = track,
    );

    if (progress <= 0) return;

    final Rect rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round
        ..color = active,
    );

    final double endAngle = -math.pi / 2 + 2 * math.pi * progress;
    final Offset point =
        center + Offset(math.cos(endAngle), math.sin(endAngle)) * radius;
    canvas.drawCircle(point, 10, Paint()..color = endpoint);
    canvas.drawCircle(
      point,
      10,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = surface,
    );
  }

  @override
  bool shouldRepaint(_FocusRingPainter old) =>
      old.progress != progress ||
      old.track != track ||
      old.active != active ||
      old.tick != tick ||
      old.endpoint != endpoint ||
      old.surface != surface;
}
