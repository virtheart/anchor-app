import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// A07 Verify code：6 个 52×60 验证码格子 + 真实重发倒计时。
///
/// 输满 6 位自动调用 [onVerify]；服务端校验通过后由页面分流到引导或主页面。
class VerifyStep extends StatefulWidget {
  const VerifyStep({
    super.key,
    required this.strings,
    required this.retryAfter,
    required this.onVerify,
    required this.onResend,
  });

  static const int codeLength = 6;

  static const Key inputKey = Key('auth_code_input');
  static const Key errorKey = Key('auth_verify_error');
  static const Key resendKey = Key('auth_code_resend');

  final AppStrings strings;
  final int retryAfter;

  /// 返回 null 表示已登录成功；非 null 是要显示的错误。
  final Future<String?> Function(String code) onVerify;

  /// 返回 null 表示重发成功；非 null 是要显示的错误。
  final Future<String?> Function() onResend;

  @override
  State<VerifyStep> createState() => _VerifyStepState();
}

class _VerifyStepState extends State<VerifyStep> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  Timer? _timer;
  String _code = '';
  String? _error;
  late int _secondsLeft = widget.retryAfter;
  bool _busy = false;
  bool _resending = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    if (_secondsLeft <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) return;
      setState(() {
        _secondsLeft = (_secondsLeft - 1).clamp(0, 24 * 60 * 60);
      });
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  void _onChanged(String value) {
    setState(() {
      _code = value;
      _error = null;
    });
    if (value.length != VerifyStep.codeLength) return;
    unawaited(_verify());
  }

  Future<void> _verify() async {
    if (_busy) return;
    final String code = _code;
    if (code.length != VerifyStep.codeLength) {
      setState(() => _error = widget.strings.codeTooShort);
      return;
    }

    setState(() => _busy = true);
    final String? error = await widget.onVerify(code);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error == null) return;
    _controller.clear();
    setState(() {
      _code = '';
      _error = error;
    });
    _focus.requestFocus();
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0 || _resending) return;
    setState(() => _resending = true);
    final String? error = await widget.onResend();
    if (!mounted) return;
    setState(() {
      _resending = false;
      _error = error;
      if (error == null) _secondsLeft = widget.retryAfter;
    });
    if (error == null) _startTimer();
  }

  String _clock(int seconds) {
    final int minutes = seconds ~/ 60;
    final String rest = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$rest';
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Stack(
      children: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            GestureDetector(
              key: VerifyStep.resendKey,
              onTap: _resend,
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: c.bgSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (_resending)
                      SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.5,
                          color: c.textSecondary,
                        ),
                      )
                    else
                      Text(
                        _secondsLeft > 0
                            ? widget.strings.resendIn
                            : widget.strings.resendCode,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    if (_secondsLeft > 0) ...<Widget>[
                      const SizedBox(width: 6),
                      Text(
                        _clock(_secondsLeft),
                        style: AppTextStyles.labelSmallSemiBold.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => _focus.requestFocus(),
              child: Row(
                children: <Widget>[
                  for (int i = 0; i < VerifyStep.codeLength; i++) ...<Widget>[
                    if (i > 0)
                      const SizedBox(width: AppOnboardingMetrics.digitGap),
                    Expanded(
                      child: _DigitBox(index: i, code: _code, colors: c),
                    ),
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
                  style: AppTextStyles.bodySmallRegular.copyWith(
                    color: c.textDanger,
                  ),
                ),
              ),
          ],
        ),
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
              enabled: !_busy,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(VerifyStep.codeLength),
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
