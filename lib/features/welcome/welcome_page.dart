import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/alipay_auth.dart';
import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/desktop_layout.dart';
import 'package:anchor_app/core/douyin_auth.dart';
import 'package:anchor_app/core/login_provider.dart';
import 'package:anchor_app/core/wechat_auth.dart';
import 'package:anchor_app/core/xiaomi_auth.dart';
import 'package:anchor_app/features/auth/auth_flow.dart';
import 'package:anchor_app/features/auth/bind_account_page.dart';
import 'package:anchor_app/features/auth/email_auth_page.dart';
import 'package:anchor_app/features/welcome/privacy_consent_sheet.dart';
import 'package:anchor_app/features/welcome/widgets/oauth_account_sheet.dart';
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
    this.alipay,
    this.douyin,
    this.wechat,
    this.xiaomi,
  });

  final AuthRepository auth;

  /// 按机型挑出来的第三方登录入口；默认给通用兜底，测试可直接传入。
  final List<LoginProvider> logins;

  /// 支付宝 SDK 包装；默认用 Tobias，测试可注入假实现。
  final AlipayAuthorizer? alipay;

  /// 抖音 SDK 包装；默认走官方插件，测试可注入假实现。
  final DouyinAuthorizer? douyin;

  /// 微信 SDK 包装；默认走 fluwx，测试可注入假实现。
  final WechatAuthorizer? wechat;

  /// 小米账号 SDK 包装；默认走 Android MethodChannel，测试可注入假实现。
  final XiaomiAuthorizer? xiaomi;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

const int _stateCount = 5;

