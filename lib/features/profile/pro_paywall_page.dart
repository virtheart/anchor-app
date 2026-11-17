import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/membership_store.dart';
import 'package:anchor_app/features/profile/manage_plan_page.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';

/// L06 Anchor Pro 介绍页。当前只支持兑换码开通，支付方式后续接入。
class ProPaywallPage extends StatelessWidget {
  const ProPaywallPage({super.key});

  static const Key primaryKey = Key('paywall_primary');

  static const List<IconData> featureIcons = <IconData>[
    Icons.auto_awesome,
    Icons.cloud_sync_outlined,
    Icons.payments_outlined,
  ];

  void _openRedeem(BuildContext context) {
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(builder: (_) => const ManagePlanPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final MembershipStore? membership = MembershipStoreScope.maybeOf(context);
    final int limit = membership?.data?.proDailyLimit ?? 200;
    final Widget bottomBar = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AnchorActionButton(
          key: primaryKey,
          label: s.paywallRedeemCta,
          onTap: () => _openRedeem(context),
        ),
        const SizedBox(height: 8),
        Text(
          s.paywallPaymentSoon,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmallRegular.copyWith(color: c.textTertiary),
        ),
      ],
    );

    return SettingsPageScaffold(
      closeIcon: true,
      titleWidget: Text(
        s.proPlanName,
        style: AppTextStyles.bodyMediumRegular.copyWith(color: c.textSecondary),
      ),
      bottomBar: bottomBar,
      children: <Widget>[
        const Center(child: ProGlyph(size: 52, radius: 14)),
        const SizedBox(height: 16),
        _Headline(strings: s, colors: c),
        const SizedBox(height: 6),
        Text(
          s.paywallTagline,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMediumRegular.copyWith(
            color: c.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        SettingsCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            children: <Widget>[
              for (int i = 0; i < s.paywallFeatures.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: 12),
                _FeatureRow(
                  icon: featureIcons[i],
                  title: s.paywallFeatures[i][0],
                  subtitle: s.paywallFeatures[i][1],
                  colors: c,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        SettingsCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: <Widget>[
              Icon(Icons.bolt_outlined, size: 18, color: c.textPrimary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.paywallAiPro(limit),
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline({required this.strings, required this.colors});

  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          strings.paywallPlanLess,
          style: AppTextStyles.headingH2.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(width: 4),
        Container(
          color: colors.highlightMarker,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            strings.paywallDoMore,
            style: AppTextStyles.headingH2.copyWith(
              color: colors.highlightOnMarker,
            ),
          ),
        ),
      ],
    ),
  );
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.colors,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 37,
    child: Row(
      children: <Widget>[
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: colors.borderDefault),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 16, color: colors.textPrimary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmallRegular.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
