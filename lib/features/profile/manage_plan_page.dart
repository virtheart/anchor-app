import 'package:flutter/material.dart';

import 'package:anchor_app/core/alipay_pay.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/billing_api.dart';
import 'package:anchor_app/core/billing_purchase.dart';
import 'package:anchor_app/core/billing_scope.dart';
import 'package:anchor_app/core/membership_api.dart';
import 'package:anchor_app/core/membership_store.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';

/// L08 方案与兑换：会员状态、AI 点数包、支付宝购买、兑换码开机与记录。
class ManagePlanPage extends StatefulWidget {
  const ManagePlanPage({super.key});

  static const Key redeemFieldKey = Key('manage_plan_redeem_field');
  static const Key redeemButtonKey = Key('manage_plan_redeem_button');
  static const Key noticeKey = Key('manage_plan_notice');

  @override
  State<ManagePlanPage> createState() => _ManagePlanPageState();
}

class _ManagePlanPageState extends State<ManagePlanPage> {
  final TextEditingController _code = TextEditingController();
  List<BillingProductData> _products = const <BillingProductData>[];
  bool _requestedProducts = false;
  String? _payingCode;
  String? _notice;
  bool _noticeOk = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_requestedProducts) return;
    _requestedProducts = true;
    _loadProducts();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    final BillingScope? scope = BillingScope.maybeOf(context);
    if (scope == null) return;
    try {
      final List<BillingProductData> products = await scope.api.fetchProducts();
      if (!mounted) return;
      setState(() => _products = products);
    } on BillingException {
      // 商品加载失败时保留兑换码入口。
    }
  }

  BillingProductData? get _proProduct {
    for (final BillingProductData product in _products) {
      if (product.isProLifetime) return product;
    }
    return null;
  }

  List<BillingProductData> get _creditPacks => <BillingProductData>[
    for (final BillingProductData product in _products)
      if (product.isAiCredits) product,
  ];

  void _showNotice(String message, {required bool ok}) {
    setState(() {
      _notice = message;
      _noticeOk = ok;
    });
  }

  Future<void> _buy(BillingProductData product) async {
    final BillingScope? scope = BillingScope.maybeOf(context);
    if (scope == null || _payingCode != null) return;
    final AppStrings s = AppStrings.of(context);
    final MembershipStore? store = MembershipStoreScope.maybeOf(context);
    setState(() {
      _payingCode = product.code;
      _notice = s.billingCreatingOrder;
      _noticeOk = false;
    });

    final PurchaseOutcome outcome = await purchaseWithAlipay(
      api: scope.api,
      payer: scope.payer,
      productCode: product.code,
    );
    if (!mounted) return;

    if (outcome.status == PurchaseStatus.success) {
      await store?.refresh();
    }
    if (!mounted) return;

    final String message = switch (outcome.status) {
      PurchaseStatus.success => s.billingPaySuccess,
      PurchaseStatus.cancelled => s.billingPayCancelled,
      PurchaseStatus.notInstalled => s.billingNotInstalled,
      PurchaseStatus.pending => s.billingPayPending,
      PurchaseStatus.failed =>
        outcome.message?.isNotEmpty == true
            ? outcome.message!
            : s.billingPayFailed,
    };
    setState(() => _payingCode = null);
    _showNotice(message, ok: outcome.status == PurchaseStatus.success);
  }

  Future<void> _redeem(AppStrings s) async {
    final MembershipStore? store = MembershipStoreScope.maybeOf(context);
    final String code = _code.text.trim();
    if (code.isEmpty) {
      _showNotice(s.membershipRedeemEmpty, ok: false);
      return;
    }
    if (store == null) return;
    try {
      final String message = await store.redeem(code);
      if (!mounted) return;
      _code.clear();
      _showNotice(message, ok: true);
    } catch (error) {
      if (!mounted) return;
      final String message = error is ApiException && error.detail != null
          ? error.detail!
          : s.membershipRedeemFailed;
      _showNotice(message, ok: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final MembershipStore? store = MembershipStoreScope.maybeOf(context);
    final MembershipData? data = store?.data;
    final bool pro = data?.isPro ?? false;
    // AI 点数、AI 权益只对内测分组展示，普通用户不出现任何 AI 文案。
    final bool showAi = AuthScope.maybeOf(context)?.user?.isBeta ?? false;
    final BillingScope? billing = BillingScope.maybeOf(context);
    final bool canPay = alipayPaySupported && billing != null;
    final BillingProductData? proProduct = _proProduct;
    final List<BillingProductData> packs = _creditPacks;

    return SettingsPageScaffold(
      title: s.planYourPlan,
      children: <Widget>[
        _PlanCard(strings: s, colors: c, data: data, pro: pro, showAi: showAi),
        const SizedBox(height: 18),
        Text(
          s.membershipPerks,
          style: AppTextStyles.captionMedium.copyWith(
            color: c.textTertiary,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 10),
        SettingsCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(
            children: <Widget>[
              if (showAi) ...<Widget>[
                _PerkRow(
                  icon: Icons.auto_awesome,
                  title: s.membershipPerkAi,
                  value: s.membershipAiLimit(data?.freeDailyPoints ?? 5),
                  colors: c,
                ),
                Divider(height: 1, color: c.borderDefault),
              ],
              _PerkRow(
                icon: Icons.workspace_premium_outlined,
                title: s.membershipPerkCloud,
                value: pro ? s.membershipLifetime : s.membershipFreeName,
                colors: c,
              ),
            ],
          ),
        ),
        if (!pro && proProduct != null && canPay) ...<Widget>[
          const SizedBox(height: 18),
          _PurchaseCard(
            product: proProduct,
            strings: s,
            colors: c,
            busy: _payingCode == proProduct.code,
            showAi: showAi,
            onBuy: () => _buy(proProduct),
          ),
        ],
        if (showAi && packs.isNotEmpty) ...<Widget>[
          const SizedBox(height: 18),
          Text(
            s.membershipCreditsTitle,
            style: AppTextStyles.captionMedium.copyWith(
              color: c.textTertiary,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.membershipCreditsDesc,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textTertiary,
            ),
          ),
          const SizedBox(height: 10),
          for (final BillingProductData pack in packs) ...<Widget>[
            _CreditPackRow(
              product: pack,
              strings: s,
              colors: c,
              canPay: canPay,
              busy: _payingCode == pack.code,
              onBuy: () => _buy(pack),
            ),
            const SizedBox(height: 8),
          ],
        ],
        if (!canPay) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            s.billingDesktopHint,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textTertiary,
            ),
          ),
        ],
        const SizedBox(height: 18),
        Text(
          s.membershipRedeemTitle,
          style: AppTextStyles.captionMedium.copyWith(
            color: c.textTertiary,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 10),
        DecoratedBox(
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: TextField(
              key: ManagePlanPage.redeemFieldKey,
              controller: _code,
              autocorrect: false,
              textCapitalization: TextCapitalization.characters,
              onSubmitted: (_) => _redeem(s),
              style: AppTextStyles.bodyMediumRegular.copyWith(
                color: c.textPrimary,
                letterSpacing: 1.2,
              ),
              decoration: InputDecoration(
                hintText: s.membershipRedeemHint,
                hintStyle: AppTextStyles.bodyMediumRegular.copyWith(
                  color: c.textDisabled,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        AnchorActionButton(
          key: ManagePlanPage.redeemButtonKey,
          label: (store?.redeeming ?? false)
              ? s.membershipRedeeming
              : s.membershipRedeemButton,
          height: 48,
          onTap: (store?.redeeming ?? false) ? () {} : () => _redeem(s),
        ),
        if (_notice != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              _notice!,
              key: ManagePlanPage.noticeKey,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: _noticeOk ? c.textSuccess : c.textDanger,
              ),
            ),
          ),
        const SizedBox(height: 20),
        Text(
          s.membershipHistory,
          style: AppTextStyles.captionMedium.copyWith(
            color: c.textTertiary,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 10),
        _History(strings: s, colors: c, items: data?.redemptions ?? const []),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.strings,
    required this.colors,
    required this.data,
    required this.pro,
    required this.showAi,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final MembershipData? data;
  final bool pro;
  final bool showAi;

  String _date(DateTime value) => '${value.year}/${value.month}/${value.day}';

  @override
  Widget build(BuildContext context) {
    final Color onCard = AppSemanticColors.light.textOnContrast;
    final DateTime? expiry = data?.expiresAt;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: AppSettingsColors.inkCardOf(context),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const ProGlyph(size: 20, radius: 5),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  pro ? strings.proPlanName : strings.membershipFreeName,
                  style: AppTextStyles.headingH5.copyWith(color: onCard),
                ),
              ),
              Text(
                pro
                    ? strings.membershipProActive
                    : strings.membershipCurrentPlan,
                style: AppTextStyles.bodySmallRegular.copyWith(color: onCard),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (pro && (data?.lifetime ?? false))
            Text(
              strings.membershipLifetime,
              style: AppTextStyles.bodyMediumRegular.copyWith(color: onCard),
            )
          else if (pro && expiry != null) ...<Widget>[
            Text(
              strings.membershipExpiresOn(_date(expiry)),
              style: AppTextStyles.bodyMediumRegular.copyWith(color: onCard),
            ),
            const SizedBox(height: 2),
            Text(
              strings.membershipDaysLeft(data?.daysLeft ?? 0),
              style: AppTextStyles.bodySmallMedium.copyWith(color: onCard),
            ),
          ] else if (showAi)
            Text(
              strings.membershipAiLimit(data?.freeDailyPoints ?? 5),
              style: AppTextStyles.bodyMediumRegular.copyWith(color: onCard),
            ),
          if (showAi && data != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              strings.membershipAiUsed(
                data!.freePointsUsed,
                data!.freeDailyPoints,
              ),
              style: AppTextStyles.bodySmallRegular.copyWith(color: onCard),
            ),
            const SizedBox(height: 2),
            Text(
              strings.membershipAiCredits(data!.aiCredits),
              style: AppTextStyles.bodySmallRegular.copyWith(color: onCard),
            ),
          ],
        ],
      ),
    );
  }
}

