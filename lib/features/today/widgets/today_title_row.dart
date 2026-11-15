import 'dart:math' show pi;

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// B01 标题行：左边 Today（30/38），右边进度胶囊 `3/9 done`（102×32）。
///
/// 进度是 Today 唯一的核心状态；B06 首次运行没有任务，用 [showProgress] 关掉。
class TodayTitleRow extends StatelessWidget {
  const TodayTitleRow({
    super.key,
    required this.strings,
    required this.done,
    required this.total,
    this.showProgress = true,
  });

  final AppStrings strings;
  final int done;
  final int total;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return SizedBox(
      height: 38,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Text(
            strings.todayTitle,
            style: AppTextStyles.headingH1.copyWith(color: c.textPrimary),
          ),
          const Spacer(),
          if (showProgress)
            Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: c.bgSurface,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CustomPaint(
                    size: const Size(20, 20),
                    painter: _ProgressRingPainter(
                      fraction: total == 0 ? 0 : done / total,
                      track: c.borderDefault,
                      progress: c.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    strings.progressFraction(done, total),
                    style: AppTextStyles.labelSmallSemiBold.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    strings.doneSuffix,
                    style: AppTextStyles.captionRegular.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({
    required this.fraction,
    required this.track,
    required this.progress,
  });

  final double fraction;
  final Color track;
  final Color progress;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (size.shortestSide - 3) / 2;
    final Paint base = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawCircle(center, radius, base);

    final Paint value = Paint()
      ..color = progress
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * fraction.clamp(0.0, 1.0),
      false,
      value,
    );
  }

  @override
  bool shouldRepaint(_ProgressRingPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.track != track ||
      oldDelegate.progress != progress;
}
