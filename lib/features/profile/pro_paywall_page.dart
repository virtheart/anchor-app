import 'package:flutter/material.dart';

import 'package:anchor_app/core/alipay_pay.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/billing_api.dart';
import 'package:anchor_app/core/billing_purchase.dart';
import 'package:anchor_app/core/billing_scope.dart';
import 'package:anchor_app/core/membership_store.dart';
import 'package:anchor_app/features/profile/manage_plan_page.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';

/// L06 Anchor Pro 介绍页：手机端可直接用支付宝一次买断，桌面端保留兑换码入口。
class ProPaywallPage extends StatefulWidget {
  const ProPaywallPage({super.key});

  static const Key primaryKey = Key('paywall_primary');
  static const Key buyKey = Key('paywall_buy');

  static const List<IconData> featureIcons = <IconData>[
    Icons.notifications_active_outlined,
    Icons.insights_outlined,
    Icons.group_outlined,
  ];

  @override
  State<ProPaywallPage> createState() => _ProPaywallPageState();
}

class _ProPaywallPageState extends State<ProPaywallPage> {
  BillingProductData? _product;
  bool _requested = false;
  bool _paying = false;
  String? _status;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_requested) return;
    _requested = true;
    _loadProduct();
  }

  Future<void> _loadProduct() async {
    final BillingScope? scope = BillingScope.maybeOf(context);
    if (scope == null) return;
    try {
      final List<BillingProductData> products = await scope.api.fetchProducts();
      if (!mounted) return;
      setState(() {
        _product = _firstProProduct(products);
      });
    } on BillingException {
      // 商品加载失败时退回兑换码入口，不阻断页面。
    }
  }

  BillingProductData? _firstProProduct(List<BillingProductData> products) {
    for (final BillingProductData product in products) {
      if (product.isProLifetime) return product;
    }
    return null;
  }

  void _openRedeem(BuildContext context) {
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(builder: (_) => const ManagePlanPage()),
    );
  }

  Future<void> _buy(BillingProductData product) async {
    final BillingScope? scope = BillingScope.maybeOf(context);
    if (scope == null || _paying) return;
    final AppStrings s = AppStrings.of(context);
    final MembershipStore? membership = MembershipStoreScope.maybeOf(context);
    setState(() {
      _paying = true;
      _status = s.billingCreatingOrder;
    });

    final PurchaseOutcome outcome = await purchaseWithAlipay(
      api: scope.api,
      payer: scope.payer,
      productCode: product.code,
    );
    if (!mounted) return;

    String status;
    switch (outcome.status) {
      case PurchaseStatus.success:
        status = s.billingPaySuccess;
        await membership?.refresh();
        break;
      case PurchaseStatus.cancelled:
        status = s.billingPayCancelled;
        break;
      case PurchaseStatus.notInstalled:
        status = s.billingNotInstalled;
        break;
      case PurchaseStatus.pending:
        status = s.billingPayPending;
        break;
      case PurchaseStatus.failed:
        status = outcome.message?.isNotEmpty == true
            ? outcome.message!
            : s.billingPayFailed;
        break;
    }

    if (!mounted) return;
    setState(() {
      _paying = false;
      _status = status;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    // 普通用户不展示「赠送 AI 点数」的权益。
    final bool showAi = AuthScope.maybeOf(context)?.user?.isBeta ?? false;
    final bool canPay =
        alipayPaySupported &&
        BillingScope.maybeOf(context) != null &&
        _product != null;

    final Widget bottomBar = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (canPay) ...<Widget>[
          AnchorActionButton(
            key: ProPaywallPage.buyKey,
            label: _paying
                ? s.billingPaying
                : '${s.billingPayNow} ¥${_product!.price}',
            onTap: _paying ? () {} : () => _buy(_product!),
          ),
          const SizedBox(height: 8),
          Text(
            s.paywallAlipayOnly,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textTertiary,
            ),
          ),
          TextButton(
            key: ProPaywallPage.primaryKey,
            onPressed: () => _openRedeem(context),
            child: Text(
              s.paywallRedeemCta,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
          ),
        ] else ...<Widget>[
          AnchorActionButton(
            key: ProPaywallPage.primaryKey,
            label: s.paywallRedeemCta,
            onTap: () => _openRedeem(context),
          ),
          const SizedBox(height: 8),
          Text(
            alipayPaySupported ? s.paywallPaymentSoon : s.paywallDesktopOnly,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textTertiary,
            ),
          ),
        ],
        if (_status != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            _status!,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textSecondary,
            ),
          ),
        ],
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
        if (_product != null) ...<Widget>[
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                '¥${_product!.price}',
                style: AppTextStyles.headingH2.copyWith(color: c.textPrimary),
              ),
              const SizedBox(width: 6),
              Text(
                s.membershipLifetime,
                style: AppTextStyles.bodyMediumRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
          if (showAi) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              s.paywallGiftPoints,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: c.textTertiary,
              ),
            ),
          ],
        ],
        const SizedBox(height: 16),
        SettingsCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            children: <Widget>[
              for (int i = 0; i < s.paywallFeatures.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: 12),
                _FeatureRow(
                  icon: ProPaywallPage.featureIcons[i],
                  title: s.paywallFeatures[i][0],
                  subtitle: s.paywallFeatures[i][1],
                  colors: c,
                ),
              ],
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
