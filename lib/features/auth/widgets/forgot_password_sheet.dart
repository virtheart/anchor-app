import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/email_validator.dart';
import 'package:anchor_app/core/login_identifier.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// A06 的 Forgot password 弹层：输入邮箱或手机号 → 发重置验证码。
///
/// 没有后端，校验通过就直接关闭弹层并返回标识，由页面统一弹提示。
class ForgotPasswordSheet extends StatefulWidget {
  const ForgotPasswordSheet({super.key, this.initialIdentifier});

  static const Key boxKey = Key('forgot_password_box');
  static const Key inputKey = Key('forgot_password_input');
  static const Key errorKey = Key('forgot_password_error');
  static const Key sendKey = Key('forgot_password_send');

  /// 从 A06 输入框带过来的值，省得用户再敲一遍。
  final String? initialIdentifier;

  static Future<String?> show(
    BuildContext context, {
    String? initialIdentifier,
  }) =>
      AnchorSheet.show<String>(
        context,
        // 刚好容下标题 / 说明 / 输入框 / 按钮；字放大时内部可滚动，不会溢出。
        height: 390,
        child: ForgotPasswordSheet(initialIdentifier: initialIdentifier),
      );

  @override
  State<ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends State<ForgotPasswordSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialIdentifier,
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final AppStrings s = AppStrings.of(context);
    final IdentifierProblem problem = LoginIdentifier.check(_controller.text);
    if (problem != IdentifierProblem.none) {
      setState(() {
        _error = problem == IdentifierProblem.empty
            ? s.identifierRequired
            : s.identifierInvalid;
      });
      return;
    }
    Navigator.of(context).pop(_controller.text.trim());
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
          style: AppTextStyles.bodyLargeRegular.copyWith(
            color: c.textTertiary,
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          key: ForgotPasswordSheet.boxKey,
          height: AppOnboardingMetrics.inputHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius:
                  BorderRadius.circular(AppOnboardingMetrics.inputRadius),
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
                  LengthLimitingTextInputFormatter(EmailValidator.maxLength),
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
        const SizedBox(height: 20),
        AnchorActionButton(
          key: ForgotPasswordSheet.sendKey,
          label: s.resetPasswordSend,
          onTap: _send,
        ),
      ],
    );
  }
}
