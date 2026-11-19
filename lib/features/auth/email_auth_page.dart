import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/features/auth/auth_flow.dart';
import 'package:anchor_app/features/auth/password_login_page.dart';
import 'package:anchor_app/features/auth/password_reset_ticket.dart';
import 'package:anchor_app/features/auth/reset_password_page.dart';
import 'package:anchor_app/features/auth/widgets/auth_close_button.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/auth/widgets/forgot_password_sheet.dart';
import 'package:anchor_app/features/auth/widgets/verify_step.dart';
import 'package:anchor_app/widgets/flow_top_bar.dart';
import 'package:anchor_app/widgets/home_indicator.dart';
import 'package:anchor_app/widgets/setup_ribbon.dart';
import 'package:anchor_app/widgets/step_header.dart';

/// A05 Sign up / A07 Verify code —— 邮箱或手机号 + 验证码。
///
/// 账号不存在会自动注册；老用户从输入框下方进密码登录。
/// 验证码通过后按 `onboarding_completed` 分流：未完成进引导，已完成进主页面。
class EmailAuthPage extends StatefulWidget {
  const EmailAuthPage({super.key, required this.auth});

  final AuthRepository auth;

  @override
  State<EmailAuthPage> createState() => _EmailAuthPageState();
}

enum _AuthStep { account, verify }

class _EmailAuthPageState extends State<EmailAuthPage> {
  _AuthStep _step = _AuthStep.account;
  String? _identifier;
  String? _deliveredTo;
  int _retryAfter = 60;

  void _show(_AuthStep step) {
    if (!mounted || _step == step) return;
    setState(() => _step = step);
  }

  void _onAccountSubmitted(String identifier) {
    _identifier = identifier;
    FocusManager.instance.primaryFocus?.unfocus();
    _show(_AuthStep.verify);
  }

  Future<String?> _sendCode(String identifier) async {
    final AppStrings s = AppStrings.of(context);
    try {
      final CodeDelivery delivery = await widget.auth.sendLoginCode(identifier);
      if (!mounted) return null;
      _deliveredTo = delivery.target;
      _retryAfter = delivery.retryAfter;
      _onAccountSubmitted(identifier);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.verifySentTo(delivery.target)),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return null;
    } on ApiException catch (error) {
      return error.detail ?? s.requestFailed;
    }
  }

  Future<String?> _verify(String code) async {
    final AppStrings s = AppStrings.of(context);
    final String? identifier = _identifier;
    if (identifier == null) return s.requestFailed;
    try {
      await widget.auth.loginWithCode(identifier: identifier, code: code);
      if (!mounted) return null;
      await AuthFlow.openAfterAuth(context, widget.auth);
      return null;
    } on ApiException catch (error) {
      return error.detail ?? s.requestFailed;
    }
  }

  Future<String?> _resend() async {
    final AppStrings s = AppStrings.of(context);
    final String? identifier = _identifier;
    if (identifier == null) return s.requestFailed;
    try {
      final CodeDelivery delivery = await widget.auth.sendLoginCode(identifier);
      if (!mounted) return null;
      setState(() {
        _deliveredTo = delivery.target;
        _retryAfter = delivery.retryAfter;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.codeResent),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return null;
    } on ApiException catch (error) {
      return error.detail ?? s.requestFailed;
    }
  }

  Future<void> _openPasswordLogin(String identifier) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PasswordLoginPage(
          auth: widget.auth,
          initialIdentifier: identifier.isEmpty ? null : identifier,
        ),
      ),
    );
  }

  /// 忘记密码：不需要先登录。用当前输入的账号走一次重置验证码，
  /// 未绑定手机 / 邮箱的提示由服务端给出（第三方登录注册的账号也会提示）。
  Future<void> _openForgotPassword(String identifier) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final PasswordResetTicket? ticket = await ForgotPasswordSheet.show(
      context,
      auth: widget.auth,
      initialIdentifier: identifier.isEmpty ? null : identifier,
    );
    if (!mounted || ticket == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ResetPasswordPage(auth: widget.auth, ticket: ticket),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool accountStep = _step == _AuthStep.account;
    final int index = accountStep ? 0 : 1;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(context),
      child: Scaffold(
        backgroundColor: c.bgCanvas,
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
                    trailing: AuthCloseButton(label: s.closeLabel),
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
                      if (i == 0) _show(_AuthStep.account);
                      if (i == 1 && _identifier != null) {
                        _show(_AuthStep.verify);
                      }
                    },
                  ),
                ),
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.progressTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  child: Text(
                    s.step(index + 1, s.authTabs.length),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: c.textTertiary,
                    ),
                  ),
                ),
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.stepIconTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  child: StepHeader(
                    icon: accountStep
                        ? Icons.alternate_email
                        : Icons.shield_outlined,
                    title: accountStep ? s.accountTitle : s.verifyTitle,
                    description: accountStep
                        ? s.accountDescription
                        : (_deliveredTo == null
                              ? s.verifyDescription
                              : s.verifySentTo(_deliveredTo!)),
                  ),
                ),
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.contentTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  height: y(
                    AppOnboardingMetrics.contentHeightFor(
                      AppOnboardingMetrics.buttonTop,
                    ),
                  ),
                  child: accountStep
                      ? EmailStep(
                          strings: s,
                          onSubmit: _sendCode,
                          onUsePassword: _openPasswordLogin,
                          onForgotPassword: _openForgotPassword,
                        )
                      : VerifyStep(
                          strings: s,
                          retryAfter: _retryAfter,
                          onVerify: _verify,
                          onResend: _resend,
                        ),
                ),
                HomeIndicator(color: AppWelcomeColors.homeIndicatorOf(context)),
              ],
            );
          },
        ),
      ),
    );
  }
}
