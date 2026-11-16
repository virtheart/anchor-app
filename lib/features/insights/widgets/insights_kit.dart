import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// I · Insights 三页共用的外壳：52 高顶栏 + 20 边距 + 可滚动内容。
///
/// 与 L 分区的 SettingsPageScaffold 结构一致，但这里不依赖 profile 目录：
/// 洞察页只有顶栏和内容两层，没有底部固定动作。
class InsightsPageScaffold extends StatelessWidget {
  const InsightsPageScaffold({
    super.key,
    required this.title,
    required this.children,
    this.trailing = const <Widget>[],
  });

  final String title;
  final List<Widget> children;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double top = systemTop > 0 ? systemTop + 8 : 70;
    final double bottom = 24 + MediaQuery.viewPaddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(context),
      child: Scaffold(
        backgroundColor: c.bgCanvas,
        body: ListView(
          padding: EdgeInsets.fromLTRB(20, top, 20, bottom),
          children: <Widget>[
            AnchorPageTopBar(title: title, trailing: trailing),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// 40×40 白色圆钮（设计稿的返回 / 分享 / 日历 / 搜索）。
/// [onTap] 为 null 时按禁用态降到 35% 不透明度，语义里也标成不可用。
class InsightsCircleButton extends StatelessWidget {
  const InsightsCircleButton({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Opacity(
          opacity: onTap == null ? 0.35 : 1,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.bgSurface,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: c.textPrimary),
          ),
        ),
      ),
    );
  }
}
