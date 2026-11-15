import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/auth/widgets/verify_step.dart';
import 'package:anchor_app/features/setup/setup_page.dart';
import 'package:anchor_app/widgets/flow_top_bar.dart';
import 'package:anchor_app/widgets/home_indicator.dart';
import 'package:anchor_app/widgets/setup_ribbon.dart';
import 'package:anchor_app/widgets/step_header.dart';

/// A05 Sign up / A07 Verify code —— 设计稿是两张图，产品上是**同一个页面**。
///
/// 邮箱不存在会自动注册，所以 A05 同时承担登录，不做 A06 的密码流程。
/// Email → Verify 用 setState 事件切换（不跳新路由），ribbon 上也能回退；
/// Verify 通过后进入 SetupPage（A08–A11）。
///
/// 页面只负责状态、事件与整体编排；输入框 / 验证码格子在 widgets/ 下。
class EmailAuthPage extends StatefulWidget {
  const EmailAuthPage({super.key, required this.auth});

  final AuthRepository auth;

  @override
  State<EmailAuthPage> createState() => _EmailAuthPageState();
}

enum _AuthStep { email, verify }

class _EmailAuthPageState extends State<EmailAuthPage> {
  _AuthStep _step = _AuthStep.email;
  String? _email;

  void _show(_AuthStep step) {
    if (!mounted || _step == step) return;
    setState(() => _step = step);
  }

  void _onEmailSubmitted(String email) {
    _email = email;
    // 先收掉邮箱输入框的输入连接，否则切到验证码后 IME 会沿用文本键盘，
    // keyboardType: number 不生效。
    FocusManager.instance.primaryFocus?.unfocus();
    _show(_AuthStep.verify);
  }

  Future<void> _onVerified() async {
    if (!mounted) return;
    await Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (_) => SetupPage(auth: widget.auth),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    const AppSemanticColors c = AppSemanticColors.light;
    final bool emailStep = _step == _AuthStep.email;
    final int index = emailStep ? 0 : 1;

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
        backgroundColor: c.bgCanvas,
        // 输入框聚焦时保持设计稿的完整高度比例，键盘覆盖而不压缩布局。
        resizeToAvoidBottomInset: false,
        body: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            double x(double v) =>
                v / AppOnboardingMetrics.designWidth * constraints.maxWidth;
            double y(double v) =>
                v / AppOnboardingMetrics.designHeight * constraints.maxHeight;

            return Stack(
              children: <Widget>[
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.topBarTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  height: y(AppOnboardingMetrics.topBarHeight),
                  child: FlowTopBar(
                    label: s.flowCreateAccount,
                    trailing: _CloseButton(label: s.closeLabel),
                  ),
                ),
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.ribbonTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  height: y(AppOnboardingMetrics.ribbonHeight),
                  child: SetupRibbon(
                    labels: s.authTabs,
                    activeIndex: index,
                    onTap: (int i) {
                      if (i == 0) _show(_AuthStep.email);
                      // 没提交过邮箱就不允许直接跳到 Verify。
                      if (i == 1 && _email != null) _show(_AuthStep.verify);
                    },
                  ),
                ),
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.progressTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  child: Text(
                    s.step(index + 1, s.authTabs.length),
                    style: AppTextStyles.labelSmall
                        .copyWith(color: c.textTertiary),
                  ),
                ),
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.stepIconTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  child: StepHeader(
                    icon:
                        emailStep ? Icons.mail_outline : Icons.shield_outlined,
                    title: emailStep ? s.emailTitle : s.verifyTitle,
                    description:
                        emailStep ? s.emailDescription : s.verifyDescription,
                  ),
                ),
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.contentTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  // 和 A08–A11 用同一套算法，内容区一直延伸到按钮上方。
                  height: y(
                    AppOnboardingMetrics.contentHeightFor(
                      AppOnboardingMetrics.buttonTop,
                    ),
                  ),
                  child: emailStep
                      ? EmailStep(strings: s, onSubmit: _onEmailSubmitted)
                      : VerifyStep(strings: s, onVerified: _onVerified),
                ),
                const HomeIndicator(color: AppWelcomeColors.homeIndicator),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    const AppSemanticColors c = AppSemanticColors.light;

    return Semantics(
      button: true,
      label: label,
      child: Material(
        key: const Key('auth_close'),
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppOnboardingMetrics.closeRadius),
        child: InkWell(
          borderRadius:
              BorderRadius.circular(AppOnboardingMetrics.closeRadius),
          onTap: () => Navigator.of(context).maybePop(),
          child: SizedBox(
            width: AppOnboardingMetrics.closeSize,
            height: AppOnboardingMetrics.closeSize,
            child: Icon(Icons.close, size: 18, color: c.textSecondary),
          ),
        ),
      ),
    );
  }
}
