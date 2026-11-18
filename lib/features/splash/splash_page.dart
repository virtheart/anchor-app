import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/login_provider.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/setup/setup_page.dart';
import 'package:anchor_app/features/splash/widgets/splash_logo.dart';
import 'package:anchor_app/features/welcome/welcome_page.dart';
import 'package:anchor_app/widgets/home_indicator.dart';

/// A01 Splash —— 按 Figma node 2054:9533 还原。
///
/// 设计稿：402 × 874 画布，背景 Dark/bg/canvas `#15161B`；
/// 居中的 Symbol（node 2128:7358）104 × 59，白色；
/// 顶部 Status Bar 高 62、底部 Home Indicator 高 34（144 × 5 白色圆角条，距底 8）。
/// 设计稿中的状态栏是 mockup 矢量（时间/信号/电量），真实设备上由系统绘制，
/// 因此这里改为把系统状态栏图标设为白色，不画假的图标。
///
/// 页面只负责「停留 1500ms → 检查登录态 → 分流」；Symbol 的入场动画独立放在
/// features/splash/widgets/splash_logo.dart，动画结束后画面回到设计稿静止态。
class SplashPage extends StatefulWidget {
  const SplashPage({super.key, required this.auth});

  final AuthRepository auth;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  // Logo 入场 900ms + 静止停留 600ms，确保动画完整播放后才分流。
  static const Duration _minSplash = Duration(milliseconds: 1500);

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    // 会话恢复、机型判断与后台渠道开关并行跑，但至少完整展示 1500ms 的入场动画。
    final Future<AuthSessionState> session = widget.auth.restoreSession();
    final Future<List<LoginProvider>> logins = LoginProviders.resolve();
    final Future<OAuthProviderAvailability?> availability =
        _providerAvailability();
    await Future<void>.delayed(_minSplash);
    final List<LoginProvider> deviceLogins = await logins;
    final OAuthProviderAvailability? enabled = await availability;

    AuthSessionState state;
    try {
      state = await session;
    } on Exception {
      state = AuthSessionState.signedOut;
    }
    if (!mounted) return;

    // 拿不到后台开关时退回按机型的完整列表，避免网络波动把入口全部藏掉。
    final List<LoginProvider> resolved = enabled == null
        ? deviceLogins
        : LoginProviders.enabled(deviceLogins, enabled);

    final Widget target = switch (state) {
      AuthSessionState.signedOut => WelcomePage(
        auth: widget.auth,
        logins: resolved,
      ),
      AuthSessionState.needsOnboarding => SetupPage(auth: widget.auth),
      AuthSessionState.ready => const HomePage(),
    };
    await Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(builder: (_) => target),
    );
  }

  /// 渠道开关失败或超时都不阻断启动，由调用方回退到按机型的列表。
  Future<OAuthProviderAvailability?> _providerAvailability() async {
    try {
      return await widget.auth
          .oauthProviders()
          .timeout(const Duration(seconds: 3));
    } on Exception {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    // 启动页固定使用设计稿的 Dark 配色，不随系统深浅色切换。
    const AppSemanticColors colors = AppSemanticColors.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: colors.bgCanvas,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: colors.bgCanvas,
        body: Stack(
          children: <Widget>[
            // Symbol：入场动画结束后停在居中 104 × 59 白色图形（设计稿静止态）。
            const Center(child: SplashLogo()),
            HomeIndicator(color: colors.textPrimary),
          ],
        ),
      ),
    );
  }
}
