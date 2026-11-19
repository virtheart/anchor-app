import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/account_api.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/email_validator.dart';
import 'package:anchor_app/core/login_identifier.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';

/// 换绑密保手机 / 邮箱：新号码或新邮箱先收验证码，校验通过后服务端
/// 会把其他设备的会话全部退出，所以页面明确提示这一点。
class SecurityContactPage extends StatefulWidget {
  const SecurityContactPage({super.key, required this.channel});

  final ContactChannel channel;

  static const Key currentRowKey = Key('security_contact_current_row');
  static const Key targetInputKey = Key('security_contact_target');
  static const Key codeInputKey = Key('security_contact_code');
  static const Key sendCodeKey = Key('security_contact_send_code');
  static const Key submitKey = Key('security_contact_submit');
  static const Key errorKey = Key('security_contact_error');

  @override
  State<SecurityContactPage> createState() => _SecurityContactPageState();
}

class _SecurityContactPageState extends State<SecurityContactPage> {
  final TextEditingController _target = TextEditingController();
  final TextEditingController _code = TextEditingController();

  Timer? _timer;
  int _secondsLeft = 0;
  bool _sending = false;
  bool _busy = false;
  String? _error;
  String? _codeError;

  bool get _isPhone => widget.channel == ContactChannel.phone;

  @override
  void dispose() {
    _timer?.cancel();
    _target.dispose();
    _code.dispose();
    super.dispose();
  }

  String? _targetProblem(AppStrings s) {
    final String value = _target.text.trim();
    if (value.isEmpty) return s.securityContactRequired;
    final bool valid = _isPhone
        ? LoginIdentifier.check(value) == IdentifierProblem.none &&
              !value.contains('@')
        : EmailValidator.isValid(value);
    return valid ? null : s.accountInvalid;
  }

  Future<void> _send() async {
    if (_sending || _secondsLeft > 0) return;
    final AppStrings s = AppStrings.of(context);
    final String? problem = _targetProblem(s);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final CodeDelivery delivery = await AuthScope.of(context)
          .sendContactCode(channel: widget.channel, target: _target.text);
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

  Future<void> _submit() async {
    if (_busy) return;
    final AppStrings s = AppStrings.of(context);
    final String? problem = _targetProblem(s);
    final String? codeError = _code.text.trim().length != 6
        ? s.codeTooShort
        : null;
    setState(() {
      _error = problem;
      _codeError = codeError;
    });
    if (problem != null || codeError != null) return;

    setState(() => _busy = true);
    try {
      await AuthScope.of(context).updateContact(
        channel: widget.channel,
        target: _target.text,
        code: _code.text.trim(),
      );
      if (!mounted) return;
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(s.securityContactUpdated),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _codeError = error.detail ?? s.verifyInvalid;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AuthRepository auth = AuthScope.of(context);
    final String? current = _isPhone ? auth.phone : auth.email;
    final String currentValue = current == null
        ? s.accountNotBound
        : (_isPhone ? s.maskPhone(current) : s.maskEmail(current));

    return SettingsPageScaffold(
      title: _isPhone ? s.securityPhone : s.securityEmail,
      bottomBar: AnchorActionButton(
        key: SecurityContactPage.submitKey,
        label: _busy ? s.setupSaving : s.securityContactSave,
        onTap: _submit,
      ),
      children: <Widget>[
        SettingsSection(
          label: '',
          showLabel: false,
          rows: <Widget>[
            SettingsRow(
              key: SecurityContactPage.currentRowKey,
              icon: _isPhone ? Icons.phone_iphone : Icons.alternate_email,
              title: _isPhone ? s.securityPhoneCurrent : s.securityEmailCurrent,
              value: currentValue,
            ),
          ],
        ),
        const SizedBox(height: 16),
        SettingsCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _label(
                _isPhone
                    ? s.securityContactNewPhone
                    : s.securityContactNewEmail,
                c,
              ),
              const SizedBox(height: 8),
              _input(
                key: SecurityContactPage.targetInputKey,
                controller: _target,
                keyboardType: _isPhone
                    ? TextInputType.phone
                    : TextInputType.emailAddress,
                formatters: _isPhone
                    ? <TextInputFormatter>[
                        FilteringTextInputFormatter.deny(RegExp(r'\s')),
                        LengthLimitingTextInputFormatter(20),
                      ]
                    : null,
                error: _error != null,
              ),
              if (_error != null) _errorText(_error!, c),
              const SizedBox(height: 16),
              _label(s.codeInputLabel, c),
              const SizedBox(height: 8),
              _input(
                key: SecurityContactPage.codeInputKey,
                controller: _code,
                keyboardType: TextInputType.number,
                formatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                error: _codeError != null,
                trailing: GestureDetector(
                  key: SecurityContactPage.sendCodeKey,
                  onTap: _send,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12),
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
                ),
              ),
              if (_codeError != null) _errorText(_codeError!, c),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            _isPhone ? s.securityPhoneNote : s.securityEmailNote,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textTertiary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _label(String text, AppSemanticColors c) => Text(
    text,
    style: AppTextStyles.bodySmallRegular.copyWith(color: c.textSecondary),
  );

  Widget _errorText(String text, AppSemanticColors c) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      text,
      key: SecurityContactPage.errorKey,
      style: AppTextStyles.bodySmallRegular.copyWith(color: c.textDanger),
    ),
  );

  Widget _input({
    required Key key,
    required TextEditingController controller,
    required TextInputType keyboardType,
    List<TextInputFormatter>? formatters,
    required bool error,
    Widget? trailing,
  }) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return SizedBox(
      height: AppOnboardingMetrics.inputHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(AppOnboardingMetrics.inputRadius),
          border: Border.all(
            color: error ? c.borderDanger : c.borderStrong,
            width: 1.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  key: key,
                  controller: controller,
                  keyboardType: keyboardType,
                  inputFormatters: formatters,
                  textInputAction: trailing == null
                      ? TextInputAction.done
                      : TextInputAction.next,
                  enableSuggestions: !_isPhone,
                  autocorrect: false,
                  onChanged: (_) => setState(() {
                    _error = null;
                    _codeError = null;
                  }),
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
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
