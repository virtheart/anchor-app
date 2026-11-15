import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// A05/A07 与 A08–A11 共用的顶栏：左上角两行流程名，右上角由页面传入
/// 关闭按钮（认证）或 Skip（引导）。
class FlowTopBar extends StatelessWidget {
  const FlowTopBar({
    super.key,
    required this.label,
    required this.trailing,
  });

  final String label;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.bodyMediumMedium
                .copyWith(color: AppSemanticColors.of(context).textTertiary),
          ),
        ),
        trailing,
      ],
    );
  }
}
