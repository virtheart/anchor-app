import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/profile/legal_page.dart';

/// 登录页的一行式合规勾选：☐ 我已阅读并同意《隐私政策》和《用户协议》。
///
/// 与早期那个阻塞首屏的全屏同意页不同，这里不挡首屏：用户能先浏览欢迎页，
/// 但点击任意登录入口前必须勾选。两份政策都可以直接点开查阅，勾选结果由调用方
/// 持久化到 AppSettings。
class LegalConsentCheckbox extends StatelessWidget {
  const LegalConsentCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
  });

  static const Key checkboxKey = Key('legal_consent_checkbox');

  final bool value;
  final ValueChanged<bool> onChanged;

  void _toggle() => onChanged(!value);

  void _open(BuildContext context, LegalDocument document) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => document == LegalDocument.privacy
            ? const LegalPage.privacy()
            : const LegalPage.terms(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final TextStyle style = AppTextStyles.bodySmallRegular.copyWith(
      color: c.textSecondary,
    );
    final linkStyle = style.copyWith(color: c.textBrand);

    return Semantics(
      checked: value,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          GestureDetector(
            key: checkboxKey,
            behavior: HitTestBehavior.opaque,
            onTap: _toggle,
            child: _ConsentBox(checked: value, colors: c),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: RichText(
              text: TextSpan(
                style: style,
                children: <TextSpan>[
                  TextSpan(
                    text: s.legalConsentPrefix,
                    recognizer: TapGestureRecognizer()..onTap = _toggle,
                  ),
                  TextSpan(
                    text: s.legalConsentPrivacyLink,
                    style: linkStyle,
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => _open(context, LegalDocument.privacy),
                  ),
                  TextSpan(
                    text: s.legalConsentJoin,
                    recognizer: TapGestureRecognizer()..onTap = _toggle,
                  ),
                  TextSpan(
                    text: s.legalConsentTermsLink,
                    style: linkStyle,
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => _open(context, LegalDocument.terms),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 18×18 的方框：勾选后填主题主色并画白色对勾，未勾选是描边空框。
class _ConsentBox extends StatelessWidget {
  const _ConsentBox({required this.checked, required this.colors});

  final bool checked;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: checked ? colors.bgPrimary : Colors.transparent,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          // 未勾选时用中灰描边：borderStrong 在浅底上几乎看不见，
          // 勾选框必须一眼能认出是可点的控件。
          color: checked ? colors.bgPrimary : colors.textTertiary,
          width: 1.5,
        ),
      ),
      child: checked
          ? Icon(Icons.check, size: 14, color: colors.textOnPrimary)
          : null,
    );
  }
}
