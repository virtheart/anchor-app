import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// A01 Splash 的 Symbol 入场动画。
///
/// 出现方式：背后柔光先扩散再散去，Symbol 同时淡入、轻微上移，
/// 并用 easeOutBack 做一次很小的回弹放大，最后停在居中白色 Symbol——
/// 也就是设计稿的静止态，不残留任何动画装饰。
///
/// 组件自己持有 AnimationController，页面只负责调度与布局。
class SplashLogo extends StatefulWidget {
  const SplashLogo({super.key});

  /// 入场总时长；页面据此安排停留时间。
  static const Duration duration = Duration(milliseconds: 900);

  /// 便于测试读取柔光透明度，验证动画结束后已完全散去。
  static const Key glowKey = Key('splash_logo_glow');

  @override
  State<SplashLogo> createState() => _SplashLogoState();
}

class _SplashLogoState extends State<SplashLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;
  late final Animation<double> _glow;
  late final Animation<double> _glowScale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: SplashLogo.duration,
    )..forward();

    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.5, curve: Curves.easeOutCubic),
    );
    _scale = Tween<double>(begin: 0.84, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 0.7, curve: Curves.easeOutBack),
      ),
    );
    _slide = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0, 0.6, curve: Curves.easeOutCubic),
          ),
        );

    // 柔光：先亮起后散去，首尾都是 0，结束时画面与设计稿完全一致。
    _glow = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: 0,
          end: 0.55,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 35,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: 0.55,
          end: 0,
        ).chain(CurveTween(curve: Curves.easeIn)),
        weight: 65,
      ),
    ]).animate(_controller);
    _glowScale = Tween<double>(
      begin: 0.65,
      end: 1.6,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Image 作为 AnimatedBuilder 的 child，动画期间不重复构建。
    final Widget symbol = Image.asset(
      'assets/images/anchor_symbol.png',
      width: AppSplashMetrics.symbolWidth,
      height: AppSplashMetrics.symbolHeight,
      semanticLabel: AppStrings.of(context).brandLabel,
    );

    return AnimatedBuilder(
      animation: _controller,
      child: symbol,
      builder: (BuildContext context, Widget? child) {
        return Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Opacity(
              key: SplashLogo.glowKey,
              opacity: _glow.value,
              child: Transform.scale(
                scale: _glowScale.value,
                child: const _Glow(),
              ),
            ),
            FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: ScaleTransition(scale: _scale, child: child),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Symbol 背后的一层白色径向柔光，直径 240（动画参数，不是设计稿尺寸）。
class _Glow extends StatelessWidget {
  const _Glow();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      height: 240,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: <Color>[
            AppSplashColors.logoGlow,
            AppSplashColors.logoGlowTransparent,
          ],
        ),
      ),
    );
  }
}
