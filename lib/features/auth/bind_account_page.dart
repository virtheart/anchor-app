import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/login_provider.dart';
import 'package:anchor_app/features/auth/auth_flow.dart';
import 'package:anchor_app/features/auth/widgets/auth_close_button.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/auth/widgets/verify_step.dart';
import 'package:anchor_app/widgets/flow_top_bar.dart';
import 'package:anchor_app/widgets/home_indicator.dart';
import 'package:anchor_app/widgets/step_header.dart';

/// 第三方身份未关联时，把它绑定到已有的 Anchor 账号。
///
/// 用账号的邮箱 / 手机号发验证码证明归属，验证通过后由服务端写入
/// `(provider, provider_user_id)` 并直接建立会话。
class BindAccountPage extends StatefulWidget {
  const BindAccountPage({
    super.key,
    required this.auth,
    required this.ticket,
    this.provider = LoginProvider.alipay,
  });

  final AuthRepository auth;
  final String ticket;
  final LoginProvider provider;

  @override
  State<BindAccountPage> createState() => _BindAccountPageState();
}

enum _BindStep { account, verify }

class _BindAccountPageState extends State<BindAccountPage> {
  _BindStep _step = _BindStep.account;
  String? _identifier;
  String? _deliveredTo;
  int _retryAfter = 60;

  void _show(_BindStep step) {
    if (!mounted || _step == step) return;
    setState(() => _step = step);
  }

  Future<String?> _sendCode(String identifier) async {
    final AppStrings s = AppStrings.of(context);
    try {
      final CodeDelivery delivery = await widget.auth.sendLoginCode(identifier);
      if (!mounted) return null;
      _identifier = identifier;
      _deliveredTo = delivery.target;
      _retryAfter = delivery.retryAfter;
      FocusManager.instance.primaryFocus?.unfocus();
      _show(_BindStep.verify);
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
      final LoginChannel channel = LoginChannel.fromIdentifier(identifier);
      switch (widget.provider) {
        case LoginProvider.douyin:
          await widget.auth.bindDouyin(
            ticket: widget.ticket,
            channel: channel,
            target: identifier,
            code: code,
          );
        case LoginProvider.wechat:
          await widget.auth.bindWithWechat(
            ticket: widget.ticket,
            channel: channel,
            target: identifier,
            code: code,
          );
        default:
          await widget.auth.bindAlipay(
            ticket: widget.ticket,
            channel: channel,
            target: identifier,
            code: code,
          );
      }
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
      return null;
    } on ApiException catch (error) {
      return error.detail ?? s.requestFailed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool accountStep = _step == _BindStep.account;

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
                    label: s.oauthBindExisting,
                    trailing: AuthCloseButton(label: s.closeLabel),
                  ),
                ),
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.stepIconTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  child: StepHeader(
                    icon: accountStep
                        ? Icons.link
                        : Icons.shield_outlined,
                    title: accountStep ? s.oauthBindTitle : s.verifyTitle,
                    description: accountStep
                        ? s.oauthBindDescription(widget.provider)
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
                      ? EmailStep(strings: s, onSubmit: _sendCode)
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
