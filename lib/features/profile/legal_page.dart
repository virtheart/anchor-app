import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/profile/legal_texts.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

enum LegalDocument { privacy, terms }

/// 隐私政策 / 用户协议：随包内置的静态文本。
///
/// 正文放在 [LegalTexts]，这里只负责排版；两份文档共用一套样式。
class LegalPage extends StatelessWidget {
  const LegalPage.privacy({super.key}) : document = LegalDocument.privacy;

  const LegalPage.terms({super.key}) : document = LegalDocument.terms;

  final LegalDocument document;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool zh =
        (Localizations.maybeLocaleOf(context)?.languageCode ?? 'en') == 'zh';
    final List<LegalSection> sections = document == LegalDocument.privacy
        ? LegalTexts.privacy(zh)
        : LegalTexts.terms(zh);

    return SettingsPageScaffold(
      title: document == LegalDocument.privacy
          ? s.privacyPolicyLabel
          : s.termsLabel,
      children: <Widget>[
        Text(
          s.legalUpdated,
          style: AppTextStyles.bodySmallRegular.copyWith(color: c.textTertiary),
        ),
        const SizedBox(height: 16),
        for (final LegalSection section in sections) ...<Widget>[
          Text(
            section.heading,
            style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            section.body,
            style: AppTextStyles.bodyMediumRegular.copyWith(
              color: c.textSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 18),
        ],
      ],
    );
  }
}
