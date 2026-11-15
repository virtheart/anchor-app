import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/profile/pro_welcome_page.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';

/// L06 Anchor Pro paywall（node 2032:6808 / 2044:14643；稿件原名 Docket Pro）。
///
/// 用户明确要求：这一页先做 UI，不接 IAP / 支付。所以：
/// - Restore 只是设计稿里的文字位，不发起购买恢复；
/// - Annual / Monthly 是本地单选，不产生订单；
/// - 「Start 7-day free trial」把 AppSettings.proTrial 置真后进入 L07，
///   这是流程状态，不是真实订阅。
class ProPaywallPage extends StatelessWidget {
  const ProPaywallPage({super.key});

  static const Key annualKey = Key('paywall_annual');
  static const Key monthlyKey = Key('paywall_monthly');
  static const Key primaryKey = Key('paywall_primary');

  static const List<IconData> featureIcons = <IconData>[
    Icons.auto_awesome,
    Icons.timer_outlined,
    Icons.calendar_today_outlined,
    Icons.palette_outlined,
  ];

  void _startTrial(BuildContext context, AppSettings settings) {
    settings.startTrial();
    // L07 没有返回按钮（稿件里是完成页），用 pushReplacement 换掉 paywall，
    // 这样从 L07 回主页面时不会退回已经失效的价格页。
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(builder: (_) => const ProWelcomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AppSettings settings = AppSettingsScope.of(context);
    final Widget bottomBar = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AnchorActionButton(
          key: primaryKey,
          label: s.paywallStartTrial,
          onTap: () => _startTrial(context, settings),
        ),
        const SizedBox(height: 8),
        Text(
          s.paywallFreeNote,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmallRegular.copyWith(color: c.textTertiary),
        ),
      ],
    );

    return SettingsPageScaffold(
      closeIcon: true,
      titleWidget: Text(
        s.paywallRestore,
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
        _Features(strings: s, colors: c),
        const SizedBox(height: 16),
        _AnnualPlan(
          key: annualKey,
          strings: s,
          colors: c,
          selected: settings.annualPlan,
          onTap: () => settings.setAnnualPlan(true),
        ),
        const SizedBox(height: 10),
        _MonthlyPlan(
          key: monthlyKey,
          strings: s,
          colors: c,
          selected: !settings.annualPlan,
          onTap: () => settings.setAnnualPlan(false),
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

class _Features extends StatelessWidget {
  const _Features({required this.strings, required this.colors});

  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) => SettingsCard(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    child: Column(
      children: <Widget>[
        for (int i = 0; i < strings.paywallFeatures.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 12),
          _FeatureRow(
            icon: ProPaywallPage.featureIcons[i],
            title: strings.paywallFeatures[i][0],
            subtitle: strings.paywallFeatures[i][1],
            colors: colors,
          ),
        ],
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

/// 年付卡：外层 ink 大卡（深色稿变 raised grey）+ 顶部 BEST VALUE 徽标，
/// 里面压一张白卡；选中时白卡描边加深、左侧单选点实心。
class _AnnualPlan extends StatelessWidget {
  const _AnnualPlan({
    super.key,
    required this.strings,
    required this.colors,
    required this.selected,
    required this.onTap,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color onCard = AppSemanticColors.light.textOnContrast;
    return Semantics(
      button: true,
      selected: selected,
      label: strings.paywallAnnual,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 108,
          decoration: BoxDecoration(
            color: AppSettingsColors.inkCardOf(context),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            children: <Widget>[
              SizedBox(
                height: 36,
                child: Center(
                  child: Text(
                    strings.paywallBestValue,
                    style: AppTextStyles.captionMicro.copyWith(color: onCard),
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.all(4),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: colors.bgSurface,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: selected
                          ? colors.borderFocus
                          : colors.borderDefault,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      _Radio(selected: selected, colors: colors),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              strings.paywallAnnual,
                              style: AppTextStyles.bodyLargeMedium.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            Text(
                              strings.paywallAnnualDetail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmallRegular.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _Price(
                        value: strings.paywallAnnualPrice,
                        unit: strings.paywallPerMonth,
                        colors: colors,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthlyPlan extends StatelessWidget {
  const _MonthlyPlan({
    super.key,
    required this.strings,
    required this.colors,
    required this.selected,
    required this.onTap,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: strings.paywallMonthly,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        height: 76,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: colors.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: selected ? colors.borderFocus : colors.borderDefault,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            _Radio(selected: selected, colors: colors),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    strings.paywallMonthly,
                    style: AppTextStyles.bodyLargeMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  Text(
                    strings.paywallCancelAnytime,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            _Price(
              value: strings.paywallMonthlyPrice,
              unit: strings.paywallPerMonth,
              colors: colors,
            ),
          ],
        ),
      ),
    ),
  );
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected, required this.colors});

  final bool selected;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) => Container(
    width: 20,
    height: 20,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: colors.borderStrong),
    ),
    alignment: Alignment.center,
    child: selected
        ? Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: colors.bgPrimary,
              shape: BoxShape.circle,
            ),
          )
        : null,
  );
}

class _Price extends StatelessWidget {
  const _Price({required this.value, required this.unit, required this.colors});

  final String value;
  final String unit;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.end,
    children: <Widget>[
      Text(
        value,
        style: AppTextStyles.numberMedium.copyWith(color: colors.textPrimary),
      ),
      Text(
        unit,
        style: AppTextStyles.bodySmallRegular.copyWith(
          color: colors.textSecondary,
        ),
      ),
    ],
  );
}
