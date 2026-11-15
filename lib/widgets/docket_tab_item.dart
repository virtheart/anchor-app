import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/widgets/docket_tab_spec.dart';

/// 底部导航的单个 Tab。
///
/// 激活态是白底胶囊（图标 + 文案），未激活态只有一枚 72% 白图标；
/// 两种形态高度都是 48，宽度由内容决定 —— 胶囊靠 [Row] 的 min 主轴自然撑开，
/// 和设计稿里 Today 98 / Inbox 95 / Calendar 118 / Habits 101 的差异一致。
class DocketTabItem extends StatelessWidget {
  const DocketTabItem({
    super.key,
    required this.spec,
    required this.selected,
    required this.onTap,
  });

  static Key keyFor(int index) => Key('docket_tab_$index');

  final DocketTabSpec spec;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const AppSemanticColors c = AppSemanticColors.light;
    final Widget icon = Image.asset(
      selected ? spec.activeIcon : spec.icon,
      width: AppTabBarMetrics.iconSize,
      height: AppTabBarMetrics.iconSize,
      color: selected ? c.textPrimary : c.textOnContrast,
      colorBlendMode: BlendMode.srcIn,
      semanticLabel: spec.label,
    );

    return Semantics(
      button: true,
      selected: selected,
      label: spec.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: selected
            ? Container(
                height: AppTabBarMetrics.itemSize,
                padding: const EdgeInsets.only(
                  left: AppTabBarMetrics.activeLeft,
                  right: AppTabBarMetrics.activeRight,
                ),
                decoration: BoxDecoration(
                  color: c.bgSurface,
                  borderRadius: BorderRadius.circular(
                    AppTabBarMetrics.itemRadius,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    icon,
                    const SizedBox(width: AppTabBarMetrics.activeGap),
                    Text(
                      spec.label,
                      maxLines: 1,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ],
                ),
              )
            : SizedBox(
                width: AppTabBarMetrics.itemSize,
                height: AppTabBarMetrics.itemSize,
                child: Center(
                  child: Opacity(
                    opacity: AppTabBarMetrics.inactiveOpacity,
                    child: icon,
                  ),
                ),
              ),
      ),
    );
  }
}
