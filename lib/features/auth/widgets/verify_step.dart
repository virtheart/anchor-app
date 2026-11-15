import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// A07 Verify code 的输入态：6 个 52×60 验证码格子 + 重发提示。
///
/// 没有后端，固定验证码 [mockCode]，输满 6 位即校验；正确则回调 [onVerified]，
/// 由页面切到引导流程。设计稿里的数字键盘是 mockup，这里改用系统数字键盘。
class VerifyStep extends StatefulWidget {
  const VerifyStep({
    super.key,
    required this.strings,
    required this.onVerified,
  });

  /// 无后端时的固定验证码（6 位，与设计稿的 6 个格子一致）。
  static const String mockCode = '999999';

  static const Key inputKey = Key('auth_code_input');
  static const Key errorKey = Key('auth_verify_error');

  final AppStrings strings;
  final VoidCallback onVerified;

  @override
  State<VerifyStep> createState() => _VerifyStepState();
}

class _VerifyStepState extends State<VerifyStep> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  String _code = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    // 从 A05 切过来时焦点还挂在刚被移除的邮箱输入框上，
    // 单靠 autofocus 抢不回来（键盘不会弹），等这一帧结束再显式请求。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() {
      _code = value;
      _error = null;
    });
    if (value.length != VerifyStep.mockCode.length) return;
    if (value == VerifyStep.mockCode) {
      widget.onVerified();
    } else {
      setState(() => _error = widget.strings.verifyInvalid);
    }
  }

  void _focusInput() => _focus.requestFocus();

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Stack(
      children: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Resend chip：设计稿是静态 0:46；没有后端，不实现真实重发倒计时。
            Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: c.bgSubtle,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    widget.strings.resendIn,
                    style: AppTextStyles.labelSmall
                        .copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '0:46',
                    style: AppTextStyles.labelSmallSemiBold
                        .copyWith(color: c.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _focusInput,
              child: Row(
                children: <Widget>[
                  for (int i = 0; i < VerifyStep.mockCode.length; i++) ...<Widget>[
                    if (i > 0)
                      const SizedBox(width: AppOnboardingMetrics.digitGap),
                    Expanded(child: _DigitBox(index: i, code: _code, colors: c)),
                  ],
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _error!,
                  key: VerifyStep.errorKey,
                  style: AppTextStyles.bodySmallRegular
                      .copyWith(color: c.textDanger),
                ),
              ),
          ],
        ),
        // 隐藏的输入框：只负责接系统数字键盘，视觉由上面的 6 个格子呈现。
        Positioned(
          left: 0,
          top: 0,
          width: 1,
          height: 1,
          child: Opacity(
            opacity: 0,
            child: TextField(
              key: VerifyStep.inputKey,
              focusNode: _focus,
              controller: _controller,
              keyboardType: TextInputType.number,
              showCursor: false,
              enableInteractiveSelection: false,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(VerifyStep.mockCode.length),
              ],
              style: const TextStyle(fontSize: 1, color: Colors.transparent),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: _onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class _DigitBox extends StatelessWidget {
  const _DigitBox({
    required this.index,
    required this.code,
    required this.colors,
  });

  final int index;
  final String code;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    final bool focused = index == code.length;
    final String digit = index < code.length ? code[index] : '';

    return Container(
      key: Key('auth_code_box_$index'),
      height: AppOnboardingMetrics.digitHeight,
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppOnboardingMetrics.digitRadius),
        border: Border.all(
          color: focused ? colors.borderStrong : colors.borderDefault,
          width: focused ? 1.5 : 1,
        ),
      ),
      child: Center(
        child: Text(
          digit,
          style: AppTextStyles.headingH2.copyWith(color: colors.textPrimary),
        ),
      ),
    );
  }
}
