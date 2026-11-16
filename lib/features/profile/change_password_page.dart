import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';

/// 设置 / 修改登录密码，走 PUT /auth/password。
///
/// 验证码注册的账号还没有密码，只显示新密码与确认；已有密码的账号
/// 需要先输入当前密码。长度和字符要求由服务端策略校验。
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key, required this.auth});

  static const Key currentInputKey = Key('password_current_input');
  static const Key newInputKey = Key('password_new_input');
  static const Key confirmInputKey = Key('password_confirm_input');
  static const Key currentErrorKey = Key('password_current_error');
  static const Key newErrorKey = Key('password_new_error');
  static const Key confirmErrorKey = Key('password_confirm_error');
  static const Key submitKey = Key('password_submit');
  static const Key serverErrorKey = Key('password_server_error');

  final AuthRepository auth;

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final TextEditingController _current = TextEditingController();
  final TextEditingController _new = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  String? _currentError;
  String? _newError;
  String? _confirmError;
  String? _serverError;
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final AppStrings s = AppStrings.of(context);
    final bool hasPassword = widget.auth.hasPassword;
    final String? currentError = hasPassword && _current.text.isEmpty
        ? s.invalidCurrentPassword
        : null;
    final String? newError = _new.text.isEmpty ? s.passwordRequired : null;
    final String? confirmError = _new.text != _confirm.text
        ? s.passwordsDoNotMatch
        : null;

    setState(() {
      _currentError = currentError;
      _newError = newError;
      _confirmError = confirmError;
      _serverError = null;
    });
    if (currentError != null || newError != null || confirmError != null) {
      return;
    }

    setState(() => _busy = true);
    try {
      await widget.auth.updatePassword(
        newPassword: _new.text,
        currentPassword: hasPassword ? _current.text : null,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _serverError = error.detail ?? s.requestFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool hasPassword = widget.auth.hasPassword;

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SettingsPageScaffold(
        title: hasPassword ? s.changePassword : s.setPassword,
        bottomBar: AnchorActionButton(
          key: ChangePasswordPage.submitKey,
          label: _busy
              ? s.setupSaving
              : (hasPassword ? s.changePassword : s.setPassword),
          onTap: _submit,
        ),
        children: <Widget>[
          Text(
            s.passwordPolicyHint,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textTertiary,
            ),
          ),
          const SizedBox(height: 16),
          SettingsCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (hasPassword) ...<Widget>[
                  _field(
                    label: s.currentPassword,
                    controller: _current,
                    inputKey: ChangePasswordPage.currentInputKey,
                    errorKey: ChangePasswordPage.currentErrorKey,
                    error: _currentError,
                    autofillHint: AutofillHints.password,
                  ),
                  const SizedBox(height: 16),
                ],
                _field(
                  label: s.newPassword,
                  controller: _new,
                  inputKey: ChangePasswordPage.newInputKey,
                  errorKey: ChangePasswordPage.newErrorKey,
                  error: _newError,
                  autofillHint: AutofillHints.newPassword,
                ),
                const SizedBox(height: 16),
                _field(
                  label: s.confirmPassword,
                  controller: _confirm,
                  inputKey: ChangePasswordPage.confirmInputKey,
                  errorKey: ChangePasswordPage.confirmErrorKey,
                  error: _confirmError,
                  autofillHint: AutofillHints.newPassword,
                ),
                if (_serverError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _serverError!,
                      key: ChangePasswordPage.serverErrorKey,
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: c.textDanger,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required Key inputKey,
    required Key errorKey,
    required String? error,
    required String autofillHint,
  }) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: AppTextStyles.bodySmallRegular.copyWith(
            color: c.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: AppOnboardingMetrics.inputHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius: BorderRadius.circular(
                AppOnboardingMetrics.inputRadius,
              ),
              border: Border.all(
                color: error == null ? c.borderStrong : c.borderDanger,
                width: 1.5,
              ),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      key: inputKey,
                      controller: controller,
                      obscureText: true,
                      enableSuggestions: false,
                      autocorrect: false,
                      autofillHints: <String>[autofillHint],
                      textInputAction: TextInputAction.next,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.deny(RegExp(r'\s')),
                        LengthLimitingTextInputFormatter(64),
                      ],
                      onChanged: (_) {
                        if (error != null ||
                            _currentError != null ||
                            _newError != null ||
                            _confirmError != null ||
                            _serverError != null) {
                          setState(() {
                            _currentError = null;
                            _newError = null;
                            _confirmError = null;
                            _serverError = null;
                          });
                        }
                      },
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
              ],
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              error,
              key: errorKey,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: c.textDanger,
              ),
            ),
          ),
      ],
    );
  }
}
