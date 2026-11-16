import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/login_identifier.dart';
import 'package:anchor_app/features/auth/auth_flow.dart';
import 'package:anchor_app/features/auth/password_reset_ticket.dart';
import 'package:anchor_app/features/auth/reset_password_page.dart';
import 'package:anchor_app/features/auth/widgets/auth_close_button.dart';
import 'package:anchor_app/features/auth/widgets/auth_submit_button.dart';
import 'package:anchor_app/features/auth/widgets/forgot_password_sheet.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/flow_top_bar.dart';
import 'package:anchor_app/widgets/home_indicator.dart';
import 'package:anchor_app/widgets/step_header.dart';

/// A06 Log in —— 邮箱 / 手机号 + 密码，从 A05 的「改用密码登录」进入。
///
/// 一个标识输入框同时接受邮箱和手机号；登录成功后按引导完成度分流。
/// 密码规则由服务端策略控制，客户端只挡空值，具体错误以接口提示为准。
class PasswordLoginPage extends StatefulWidget {
  const PasswordLoginPage({
    super.key,
    required this.auth,
    this.initialIdentifier,
  });

  static const Key identifierBoxKey = Key('login_identifier_box');
  static const Key identifierInputKey = Key('login_identifier_input');
  static const Key identifierErrorKey = Key('login_identifier_error');
  static const Key passwordBoxKey = Key('login_password_box');
  static const Key passwordInputKey = Key('login_password_input');
  static const Key passwordErrorKey = Key('login_password_error');
  static const Key passwordToggleKey = Key('login_password_toggle');
  static const Key submitKey = Key('login_submit');
  static const Key forgotKey = Key('login_forgot');
  static const Key authErrorKey = Key('login_auth_error');
  static const Key backToCodeKey = Key('login_back_to_code');

  final AuthRepository auth;
  final String? initialIdentifier;

  @override
  State<PasswordLoginPage> createState() => _PasswordLoginPageState();
}

class _PasswordLoginPageState extends State<PasswordLoginPage> {
  late final TextEditingController _identifier = TextEditingController(
    text: widget.initialIdentifier,
  );
  final TextEditingController _password = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();

  IdentifierProblem _identifierProblem = IdentifierProblem.none;
  String? _passwordError;
  String? _authError;
  bool _obscure = true;
  bool _busy = false;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final AppStrings s = AppStrings.of(context);
    final IdentifierProblem problem = LoginIdentifier.check(_identifier.text);
    final String password = _password.text;
    final String? passwordError = password.isEmpty ? s.passwordRequired : null;

