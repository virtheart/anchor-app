import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/email_validator.dart';
import 'package:anchor_app/features/auth/widgets/auth_submit_button.dart';

/// A05 Sign up 的输入态：362×56 胶囊输入框 + 右端 40×40 深色提交箭头。
///
/// 产品逻辑：不存在的邮箱会自动注册，所以这里既是注册也是登录，没有密码流程。
/// 提交成功后由页面把同一页切到 Verify 态，不跳新路由。
/// 输入框下方还有 A06 的入口（邮箱 / 手机号 + 密码登录），把当前输入带过去。
class EmailStep extends StatefulWidget {
  const EmailStep({
    super.key,
    required this.strings,
    required this.onSubmit,
    required this.onUsePassword,
  });

  static const Key submitKey = Key('auth_email_submit');
  static const Key usePasswordKey = Key('auth_use_password');

  final AppStrings strings;
  final ValueChanged<String> onSubmit;

  /// 点了「改用密码登录」：把当前输入框里的内容带过去预填。
  final ValueChanged<String> onUsePassword;

  @override
  State<EmailStep> createState() => _EmailStepState();
}

class _EmailStepState extends State<EmailStep> {
  final TextEditingController _controller = TextEditingController();

  /// 只在提交时置位；用户重新输入就清掉，避免边打字边报错。
  EmailProblem? _problem;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 空值与格式错误给不同提示，用户才知道要补什么。
  String? get _message => switch (_problem) {
        null || EmailProblem.none => null,
        EmailProblem.empty => widget.strings.emailRequired,
        EmailProblem.invalid => widget.strings.emailInvalid,
      };

  void _submit() {
    final String value = _controller.text;
    final EmailProblem problem = EmailValidator.check(value);
    if (problem != EmailProblem.none) {
      setState(() => _problem = problem);
      return;
    }
    widget.onSubmit(value.trim());
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String? message = _message;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // 设计稿输入框在 y=374，内容区从 350 起，因此顶部留 24。
        const SizedBox(height: 24),
        SizedBox(
          height: AppOnboardingMetrics.inputHeight,
          child: DecoratedBox(
            key: const Key('auth_email_box'),
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius:
                  BorderRadius.circular(AppOnboardingMetrics.inputRadius),
              // 出错时描边转红，和下方提示一起给出反馈。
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
                      key: const Key('auth_email_input'),
                      controller: _controller,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.go,
                      onSubmitted: (_) => _submit(),
                      onChanged: (_) {
                        if (_problem != null) setState(() => _problem = null);
                      },
                      inputFormatters: <TextInputFormatter>[
                        // 邮箱里不会出现空白字符，直接在输入阶段挡掉。
                        FilteringTextInputFormatter.deny(RegExp(r'\s')),
                        LengthLimitingTextInputFormatter(
                          EmailValidator.maxLength,
                        ),
                      ],
                      style: AppTextStyles.bodyLargeRegular
                          .copyWith(color: c.textPrimary),
                      decoration: InputDecoration(
                        hintText: widget.strings.emailHint,
                        hintStyle: AppTextStyles.bodyLargeRegular
                            .copyWith(color: c.textDisabled),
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
                    label: widget.strings.emailSubmitLabel,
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
              key: const Key('auth_email_error'),
              style: AppTextStyles.bodySmallRegular
                  .copyWith(color: c.textDanger),
            ),
          ),
        const SizedBox(height: 8),
        Semantics(
          button: true,
          child: GestureDetector(
            key: EmailStep.usePasswordKey,
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onUsePassword(_controller.text.trim()),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                widget.strings.usePasswordInstead,
                style: AppTextStyles.bodyMediumMedium
                    .copyWith(color: c.textPrimary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
