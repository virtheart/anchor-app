import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// A08–A10 底部 Continue 与 A11 的「开启通知 / 以后再说」共用的胶囊按钮。
/// filled=false 时是纯文字按钮（A11 的 Maybe later）。
class SetupButton extends StatelessWidget {
  const SetupButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.filled = true,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final TextStyle style = (filled
            ? AppTextStyles.headingH5
            : AppTextStyles.bodyMediumMedium)
        .copyWith(color: filled ? c.textOnPrimary : c.textPrimary);

    return Material(
      color: filled ? c.bgPrimary : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.full),
        onTap: onTap,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: 20, color: style.color),
                  const SizedBox(width: 8),
                ],
                // 文案较长时（如 Turn on notifications）收窄而不是溢出。
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