    setState(() {
      _identifierProblem = problem;
      _passwordError = passwordError;
      _authError = null;
    });
    if (problem != IdentifierProblem.none || passwordError != null) return;
    await _signIn();
  }

  Future<void> _signIn() async {
    final AppStrings s = AppStrings.of(context);
    setState(() => _busy = true);
    try {
      await widget.auth.loginWithPassword(
        identifier: _identifier.text,
        password: _password.text,
      );
      if (!mounted) return;
      await AuthFlow.openAfterAuth(context, widget.auth);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _authError = error.detail ?? s.requestFailed;
      });
    }
  }

  Future<void> _forgot() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final PasswordResetTicket? ticket = await ForgotPasswordSheet.show(
      context,
      auth: widget.auth,
      initialIdentifier: _identifier.text.trim(),
    );
    if (!mounted || ticket == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ResetPasswordPage(auth: widget.auth, ticket: ticket),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String? identifierMessage = switch (_identifierProblem) {
      IdentifierProblem.none => null,
      IdentifierProblem.empty => s.identifierRequired,
      IdentifierProblem.invalid => s.identifierInvalid,
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(context),
      child: Scaffold(
        backgroundColor: c.bgCanvas,
        // 与 A05 一致：键盘覆盖而不压缩设计稿比例。
        resizeToAvoidBottomInset: false,
        body: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            double x(double v) =>
                v / AppOnboardingMetrics.designWidth * constraints.maxWidth;
            double y(double v) =>
                v / AppOnboardingMetrics.designHeight * constraints.maxHeight;

            return Stack(
              children: <Widget>[
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.topBarTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  height: y(AppOnboardingMetrics.topBarHeight),
                  child: FlowTopBar(
                    label: s.loginFlowLabel,
                    trailing: AuthCloseButton(label: s.closeLabel),
                  ),
                ),
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.loginIconTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  child: StepHeader(
                    icon: Icons.lock_outline,
                    title: s.loginTitle,
                    description: s.loginDescription,
                  ),
                ),
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.loginContentTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _fieldBox(
                        key: PasswordLoginPage.identifierBoxKey,
                        hasError: identifierMessage != null,
                        // Row 让 TextField 按内容高度垂直居中；直接铺满 56 高的
                        // 盒子时 isDense 会把文字顶到上边缘。
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                child: TextField(
                                  key: PasswordLoginPage.identifierInputKey,
                                  controller: _identifier,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  onSubmitted: (_) =>
                                      _passwordFocus.requestFocus(),
                                  onChanged: (_) {
                                    if (_identifierProblem !=
                                            IdentifierProblem.none ||
                                        _authError != null) {
                                      setState(() {
                                        _identifierProblem =
                                            IdentifierProblem.none;
                                        _authError = null;
                                      });
                                    }
                                  },
                                  inputFormatters: <TextInputFormatter>[
                                    FilteringTextInputFormatter.deny(
                                      RegExp(r'\s'),
                                    ),
                                    LengthLimitingTextInputFormatter(320),
                                  ],
                                  style: AppTextStyles.bodyLargeRegular
                                      .copyWith(color: c.textPrimary),
                                  decoration: InputDecoration(
                                    hintText: s.identifierHint,
                                    hintStyle: AppTextStyles.bodyLargeRegular
                                        .copyWith(color: c.textDisabled),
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
                      if (identifierMessage != null)
                        _errorText(
                          identifierMessage,
                          key: PasswordLoginPage.identifierErrorKey,
                        ),
                      const SizedBox(
                        height: AppOnboardingMetrics.loginFieldGap,
                      ),
                      _fieldBox(
                        key: PasswordLoginPage.passwordBoxKey,
                        hasError: _passwordError != null,
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  left: 20,
                                  right: 8,
                                ),
                                child: TextField(
                                  key: PasswordLoginPage.passwordInputKey,
                                  controller: _password,
                                  focusNode: _passwordFocus,
                                  obscureText: _obscure,
                                  enableSuggestions: false,
                                  autocorrect: false,
                                  textInputAction: TextInputAction.go,
                                  onSubmitted: (_) => _submit(),
                                  onChanged: (_) {
                                    if (_passwordError != null ||
                                        _authError != null) {
                                      setState(() {
                                        _passwordError = null;
                                        _authError = null;
                                      });
                                    }
                                  },
                                  inputFormatters: <TextInputFormatter>[
                                    LengthLimitingTextInputFormatter(64),
                                  ],
                                  style: AppTextStyles.bodyLargeRegular
                                      .copyWith(color: c.textPrimary),
                                  decoration: InputDecoration(
                                    hintText: s.passwordHint,
                                    hintStyle: AppTextStyles.bodyLargeRegular
                                        .copyWith(color: c.textDisabled),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: _obscure ? s.showPassword : s.hidePassword,
                              child: GestureDetector(
                                key: PasswordLoginPage.passwordToggleKey,
                                behavior: HitTestBehavior.opaque,
                                onTap: () =>
                                    setState(() => _obscure = !_obscure),
                                child: SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: Icon(
                                    _obscure
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    size: 20,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            AuthSubmitButton(
                              key: PasswordLoginPage.submitKey,
                              label: s.loginSubmitLabel,
                              loading: _busy,
                              onTap: _submit,
                            ),
                            const SizedBox(width: 12),
                          ],
                        ),
                      ),
                      if (_passwordError != null)
                        _errorText(
                          _passwordError!,
                          key: PasswordLoginPage.passwordErrorKey,
                        ),
                      if (_authError != null)
                        _errorText(
                          _authError!,
                          key: PasswordLoginPage.authErrorKey,
                        ),
                      const SizedBox(
                        height: AppOnboardingMetrics.loginFieldGap,
                      ),
                      Semantics(
                        button: true,
                        child: GestureDetector(
                          key: PasswordLoginPage.forgotKey,
                          behavior: HitTestBehavior.opaque,
                          onTap: _forgot,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(
                              s.forgotPassword,
                              style: AppTextStyles.bodyMediumMedium.copyWith(
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.buttonTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  height: y(AppOnboardingMetrics.buttonHeight),
                  child: AnchorActionButton(
                    key: PasswordLoginPage.backToCodeKey,
                    label: s.useCodeInstead,
                    outlined: true,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                ),
                HomeIndicator(color: AppWelcomeColors.homeIndicatorOf(context)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _fieldBox({
    required Key key,
    required bool hasError,
    required Widget child,
  }) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    // 用 DecoratedBox 而不是 Container：Container 会把描边宽度算进内边距，
    // 行内元素整体缩进 1.5，提交箭头会偏离设计稿的 x=330。
    return SizedBox(
      key: key,
      height: AppOnboardingMetrics.inputHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(AppOnboardingMetrics.inputRadius),
          border: Border.all(
            color: hasError ? c.borderDanger : c.borderStrong,
            width: 1.5,
          ),
        ),
        child: child,
      ),
    );
  }

  Widget _errorText(String text, {required Key key}) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        text,
        key: key,
        style: AppTextStyles.bodySmallRegular.copyWith(color: c.textDanger),
      ),
    );
  }
}
