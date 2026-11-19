import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/login_identifier.dart';
import 'package:anchor_app/features/auth/widgets/auth_submit_button.dart';

/// A05 的输入态：一个邮箱 / 手机号输入框 + 右端 40×40 深色提交箭头。
///
/// 账号不存在会自动注册，所以这里既是注册也是登录。提交时由页面发验证码，
/// 成功后同一页切到 Verify；失败则把服务端提示交回输入框下方显示。
class EmailStep extends StatefulWidget {
  const EmailStep({
    super.key,
    required this.strings,
    required this.onSubmit,
    this.onUsePassword,
    this.onForgotPassword,
  });

  static const Key boxKey = Key('auth_account_box');
  static const Key inputKey = Key('auth_account_input');
  static const Key errorKey = Key('auth_account_error');
  static const Key submitKey = Key('auth_account_submit');
  static const Key usePasswordKey = Key('auth_use_password');
  static const Key forgotKey = Key('auth_forgot_password');

  final AppStrings strings;

  /// 返回 null 表示验证码已发出，非 null 是要显示的错误文案。
  final Future<String?> Function(String identifier) onSubmit;

  /// 点了「改用密码登录」：把当前输入框里的内容带过去预填。
  /// 绑定现有账号页不需要密码入口，传 null 即隐藏该链接。
  final ValueChanged<String>? onUsePassword;

  /// 点了「忘记密码」：直接用当前输入的账号去发重置验证码。
  /// 与密码登录页共用同一套「邮箱 / 短信二选一」流程。
  final ValueChanged<String>? onForgotPassword;

  @override
  State<EmailStep> createState() => _EmailStepState();
}

class _EmailStepState extends State<EmailStep> {
  final TextEditingController _controller = TextEditingController();

  IdentifierProblem _problem = IdentifierProblem.none;
  String? _serverError;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? get _message => switch (_problem) {
    IdentifierProblem.none => _serverError,
    IdentifierProblem.empty => widget.strings.accountRequired,
    IdentifierProblem.invalid => widget.strings.accountInvalid,
  };

  Future<void> _submit() async {
    if (_busy) return;
    final String value = _controller.text.trim();
    final IdentifierProblem problem = LoginIdentifier.check(value);
    if (problem != IdentifierProblem.none) {
      setState(() {
        _problem = problem;
        _serverError = null;
      });
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _problem = IdentifierProblem.none;
      _serverError = null;
    });
    final String? error = await widget.onSubmit(value);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _serverError = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String? message = _message;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SizedBox(height: 24),
        SizedBox(
          height: AppOnboardingMetrics.inputHeight,
          child: DecoratedBox(
            key: EmailStep.boxKey,
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius: BorderRadius.circular(
                AppOnboardingMetrics.inputRadius,
              ),
              border: Border.all(
                color: message == null ? c.borderStrong : c.borderDanger,
                width: 1.5,
              ),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 20, right: 8),
                    child: TextField(
                      key: EmailStep.inputKey,
                      controller: _controller,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.go,
                      onSubmitted: (_) => _submit(),
                      onChanged: (_) {
                        if (_problem != IdentifierProblem.none ||
                            _serverError != null) {
                          setState(() {
                            _problem = IdentifierProblem.none;
                            _serverError = null;
                          });
                        }
                      },
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.deny(RegExp(r'\s')),
                        LengthLimitingTextInputFormatter(320),
                      ],
                      style: AppTextStyles.bodyLargeRegular.copyWith(
                        color: c.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: widget.strings.accountHint,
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
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: AuthSubmitButton(
                    key: EmailStep.submitKey,
                    label: widget.strings.accountSubmitLabel,
                    loading: _busy,
                    onTap: _submit,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (message != null)
          Padding(
            padding: const EdgeInsets.only(left: 20, top: 12),
            child: Text(
              message,
              key: EmailStep.errorKey,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: c.textDanger,
              ),
            ),
          ),
        if (widget.onUsePassword != null ||
            widget.onForgotPassword != null) ...[
          const SizedBox(height: 8),
          // 用 Wrap 而不是 Row + Spacer：大字号或长文案时自动换行，
          // 不会像固定单行那样把右侧链接挤出屏幕。
          Wrap(
            spacing: 20,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              if (widget.onUsePassword != null)
                Semantics(
                  button: true,
                  child: GestureDetector(
                    key: EmailStep.usePasswordKey,
                    behavior: HitTestBehavior.opaque,
                    onTap: () => widget.onUsePassword!(_controller.text.trim()),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        widget.strings.usePasswordInstead,
                        style: AppTextStyles.bodyMediumMedium.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              if (widget.onForgotPassword != null)
                Semantics(
                  button: true,
                  child: GestureDetector(
                    key: EmailStep.forgotKey,
                    behavior: HitTestBehavior.opaque,
                    onTap: () =>
                        widget.onForgotPassword!(_controller.text.trim()),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        widget.strings.forgotPassword,
                        style: AppTextStyles.bodyMediumMedium.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
