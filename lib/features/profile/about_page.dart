import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_version.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/profile/legal_page.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

/// 关于 Anchor 待办：品牌、版本与两份合规文档的入口。
class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  static const Key privacyRowKey = Key('about_privacy');
  static const Key termsRowKey = Key('about_terms');

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> with AppVersionState<AboutPage> {
  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    return SettingsPageScaffold(
      title: s.aboutAnchor,
      children: <Widget>[
        SizedBox(
          height: 172,
          child: Column(
            children: <Widget>[
              const Spacer(),
              const ProGlyph(size: 72, radius: 20),
              const SizedBox(height: 14),
              Text(
                s.appName,
                style: AppTextStyles.headingH3.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                s.aboutTagline,
                style: AppTextStyles.bodyMediumRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
        SettingsSection(
          label: '',
          showLabel: false,
          rows: <Widget>[
            SettingsRow(
              icon: Icons.info_outline,
              title: s.aboutVersionLabel,
              value: appVersion,
            ),
            SettingsRow(
              key: AboutPage.privacyRowKey,
              icon: Icons.description_outlined,
              title: s.privacyPolicyLabel,
              showChevron: true,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const LegalPage.privacy(),
                ),
              ),
            ),
            SettingsRow(
              key: AboutPage.termsRowKey,
              icon: Icons.article_outlined,
              title: s.termsLabel,
              showChevron: true,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const LegalPage.terms(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          s.aboutCopyright,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmallRegular.copyWith(color: c.textTertiary),
        ),
      ],
    );
  }
}
