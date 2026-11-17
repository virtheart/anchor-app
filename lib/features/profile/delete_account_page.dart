import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/account_api.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/features/splash/splash_page.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';

/// 注销账号：有密码的账号输入密码确认，验证码注册的账号向绑定手机 /
/// 邮箱收一次验证码。成功后本机会话已清空，直接回到 Splash。
class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  static const Key passwordInputKey = Key('delete_account_password');
  static const Key codeInputKey = Key('delete_account_code');
  static const Key sendCodeKey = Key('delete_account_send_code');
  static const Key submitKey = Key('delete_account_submit');
  static const Key errorKey = Key('delete_account_error');

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final TextEditingController _password = TextEditingController();
  final TextEditingController _code = TextEditingController();

  Timer? _timer;
  int _secondsLeft = 0;
  bool _sending = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft -= 1);
      }
    });
  }

  Future<void> _sendCode(AuthRepository auth, String identifier) async {
    if (_sending || _secondsLeft > 0) return;
    final AppStrings s = AppStrings.of(context);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final CodeDelivery delivery = await auth.sendLoginCode(identifier);
      if (!mounted) return;
      setState(() {
        _sending = false;
        _secondsLeft = delivery.retryAfter;
      });
      _startCountdown();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.verifySentTo(delivery.target)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = error.detail ?? s.requestFailed;
      });
    }
  }

  Future<void> _submit(AuthRepository auth) async {
    if (_busy) return;
    final AppStrings s = AppStrings.of(context);
    final bool hasPassword = auth.hasPassword;
    final String? identifier = auth.phone ?? auth.email;
    final String? problem = hasPassword
        ? (_password.text.isEmpty ? s.passwordRequired : null)
        : (identifier == null
              ? s.accountNotBound
              : (_code.text.trim().length != 6 ? s.codeTooShort : null));
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    final bool confirmed = await AnchorDialog.show(
      context,
      title: s.deleteAccountConfirmTitle,
      description: s.deleteAccountConfirmDescription,
      primaryLabel: s.deleteAccountPrimary,
      secondaryLabel: s.cancelLabel,
      icon: Icons.delete_outline,
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await auth.deleteAccount(
        password: hasPassword ? _password.text : null,
        channel: hasPassword
            ? null
            : (auth.phone != null
                  ? ContactChannel.phone
                  : ContactChannel.email),
        code: hasPassword ? null : _code.text.trim(),
      );
      if (!mounted) return;
      await Navigator.of(context).pushAndRemoveUntil<void>(
        MaterialPageRoute<void>(builder: (_) => SplashPage(auth: auth)),
        (Route<void> route) => false,
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.detail ?? s.securityDeleteFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AuthRepository auth = AuthScope.of(context);
    final bool hasPassword = auth.hasPassword;
    final String? identifier = auth.phone ?? auth.email;

    return SettingsPageScaffold(
      title: s.deleteAccount,
      bottomBar: AnchorActionButton(
        key: DeleteAccountPage.submitKey,
        label: _busy ? s.setupSaving : s.deleteAccountPrimary,
        destructive: true,
        onTap: () => _submit(auth),
      ),
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
          child: Text(
            s.securityDeleteWarning,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textDanger,
            ),
          ),
        ),
        SettingsCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                hasPassword
                    ? s.securityDeletePasswordLabel
                    : s.securityDeleteSendCode,
                style: AppTextStyles.bodySmallRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              if (hasPassword)
                _input(
                  key: DeleteAccountPage.passwordInputKey,
                  controller: _password,
                  obscure: true,
                  formatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.deny(RegExp(r'\s')),
                    LengthLimitingTextInputFormatter(64),
                  ],
                )
              else ...<Widget>[
                Text(
                  identifier == null
                      ? s.accountNotBound
                      : (auth.phone != null
                            ? s.maskPhone(identifier)
                            : s.maskEmail(identifier)),
                  style: AppTextStyles.bodyLargeRegular.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                if (identifier != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _input(
                          key: DeleteAccountPage.codeInputKey,
                          controller: _code,
                          obscure: false,
                          formatters: <TextInputFormatter>[
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        key: DeleteAccountPage.sendCodeKey,
                        onTap: () => _sendCode(auth, identifier),
                        behavior: HitTestBehavior.opaque,
                        child: Text(
                          _sending
                              ? s.sendingCode
                              : (_secondsLeft > 0
                                    ? s.resendCountdown(_secondsLeft)
                                    : s.sendCode),
                          style: AppTextStyles.bodySmallMedium.copyWith(
                            color: _secondsLeft > 0
                                ? c.textTertiary
                                : c.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _error!,
                    key: DeleteAccountPage.errorKey,
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: c.textDanger,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _input({
    required Key key,
    required TextEditingController controller,
    required bool obscure,
    required List<TextInputFormatter> formatters,
  }) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return SizedBox(
      height: AppOnboardingMetrics.inputHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(AppOnboardingMetrics.inputRadius),
          border: Border.all(color: c.borderStrong, width: 1.5),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            key: key,
            controller: controller,
            obscureText: obscure,
            enableSuggestions: false,
            autocorrect: false,
            keyboardType: obscure ? TextInputType.text : TextInputType.number,
            inputFormatters: formatters,
            onChanged: (_) => setState(() => _error = null),
            style: AppTextStyles.bodyLargeRegular.copyWith(
              color: c.textPrimary,
            ),
            decoration: const InputDecoration(
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ),
    );
  }
}
