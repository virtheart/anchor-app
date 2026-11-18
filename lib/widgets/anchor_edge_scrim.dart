import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// 页面边缘的渐变模糊层：贴边最实，向内连模糊带底色一起淡出到透明。
///
/// 顶边压住滚到状态栏下面的内容；底边把悬浮 Tab 栏周围的内容收住，
/// 避免列表和导航栏抢同一块视觉重心。自身不接收点击。
class AnchorEdgeScrim extends StatelessWidget {
  const AnchorEdgeScrim({
    super.key,
    required this.color,
    this.fromTop = true,
  });

  /// 页面底色。贴边一侧完全不透明，保证状态栏 / 导航栏后面是干净的底。
  final Color color;

  /// true：从顶部实色向下淡出；false：从底部实色向上淡出。
  final bool fromTop;

  /// 顶部起点的额外加深量：状态栏图标附近保持完全不透明，
  /// 避免下面的内容透上来和系统图标叠在一起。
  static const double _deepen = 0.06;

  static const double blurSigma = 16;

  @override
  Widget build(BuildContext context) {
    final Alignment anchor = fromTop
        ? Alignment.topCenter
        : Alignment.bottomCenter;
    final Alignment fadeTo = fromTop
        ? Alignment.bottomCenter
        : Alignment.topCenter;
    final Color edge = fromTop
        ? Color.alphaBlend(
            const Color(0xFF000000).withValues(alpha: _deepen),
            color,
          )
        : color;

    return IgnorePointer(
      // BackdropFilter 本身不认渐变，用 ShaderMask 把「模糊 + 底色」一起
      // 按 alpha 递减遮掉，否则模糊会一直延伸到层的边缘，留下一条灰边。
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (Rect rect) => LinearGradient(
          begin: anchor,
          end: fadeTo,
          colors: <Color>[
            Colors.white,
            Colors.white,
            Colors.white.withValues(alpha: 0.35),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const <double>[0, 0.6, 0.88, 1],
        ).createShader(rect),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: blurSigma,
              sigmaY: blurSigma,
            ),
            child: ColoredBox(color: edge),
          ),
        ),
      ),
    );
  }
}
