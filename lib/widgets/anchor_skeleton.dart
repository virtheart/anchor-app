import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// 骨架屏基元。
///
/// 数据没回来之前先用灰色块占住版面，避免"转圈 → 内容突然撑开"的跳动。
/// 高光沿宽度扫过，浅色主题是白色高光、深色主题是提亮，两套主题都不过分刺眼。
class SkeletonShimmer extends StatefulWidget {
  const SkeletonShimmer({super.key, required this.child});

  final Widget child;

  @override
  State<SkeletonShimmer> createState() => _SkeletonShimmerState();
}

class _SkeletonShimmerState extends State<SkeletonShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color base = c.bgPrimarySubtle;
    final Color highlight = dark
        ? Color.alphaBlend(Colors.white.withValues(alpha: 0.08), base)
        : Colors.white;

    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        final double t = _controller.value * 1.6 - 0.3;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (Rect bounds) => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: <Color>[base, highlight, base],
            stops: <double>[
              (t - 0.25).clamp(0.0, 1.0),
              t.clamp(0.0, 1.0),
              (t + 0.25).clamp(0.0, 1.0),
            ],
          ).createShader(bounds),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// 列表页占位：若干张等高卡片。
///
/// 首页之外（习惯、洞察、完成记录）的首次加载都用它，比页面正中一个转圈
/// 更接近最终版式，数据回来时不至于整块往下跳。
class SkeletonList extends StatelessWidget {
  const SkeletonList({
    super.key,
    this.rows = 4,
    this.rowHeight = 72,
    this.leading = true,
    this.padding = EdgeInsets.zero,
  });

  final int rows;
  final double rowHeight;
  final bool leading;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Padding(
      padding: padding,
      child: SkeletonShimmer(
        child: Column(
          children: <Widget>[
            for (int i = 0; i < rows; i++) ...<Widget>[
              Container(
                height: rowHeight,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: c.bgSurface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Row(
                  children: <Widget>[
                    if (leading) ...<Widget>[
                      const SkeletonBox.circle(size: 20),
                      const SizedBox(width: 14),
                    ],
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const <Widget>[
                          SkeletonBox(width: 168, height: 13),
                          SizedBox(height: 9),
                          SkeletonBox(width: 96, height: 11),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (i < rows - 1) const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

/// 一个占位灰块。颜色跟着主题走，放进 [SkeletonShimmer] 里才会上高光。
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = AppRadius.sm,
    this.circle = false,
  });

  const SkeletonBox.circle({super.key, required double size})
    : width = size,
      height = size,
      radius = AppRadius.full,
      circle = true;

  final double? width;
  final double height;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      width: circle ? height : width,
      height: height,
      decoration: BoxDecoration(
        color: c.bgPrimarySubtle,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
