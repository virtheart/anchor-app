import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';

/// L08 Manage plan / Your plan（node 2032:7051 / 2044:14745）。
///
/// 入口：试用中点击 L01 的 Pro 横幅（此时右侧按钮是 Manage）。
/// 「Cancel trial」把 AppSettings.proTrial 置假并返回 L01，L01 横幅会
/// 自动变回「Try free」→ L06 的完整闭环。
/// Payment / Billing history 在稿件里只是带箭头的行，L 分区没有详情页，
/// 本轮保留静态行；Switch to monthly 只改本地套餐展示，不接支付。
class ManagePlanPage extends StatelessWidget {
  const ManagePlanPage({super.key});

  static const Key switchPlanKey = Key('manage_plan_switch');
  static const Key cancelTrialKey = Key('manage_plan_cancel');

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AppSettings settings = AppSettingsScope.of(context);
    final bool annual = settings.annualPlan;

    return SettingsPageScaffold(
      title: s.planYourPlan,
      children: <Widget>[
        _PlanCard(strings: s, colors: c, annual: annual),
        const SizedBox(height: 14),
        Text(
          s.planThisMonth,
          style: AppTextStyles.captionMedium.copyWith(
            color: c.textTertiary,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            _StatCard(
              label: s.planAiPlans,
              value: '6',
              note: s.planNowUnlimited,
              colors: c,
            ),
            const SizedBox(width: 10),
            _StatCard(
              label: s.planFocus,
              value: '9h 40m',
              note: s.planTracked,
              colors: c,
            ),
          ],
        ),
        const SizedBox(height: 14),
        SettingsSection(
          label: '',
          showLabel: false,
          rows: <Widget>[
            SettingsRow(
              icon: Icons.credit_card_outlined,
              title: s.planPayment,
              value: s.planApplePay,
              showChevron: true,
            ),
            SettingsRow(
              icon: Icons.receipt_long_outlined,
              title: s.planBillingHistory,
              showChevron: true,
            ),
            SettingsRow(
              key: switchPlanKey,
              icon: Icons.swap_horiz,
              title: annual ? s.planSwitchToMonthly : s.planSwitchToAnnual,
              subtitle: annual ? s.planMonthlyPrice : s.planAnnualPrice,
              height: 62,
              showChevron: true,
              onTap: () => settings.setAnnualPlan(!annual),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Semantics(
          button: true,
          label: s.planCancelTrial,
          excludeSemantics: true,
          child: GestureDetector(
            key: cancelTrialKey,
            // 取消试用和删除任务同属破坏性操作，统一走 M02 规格的二次确认；
            // 确认后才置假并退回 L01，取消则原地不动。
            onTap: () async {
              final bool confirmed = await AnchorDialog.show(
                context,
                title: s.planCancelConfirmTitle,
                description: s.planCancelConfirmDescription,
                primaryLabel: s.planCancelConfirmPrimary,
                secondaryLabel: s.planKeepPro,
                icon: Icons.workspace_premium_outlined,
                destructive: true,
              );
              if (!confirmed || !context.mounted) return;
              settings.cancelTrial();
              Navigator.of(context).maybePop();
            },
            child: SizedBox(
              height: 44,
              child: Center(
                child: Text(
                  s.planCancelTrial,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textDanger,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.strings,
    required this.colors,
    required this.annual,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final bool annual;

  @override
  Widget build(BuildContext context) {
    final Color onCard = AppSemanticColors.light.textOnContrast;
    return Container(
      height: 158,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        color: AppSettingsColors.inkCardOf(context),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const ProGlyph(size: 20, radius: 5),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  strings.proPlanName,
                  style: AppTextStyles.headingH5.copyWith(color: onCard),
                ),
              ),
              Text(
                strings.planTrial,
                style: AppTextStyles.bodySmallRegular.copyWith(color: onCard),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  annual ? strings.planPriceYear : strings.planPriceMonth,
                  style: AppTextStyles.numberLarge.copyWith(color: onCard),
                ),
                const SizedBox(width: 6),
                Text(
                  annual ? strings.planPerYear : strings.planPerMonthAfter,
                  style: AppTextStyles.bodyMediumRegular.copyWith(
                    color: onCard,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  strings.planTrialEnds,
                  style: AppTextStyles.bodySmallRegular.copyWith(color: onCard),
                ),
                // 设计稿：左文案 x=38、右文案右缘 x=364，中间留 178。
                const SizedBox(width: 178),
                Text(
                  strings.planDaysLeft,
                  style: AppTextStyles.bodySmallMedium.copyWith(color: onCard),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: LinearProgressIndicator(
              value: 0.45,
              minHeight: 4,
              backgroundColor: AppOverlay.white20,
              color: onCard,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.note,
    required this.colors,
  });

  final String label;
  final String value;
  final String note;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) => Expanded(
    child: SizedBox(
      height: 104,
      child: SettingsCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.numberMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
            const Spacer(),
            Text(
              note,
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
  );
}
