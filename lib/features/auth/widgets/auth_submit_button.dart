import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// 认证输入框右端的 40×40 深色提交箭头（A05 邮箱 / A06 密码共用）。
class AuthSubmitButton extends StatelessWidget {
  const AuthSubmitButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(AppOnboardingMetrics.submitRadius),
        child: InkWell(
          borderRadius:
              BorderRadius.circular(AppOnboardingMetrics.submitRadius),
          onTap: onTap,
          child: SizedBox(
            width: AppOnboardingMetrics.submitSize,
            height: AppOnboardingMetrics.submitSize,
            child: Icon(Icons.arrow_forward, size: 20, color: c.textOnPrimary),
          ),
        ),
      ),
    );
  }
}
