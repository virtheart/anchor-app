import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// 页面占位：主页面四个 Tab 的真实设计还没做，先统一显示一行灰字。
///
/// 等某一页开始实现时，把该页的 [PagePlaceholder] 换成真实内容即可，
/// 其它页面不受影响。
class PagePlaceholder extends StatelessWidget {
  const PagePlaceholder({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTextStyles.headingH2.copyWith(
          color: AppSemanticColors.of(context).textTertiary,
        ),
      ),
    );
  }
}