class _WelcomePageState extends State<WelcomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  late final AlipayAuthorizer _alipay;
  late final DouyinAuthorizer _douyin;
  late final XiaomiAuthorizer _xiaomi;
  // 微信插件在构造时就订阅原生回调流，测试里没有原生实现会抛错，
  // 所以延后到真正点「微信登录」时才创建。
  WechatAuthorizer? _wechatAuthorizer;
  WechatAuthorizer get _wechat =>
      _wechatAuthorizer ??= widget.wechat ?? FluwxWechatAuthorizer();
  Timer? _timer;
  int _index = 0;
  bool _oauthBusy = false;

  @override
  void initState() {
    super.initState();
    _alipay = widget.alipay ?? TobiasAlipayAuthorizer();
    _douyin = widget.douyin ?? DouyinSdkAuthorizer();
    _xiaomi = widget.xiaomi ?? XiaomiSdkAuthorizer();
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

  /// 隐私同意是唯一门禁：未同意时弹出不可关闭的说明 sheet，
  /// 同意后写入 AppSettings，之后进入登录页不再重复弹出。
  bool _consentChecked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_consentChecked) return;
    _consentChecked = true;
    final AppSettings? settings = AppSettingsScope.maybeOf(context);
    if (settings != null && !settings.legalConsentAccepted) {
      // 进入登录页之后再升隐私弹窗，而不是在启动画面上直接盖一层。
      WidgetsBinding.instance.addPostFrameCallback((_) => _promptConsent());
    }
  }

  bool _consentPrompted = false;

  /// 首次进入登录页弹出隐私说明：同意后才允许登录，不同意直接退出应用。
  Future<bool> _promptConsent() async {
    if (!mounted) return false;
    final AppSettings? settings = AppSettingsScope.maybeOf(context);
    if (settings == null) return false;
    if (settings.legalConsentAccepted) return true;
    if (_consentPrompted) return false;
    _consentPrompted = true;
    await Future<void>.delayed(const Duration(milliseconds: 320));
    if (!mounted) return false;
    final bool? agreed = await showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const PrivacyConsentSheet(),
    );
    if (!mounted || agreed != true) return false;
    settings.setLegalConsent(true);
    return true;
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

  /// 第三方登录：支付宝走 Tobias、抖音走官方 SDK、微信走 fluwx、小米走账号 SDK。
  Future<void> _login(LoginProvider provider) async {
    switch (provider) {
      case LoginProvider.alipay:
        await _loginAlipay();
      case LoginProvider.douyin:
        await _loginDouyin();
      case LoginProvider.wechat:
        await _loginWechat();
      case LoginProvider.xiaomi:
        await _loginXiaomi();
      default:
        _toast(AppStrings.of(context).loginComingSoon);
    }
  }

  Future<void> _loginAlipay() async {
    final AppStrings s = AppStrings.of(context);
    if (_oauthBusy) return;
    setState(() => _oauthBusy = true);
    try {
      final String authInfo = await widget.auth.alipayAuthInfo();
      final String authCode = await _alipay.authorize(authInfo);
      final OAuthLoginResult result = await widget.auth.loginWithAlipay(
        authCode: authCode,
      );
      if (!mounted) return;
      if (result.ticket != null) {
        await _chooseOAuthAccount(LoginProvider.alipay, result.ticket!);
        return;
      }
      await AuthFlow.openAfterAuth(context, widget.auth);
    } on AlipayAuthException catch (error) {
      if (!mounted) return;
      _toast(switch (error.failure) {
        AlipayAuthFailure.notInstalled => s.oauthNotInstalled(
          LoginProvider.alipay,
        ),
        AlipayAuthFailure.cancelled => s.oauthCancelled(LoginProvider.alipay),
        AlipayAuthFailure.failed => s.oauthFailed(LoginProvider.alipay),
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      _toast(error.detail ?? s.oauthFailed(LoginProvider.alipay));
    } on Exception {
      if (!mounted) return;
      _toast(s.oauthFailed(LoginProvider.alipay));
    } finally {
      if (mounted) setState(() => _oauthBusy = false);
    }
  }

  Future<void> _loginDouyin() async {
    final AppStrings s = AppStrings.of(context);
    if (_oauthBusy) return;
    setState(() => _oauthBusy = true);
    try {
      final String clientKey = await widget.auth.douyinClientKey();
      final String authCode = await _douyin.authorize(clientKey);
      final OAuthLoginResult result = await widget.auth.loginWithDouyin(
        authCode: authCode,
      );
      if (!mounted) return;
      if (result.ticket != null) {
        await _chooseOAuthAccount(LoginProvider.douyin, result.ticket!);
        return;
      }
      await AuthFlow.openAfterAuth(context, widget.auth);
    } on DouyinAuthException catch (error) {
      if (!mounted) return;
      _toast(switch (error.failure) {
        DouyinAuthFailure.notInstalled => s.oauthNotInstalled(
          LoginProvider.douyin,
        ),
        DouyinAuthFailure.cancelled => s.oauthCancelled(LoginProvider.douyin),
        DouyinAuthFailure.failed => s.oauthFailed(LoginProvider.douyin),
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      _toast(error.detail ?? s.oauthFailed(LoginProvider.douyin));
    } on Exception {
      if (!mounted) return;
      _toast(s.oauthFailed(LoginProvider.douyin));
    } finally {
      if (mounted) setState(() => _oauthBusy = false);
    }
  }

  Future<void> _loginWechat() async {
    final AppStrings s = AppStrings.of(context);
    if (_oauthBusy) return;
    setState(() => _oauthBusy = true);
    try {
      final WechatClientConfig config = await widget.auth.wechatClientConfig();
      final String authCode = await _wechat.authorize(
        appId: config.appId,
        universalLink: config.universalLink,
      );
      final OAuthLoginResult result = await widget.auth.loginWithWechat(
        authCode: authCode,
      );
      if (!mounted) return;
      if (result.ticket != null) {
        await _chooseOAuthAccount(LoginProvider.wechat, result.ticket!);
        return;
      }
      await AuthFlow.openAfterAuth(context, widget.auth);
    } on WechatAuthException catch (error) {
      if (!mounted) return;
      _toast(switch (error.failure) {
        WechatAuthFailure.notInstalled => s.oauthNotInstalled(
          LoginProvider.wechat,
        ),
        WechatAuthFailure.cancelled => s.oauthCancelled(LoginProvider.wechat),
        // 微信 SDK 的失败原因（errCode / 注册失败 / 无法唤起）只有 detail 里有，
        // 线上排查全靠它，不要吞掉。
        WechatAuthFailure.failed =>
          error.detail == null
              ? s.oauthFailed(LoginProvider.wechat)
              : '${s.oauthFailed(LoginProvider.wechat)}（${error.detail}）',
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      _toast(error.detail ?? s.oauthFailed(LoginProvider.wechat));
    } on Exception {
      if (!mounted) return;
      _toast(s.oauthFailed(LoginProvider.wechat));
    } finally {
      if (mounted) setState(() => _oauthBusy = false);
    }
  }

  Future<void> _loginXiaomi() async {
    final AppStrings s = AppStrings.of(context);
    if (_oauthBusy) return;
    final AppSettings? settings = AppSettingsScope.maybeOf(context);
    if (settings == null || !settings.legalConsentAccepted) {
      final bool agreed = await _promptConsent();
      if (!mounted || !agreed) return;
    }

    setState(() => _oauthBusy = true);
    try {
      final String authCode = await _xiaomi.authorize();
      await widget.auth.loginWithXiaomi(authCode: authCode);
      if (!mounted) return;
      await AuthFlow.openAfterAuth(context, widget.auth);
    } on XiaomiAuthException catch (error) {
      if (!mounted) return;
      _toast(switch (error.failure) {
        XiaomiAuthFailure.unsupported => s.oauthUnsupported(
          LoginProvider.xiaomi,
        ),
        XiaomiAuthFailure.cancelled => s.oauthCancelled(LoginProvider.xiaomi),
        XiaomiAuthFailure.failed =>
          error.detail == null
              ? s.oauthFailed(LoginProvider.xiaomi)
              : '${s.oauthFailed(LoginProvider.xiaomi)}（${error.detail}）',
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      _toast(error.detail ?? s.oauthFailed(LoginProvider.xiaomi));
    } on Exception {
      if (!mounted) return;
      _toast(s.oauthFailed(LoginProvider.xiaomi));
    } finally {
      if (mounted) setState(() => _oauthBusy = false);
    }
  }

  /// 第三方授权成功但系统里没有该身份：绑定已有账号或注册新账号。
  Future<void> _chooseOAuthAccount(
    LoginProvider provider,
    String ticket,
  ) async {
    final OAuthAccountChoice? choice = await showOAuthAccountSheet(
      context,
      provider: provider,
    );
    if (!mounted || choice == null) return;

    if (choice == OAuthAccountChoice.bind) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => BindAccountPage(
            auth: widget.auth,
            ticket: ticket,
            provider: provider,
          ),
        ),
      );
      return;
    }

    final AppStrings s = AppStrings.of(context);
    try {
      switch (provider) {
        case LoginProvider.douyin:
          await widget.auth.registerWithDouyin(ticket: ticket);
        case LoginProvider.wechat:
          await widget.auth.registerWithWechat(ticket: ticket);
        default:
          await widget.auth.registerWithAlipay(ticket: ticket);
      }
      if (!mounted) return;
      await AuthFlow.openAfterAuth(context, widget.auth);
    } on ApiException catch (error) {
      if (!mounted) return;
      _toast(error.detail ?? s.oauthFailed(provider));
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// 邮箱登录：进入 A05/A07 邮箱认证页 → A08–A11 引导 → 主页面。
  Future<void> _continueWithEmail() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => EmailAuthPage(auth: widget.auth)),
    );
  }

  /// 桌面横屏：左半是品牌词轮播，右半是登录内容（设计稿下半部分截出来），
  /// 两侧各自等比放大到窗口可容纳的大小并垂直居中。
  Widget _desktop(
    BuildContext context,
    AppStrings s,
    BoxConstraints constraints,
  ) {
    const double contentTop = 470;
    const double contentBottom = 874;
    final double half = constraints.maxWidth / 2;
    final double scale = <double>[
      1.2,
      (half - 64) / AppSplashMetrics.designWidth,
      (constraints.maxHeight - 80) / 420,
    ].reduce((double a, double b) => a < b ? a : b);
    double x(double v) => v * scale;
    double y(double v) => v * scale;
    final double w = x(AppSplashMetrics.designWidth);

    return Stack(
      children: <Widget>[
        const Positioned.fill(child: WelcomeBackground()),
        Row(
          children: <Widget>[
            Expanded(
              child: Center(
                child: SizedBox(
                  width: w,
                  height: y(420),
                  child: _wordArea(s, x, y),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: SizedBox(
                  width: w,
                  height: y(contentBottom - contentTop),
                  child: ClipRect(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        Positioned(
                          left: 0,
                          top: -y(contentTop),
                          width: w,
                          height: y(AppSplashMetrics.designHeight),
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
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _wordArea(
    AppStrings s,
    double Function(double) x,
    double Function(double) y,
  ) {
    return GestureDetector(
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(context),
      child: Scaffold(
        body: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            // 桌面横屏：按短边等比缩放后居中，避免 x / y 各自按宽高拉伸导致画面变形。
            final double sx =
                constraints.maxWidth / AppSplashMetrics.designWidth;
            final double sy =
                constraints.maxHeight / AppSplashMetrics.designHeight;
            final double scale = sx < sy ? sx : sy;
            final double w = AppSplashMetrics.designWidth * scale;
            final double h = AppSplashMetrics.designHeight * scale;
            double x(double v) => v * scale;
            double y(double v) => v * scale;

            if (useDesktopLayout(context)) {
              return _desktop(context, s, constraints);
            }

            return Stack(
              children: <Widget>[
                // 背景铺满整个窗口：横屏下不至于只盖住中间一条。
                const Positioned.fill(child: WelcomeBackground()),
                Center(
                  child: SizedBox(
                    width: w,
                    height: h,
                    child: Stack(
                      children: <Widget>[
                        // 上半部分：每 5 秒滚动一格，也支持手动上下滑动（每次一格）。
                        Positioned(
                          left: 0,
                          top: 0,
                          width: w,
                          height: y(420),
                          child: _wordArea(s, x, y),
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
                    ),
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