class _PurchaseCard extends StatelessWidget {
  const _PurchaseCard({
    required this.product,
    required this.strings,
    required this.colors,
    required this.busy,
    required this.showAi,
    required this.onBuy,
  });

  final BillingProductData product;
  final AppStrings strings;
  final AppSemanticColors colors;
  final bool busy;
  final bool showAi;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) => SettingsCard(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                product.name,
                style: AppTextStyles.bodyMediumMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ),
            Text(
              '¥${product.price}',
              style: AppTextStyles.headingH5.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ],
        ),
        if (showAi) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            strings.paywallGiftPoints,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: 10),
        AnchorActionButton(
          label: busy
              ? strings.billingPaying
              : '${strings.billingPayNow} ¥${product.price}',
          height: 44,
          onTap: busy ? () {} : onBuy,
        ),
      ],
    ),
  );
}

class _CreditPackRow extends StatelessWidget {
  const _CreditPackRow({
    required this.product,
    required this.strings,
    required this.colors,
    required this.canPay,
    required this.busy,
    required this.onBuy,
  });

  final BillingProductData product;
  final AppStrings strings;
  final AppSemanticColors colors;
  final bool canPay;
  final bool busy;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) => SettingsCard(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                product.name,
                style: AppTextStyles.bodyMediumMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              Text(
                strings.membershipCreditsUnit(product.points),
                style: AppTextStyles.bodySmallRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (canPay)
          SizedBox(
            width: 110,
            child: AnchorActionButton(
              label: busy ? strings.billingPaying : '¥${product.price}',
              height: 40,
              onTap: busy ? () {} : onBuy,
            ),
          )
        else
          Text(
            '¥${product.price}',
            style: AppTextStyles.bodyMediumMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
      ],
    ),
  );
}

class _PerkRow extends StatelessWidget {
  const _PerkRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.colors,
  });

  final IconData icon;
  final String title;
  final String value;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 58,
    child: Row(
      children: <Widget>[
        Icon(icon, size: 18, color: colors.textPrimary),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.bodyMediumMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ),
      ],
    ),
  );
}

class _History extends StatelessWidget {
  const _History({
    required this.strings,
    required this.colors,
    required this.items,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final List<MembershipRedemptionData> items;

  String _date(DateTime value) => '${value.month}/${value.day}';

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Text(
        strings.membershipHistoryEmpty,
        style: AppTextStyles.bodySmallRegular.copyWith(
          color: colors.textTertiary,
        ),
      );
    }
    return SettingsCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < items.length; i++) ...<Widget>[
            if (i > 0) Divider(height: 1, color: colors.borderDefault),
            SizedBox(
              height: 58,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          strings.membershipGrantedDays(items[i].durationDays),
                          style: AppTextStyles.bodyMediumMedium.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        Text(
                          items[i].source == 'manual'
                              ? strings.membershipManualGrant
                              : (items[i].code ??
                                    strings.membershipSourceRedeem),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmallRegular.copyWith(
                            color: colors.textSecondary,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _date(items[i].createdAt),
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: colors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
