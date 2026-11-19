import 'package:anchor_app/widgets/anchor_sheet.dart';
import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/login_provider.dart';

enum OAuthAccountChoice { bind, register }

/// 第三方授权成功但系统里没有对应身份时的选择：绑定已有账号或注册新账号。
Future<OAuthAccountChoice?> showOAuthAccountSheet(
  BuildContext context, {
  required LoginProvider provider,
}) {
  return AnchorSheet.showAdaptive<OAuthAccountChoice>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (BuildContext context) => _OAuthAccountSheet(provider: provider),
  );
}

class _OAuthAccountSheet extends StatelessWidget {
  const _OAuthAccountSheet({required this.provider});

  final LoginProvider provider;

  Key get _bindKey => Key('${provider.name}_choice_bind');
  Key get _registerKey => Key('${provider.name}_choice_register');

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
              s.oauthAccountRequiredTitle(provider),
              style: AppTextStyles.headingH2.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              s.oauthAccountRequiredBody,
              style: AppTextStyles.bodyMediumRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            _SheetButton(
              key: _bindKey,
              label: s.oauthBindExisting,
              primary: true,
              onTap: () => Navigator.of(context).pop(OAuthAccountChoice.bind),
            ),
            const SizedBox(height: 12),
            _SheetButton(
              key: _registerKey,
              label: s.oauthRegisterNew,
              primary: false,
              onTap: () =>
                  Navigator.of(context).pop(OAuthAccountChoice.register),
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
