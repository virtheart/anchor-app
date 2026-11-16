import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/features/auth/password_reset_ticket.dart';
import 'package:anchor_app/features/auth/widgets/auth_close_button.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/flow_top_bar.dart';
import 'package:anchor_app/widgets/step_header.dart';

/// 重置密码的第二步：验证码 + 新密码。
class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({
    super.key,
    required this.auth,
    required this.ticket,
  });

  static const Key codeInputKey = Key('reset_code_input');
  static const Key passwordInputKey = Key('reset_password_input');
  static const Key confirmInputKey = Key('reset_confirm_input');
  static const Key submitKey = Key('reset_submit');
  static const Key errorKey = Key('reset_error');

  final AuthRepository auth;
  final PasswordResetTicket ticket;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final TextEditingController _code = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final AppStrings s = AppStrings.of(context);
    final String code = _code.text.trim();
    final String password = _password.text;
    final String? localError = code.length != 6
        ? s.codeTooShort
        : (password.isEmpty
              ? s.passwordRequired
              : (password != _confirm.text ? s.passwordsDoNotMatch : null));
    if (localError != null) {
      setState(() => _error = localError);
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.auth.resetPassword(
        identifier: widget.ticket.identifier,
        channel: widget.ticket.channel,
        code: code,
        newPassword: password,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.resetPasswordDone),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop();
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

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: <Widget>[
            FlowTopBar(
              label: s.resetPasswordTitle,
              trailing: AuthCloseButton(label: s.closeLabel),
            ),
            const SizedBox(height: 28),
            StepHeader(
              icon: Icons.password,
              title: s.resetPasswordTitle,
              description: s.verifySentTo(widget.ticket.target),
            ),
            const SizedBox(height: 24),
            _field(
              fieldKey: ResetPasswordPage.codeInputKey,
              child: TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                style: AppTextStyles.bodyLargeRegular.copyWith(
                  color: c.textPrimary,
                ),
                decoration: _decoration(s.resetCodeLabel, c),
              ),
            ),
            const SizedBox(height: 14),
            _field(
              fieldKey: ResetPasswordPage.passwordInputKey,
              child: TextField(
                controller: _password,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                style: AppTextStyles.bodyLargeRegular.copyWith(
                  color: c.textPrimary,
                ),
                decoration: _decoration(s.newPassword, c),
              ),
            ),
            const SizedBox(height: 14),
            _field(
              fieldKey: ResetPasswordPage.confirmInputKey,
              child: TextField(
                controller: _confirm,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                style: AppTextStyles.bodyLargeRegular.copyWith(
                  color: c.textPrimary,
                ),
                decoration: _decoration(s.confirmPassword, c),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              s.passwordPolicyHint,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: c.textTertiary,
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _error!,
                  key: ResetPasswordPage.errorKey,
                  style: AppTextStyles.bodySmallRegular.copyWith(
                    color: c.textDanger,
                  ),
                ),
              ),
            const SizedBox(height: 24),
            AnchorActionButton(
              key: ResetPasswordPage.submitKey,
              label: s.resetPasswordSubmit,
              onTap: _busy ? () {} : _submit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({required Key fieldKey, required Widget child}) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return SizedBox(
      key: fieldKey,
      height: AppOnboardingMetrics.inputHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(AppOnboardingMetrics.inputRadius),
          border: Border.all(color: c.borderStrong, width: 1.5),
        ),
        // 同登录页：Row 让 TextField 按内容高度垂直居中。
        child: Row(
          children: <Widget>[
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _decoration(String hint, AppSemanticColors c) =>
      InputDecoration(
        hintText: hint,
        hintStyle: AppTextStyles.bodyLargeRegular.copyWith(
          color: c.textDisabled,
        ),
        border: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
      );
}
