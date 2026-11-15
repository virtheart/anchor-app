import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/login_provider.dart';
import 'package:anchor_app/features/auth/email_auth_page.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/welcome/widgets/welcome_background.dart';
import 'package:anchor_app/features/welcome/widgets/welcome_content.dart';
import 'package:anchor_app/features/welcome/widgets/word_stack.dart';

/// Welcome 页面：只负责状态调度、手势与整体布局编排。
///
/// 具体 UI 拆在 widgets/ 下：背景、上半词堆栈、下半内容、按钮；
/// Home Indicator 是 Splash / Welcome 共用的 lib/widgets/home_indicator.dart。
///
/// 5 个状态，下半 5 组文案与上半 5 个词一一对应；每 5 秒自动推进一格，
/// 上半区域也可手动上下滑动，每次一格，并重新计时 5 秒。
/// 设计稿：A02/A03/A04（node 2054:9549 / 2054:9596 / 2054:9651），402 × 874 画布。
class WelcomePage extends StatefulWidget {
  const WelcomePage({
    super.key,
    required this.auth,
    this.logins = LoginProviders.fallback,
  });

  final AuthRepository auth;

  /// 按机型挑出来的两个第三方登录入口；默认给通用兜底，测试可直接传入。
  final List<LoginProvider> logins;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

const int _stateCount = 5;

class _WelcomePageState extends State<WelcomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    final Animation<double> curve = CurvedAnimation(
      parent: _intro,
      curve: Curves.easeOutCubic,
    );
    _fade = curve;
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(curve);
    _schedule();
  }

  /// 每次状态变化后重新计时 5 秒：自动轮播与手动滑动共用同一节奏。
  void _schedule() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 5), () => _go(1));
  }

  /// 推进 step 个状态（+1 上滑 / -1 下滑），每次只滚动一格。
  void _go(int step) {
    if (!mounted) return;
    setState(() => _index = (_index + step + _stateCount) % _stateCount);
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _intro.dispose();
    super.dispose();
  }

  /// 第三方登录：没有真实 SDK，统一写入模拟 token 后直接进主页面。
  Future<void> _login() async {
    await widget.auth.signIn();
    if (!mounted) return;
    await Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(builder: (_) => const HomePage()),
    );
  }

  /// 邮箱登录：进入 A05/A07 邮箱认证页 → A08–A11 引导 → 主页面。
  Future<void> _continueWithEmail() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EmailAuthPage(auth: widget.auth),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        body: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double w = constraints.maxWidth;
            double x(double v) => v / AppSplashMetrics.designWidth * w;
            double y(double v) =>
                v / AppSplashMetrics.designHeight * constraints.maxHeight;

            return Stack(
              children: <Widget>[
                const Positioned.fill(child: WelcomeBackground()),

                // 上半部分：每 5 秒滚动一格，也支持手动上下滑动（每次一格）。
                Positioned(
                  left: 0,
                  top: 0,
                  width: w,
                  height: y(420),
                  child: GestureDetector(
                    key: const Key('welcome_swipe_area'),
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragEnd: (DragEndDetails d) {
                      final double dy = d.velocity.pixelsPerSecond.dy;
                      if (dy != 0) _go(dy < 0 ? 1 : -1);
                    },
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 450),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (Widget child, Animation<double> a) {
                        final bool entering = child.key == ValueKey<int>(_index);
                        return FadeTransition(
                          opacity: a,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: Offset(0, entering ? 0.3 : -0.3),
                              end: Offset.zero,
                            ).animate(a),
                            child: child,
                          ),
                        );
                      },
                      child: WordStack(
                        key: ValueKey<int>(_index),
                        index: _index,
                        strings: s,
                        x: x,
                        y: y,
                      ),
                    ),
                  ),
                ),

                // 下半部分：整组仅首次入场；文案随状态切换。
                Positioned.fill(
                  child: WelcomeContent(
                    index: _index,
                    strings: s,
                    logins: widget.logins,
                    fade: _fade,
                    slide: _slide,
                    onLogin: _login,
                    onEmail: _continueWithEmail,
                    x: x,
                    y: y,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
