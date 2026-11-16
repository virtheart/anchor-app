import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// A05 / A07 / A06 共用的右上角关闭按钮：36×36、bgSubtle、圆角 18。
class AuthCloseButton extends StatelessWidget {
  const AuthCloseButton({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Semantics(
      button: true,
      label: label,
      child: Material(
        key: const Key('auth_close'),
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppOnboardingMetrics.closeRadius),
        child: InkWell(
          borderRadius:
              BorderRadius.circular(AppOnboardingMetrics.closeRadius),
          onTap: () => Navigator.of(context).maybePop(),
          child: SizedBox(
            width: AppOnboardingMetrics.closeSize,
            height: AppOnboardingMetrics.closeSize,
            child: Icon(Icons.close, size: 18, color: c.textSecondary),
          ),
        ),
      ),
    );
  }
}
