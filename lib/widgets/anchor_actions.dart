import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// 设计稿通用胶囊按钮：56 高、圆角 full、实心 bg/primary 或描边。
///
/// 深色下 `bgPrimary` 自动变白、`textOnPrimary` 自动变深，与 B03 / B05 /
/// B07 / B08 的 Dark 版一致；`destructive` 时取 B04 Delete 的红。
class AnchorActionButton extends StatelessWidget {
  const AnchorActionButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.outlined = false,
    this.destructive = false,
    this.height = 56,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool outlined;
  final bool destructive;
  final double height;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Color background = destructive
        ? c.bgDanger
        : (outlined ? c.bgSurface : c.bgPrimary);
    final Color foreground = destructive
        ? AppSemanticColors.light.textOnContrast
        : (outlined ? c.textPrimary : c.textOnPrimary);

    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: outlined ? Border.all(color: c.borderStrong) : null,
          ),
          alignment: Alignment.center,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: 20, color: foreground),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    maxLines: 1,
                    style: AppTextStyles.headingH5.copyWith(color: foreground),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 纯文字次按钮（B07 的 `Plan tomorrow`）。40 高，无底色。
class AnchorTextAction extends StatelessWidget {
  const AnchorTextAction({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            child: Text(
              label,
              style: AppTextStyles.bodyMediumMedium.copyWith(
                color: AppSemanticColors.of(context).textPrimary,
              ),
            ),
          ),
        ),
      );
}

/// B08 顶部 3 段进度条（node 2010:1059 的 Steps：362×4，段间距 8）。
class FlowStepBar extends StatelessWidget {
  const FlowStepBar({
    super.key,
    required this.total,
    required this.current,
  });

  final int total;
  final int current;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Row(
      children: <Widget>[
        for (int i = 0; i < total; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i <= current ? c.bgPrimary : c.bgMuted,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// B05 的 Move to 选项 chip（选中 = 实心、未选中 = 描边）。
class AnchorChoiceChip extends StatelessWidget {
  const AnchorChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Color background = selected ? c.bgPrimary : c.bgSurface;
    final Color foreground = selected ? c.textOnPrimary : c.textPrimary;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: selected ? null : Border.all(color: c.borderStrong),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 16, color: foreground),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: AppTextStyles.bodySmallMedium.copyWith(
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
