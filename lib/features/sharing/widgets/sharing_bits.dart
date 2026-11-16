import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// J01 / J02 右侧的角色胶囊（Editor / Viewer）。
class SharingRolePill extends StatelessWidget {
  const SharingRolePill({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 28,
          padding: const EdgeInsets.only(left: 12, right: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(color: c.borderDefault),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                style: AppTextStyles.labelSmall.copyWith(color: c.textPrimary),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 14,
                color: c.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 角色 / 链接权限共用的小抽屉：单选一行，点中即返回。
class SharingOption<T> {
  const SharingOption({required this.value, required this.label});

  final T value;
  final String label;
}

class SharingOptionSheet<T> extends StatelessWidget {
  const SharingOptionSheet({
    super.key,
    required this.title,
    required this.options,
    required this.value,
  });

  final String title;
  final List<SharingOption<T>> options;
  final T value;

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required List<SharingOption<T>> options,
    required T value,
  }) => AnchorSheet.show<T>(
    context,
    height: 320,
    child: SharingOptionSheet<T>(title: title, options: options, value: value),
  );

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: <Widget>[
        Text(
          title,
          style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: 12),
        for (int i = 0; i < options.length; i++)
          GestureDetector(
            key: Key('sharing_option_$i'),
            onTap: () => Navigator.of(context).pop(options[i].value),
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              height: 52,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      options[i].label,
                      style: AppTextStyles.bodyLargeRegular.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  if (options[i].value == value)
                    Icon(Icons.check, size: 20, color: c.textPrimary),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Slack 的四色方块标记（没有品牌图片资源，用最小图形近似）。
class SlackMark extends StatelessWidget {
  const SlackMark({super.key, this.size = 18});

  final double size;

  @override
  Widget build(BuildContext context) {
    final double cell = (size - 2) / 2;
    Widget square(Color color) => Container(
      width: cell,
      height: cell,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(cell * 0.28),
      ),
    );
    return SizedBox(
      width: size,
      height: size,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              square(const Color(0xFF36C5F0)),
              square(const Color(0xFF2EB67D)),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              square(const Color(0xFFE01E5A)),
              square(const Color(0xFFECB22E)),
            ],
          ),
        ],
      ),
    );
  }
}
