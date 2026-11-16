import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/login_identifier.dart';
import 'package:anchor_app/features/auth/password_reset_ticket.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// A06 的 Forgot password：发重置验证码。
///
/// 默认邮箱验证码，可切到短信；成功后把目标与渠道交给验证码 / 新密码页面。
class ForgotPasswordSheet extends StatefulWidget {
  const ForgotPasswordSheet({
    super.key,
    required this.auth,
    this.initialIdentifier,
  });

  static const Key boxKey = Key('forgot_password_box');
  static const Key inputKey = Key('forgot_password_input');
  static const Key errorKey = Key('forgot_password_error');
  static const Key sendKey = Key('forgot_password_send');
  static const Key emailChannelKey = Key('forgot_password_channel_email');
  static const Key smsChannelKey = Key('forgot_password_channel_sms');

  final AuthRepository auth;
  final String? initialIdentifier;

  static Future<PasswordResetTicket?> show(
    BuildContext context, {
    required AuthRepository auth,
    String? initialIdentifier,
  }) => AnchorSheet.show<PasswordResetTicket>(
    context,
    height: 470,
    child: ForgotPasswordSheet(
      auth: auth,
      initialIdentifier: initialIdentifier,
    ),
  );

  @override
  State<ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends State<ForgotPasswordSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialIdentifier,
  );
  ResetChannel _channel = ResetChannel.email;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    final AppStrings s = AppStrings.of(context);
    final String identifier = _controller.text.trim();
    final IdentifierProblem problem = LoginIdentifier.check(identifier);
    if (problem != IdentifierProblem.none) {
      setState(() {
        _error = problem == IdentifierProblem.empty
            ? s.accountRequired
            : s.accountInvalid;
      });
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final CodeDelivery delivery = await widget.auth.sendResetCode(
        identifier: identifier,
        channel: _channel,
      );
      if (!mounted) return;
      Navigator.of(context).pop(
        PasswordResetTicket(
          identifier: identifier,
          channel: _channel,
          target: delivery.target,
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.detail ?? s.requestFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: <Widget>[
        Text(
          s.resetPasswordTitle,
          style: AppTextStyles.headingH1.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          s.resetPasswordDescription,
          style: AppTextStyles.bodyLargeRegular.copyWith(color: c.textTertiary),
        ),
        const SizedBox(height: 20),
        SizedBox(
          key: ForgotPasswordSheet.boxKey,
          height: AppOnboardingMetrics.inputHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius: BorderRadius.circular(
                AppOnboardingMetrics.inputRadius,
              ),
              border: Border.all(
                color: _error == null ? c.borderStrong : c.borderDanger,
                width: 1.5,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                key: ForgotPasswordSheet.inputKey,
                controller: _controller,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _send(),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.deny(RegExp(r'\s')),
                  LengthLimitingTextInputFormatter(320),
                ],
                style: AppTextStyles.bodyLargeRegular.copyWith(
                  color: c.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: s.identifierHint,
                  hintStyle: AppTextStyles.bodyLargeRegular.copyWith(
                    color: c.textDisabled,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _error!,
              key: ForgotPasswordSheet.errorKey,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: c.textDanger,
              ),
            ),
          ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: _ChannelChoice(
                choiceKey: ForgotPasswordSheet.emailChannelKey,
                label: s.emailCodeChannel,
                selected: _channel == ResetChannel.email,
                onTap: () => setState(() => _channel = ResetChannel.email),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ChannelChoice(
                choiceKey: ForgotPasswordSheet.smsChannelKey,
                label: s.smsCodeChannel,
                selected: _channel == ResetChannel.sms,
                onTap: () => setState(() => _channel = ResetChannel.sms),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AnchorActionButton(
          key: ForgotPasswordSheet.sendKey,
          label: _busy ? s.sendingCode : s.resetPasswordSend,
          onTap: _busy ? () {} : _send,
        ),
      ],
    );
  }
}

class _ChannelChoice extends StatelessWidget {
  const _ChannelChoice({
    required this.choiceKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key choiceKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Material(
      color: selected ? c.bgPrimary : c.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: InkWell(
        key: choiceKey,
        borderRadius: BorderRadius.circular(AppRadius.full),
        onTap: onTap,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(color: selected ? c.bgPrimary : c.borderDefault),
          ),
          child: Text(
            label,
            style: AppTextStyles.labelSmallSemiBold.copyWith(
              color: selected ? c.textOnPrimary : c.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
