import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

enum AlipayAccountChoice { bind, register }

/// 支付宝授权成功但系统里没有对应身份时的选择：绑定已有账号或注册新账号。
Future<AlipayAccountChoice?> showAlipayAccountSheet(BuildContext context) {
  return showModalBottomSheet<AlipayAccountChoice>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (BuildContext context) => const _AlipayAccountSheet(),
  );
}

class _AlipayAccountSheet extends StatelessWidget {
  const _AlipayAccountSheet();

  static const Key bindKey = Key('alipay_choice_bind');
  static const Key registerKey = Key('alipay_choice_register');

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: c.borderDefault,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              s.alipayAccountRequiredTitle,
              style: AppTextStyles.headingH2.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              s.alipayAccountRequiredBody,
              style: AppTextStyles.bodyMediumRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            _SheetButton(
              key: bindKey,
              label: s.alipayBindExisting,
              primary: true,
              onTap: () =>
                  Navigator.of(context).pop(AlipayAccountChoice.bind),
            ),
            const SizedBox(height: 12),
            _SheetButton(
              key: registerKey,
              label: s.alipayRegisterNew,
              primary: false,
              onTap: () =>
                  Navigator.of(context).pop(AlipayAccountChoice.register),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({
    super.key,
    required this.label,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Color foreground = primary ? c.textOnPrimary : c.textPrimary;

    return Material(
      color: primary ? c.bgPrimary : c.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.full),
        onTap: onTap,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: primary
              ? null
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(color: c.borderDefault),
                ),
          child: Text(
            label,
            style: AppTextStyles.labelLarge.copyWith(color: foreground),
          ),
        ),
      ),
    );
  }
}
