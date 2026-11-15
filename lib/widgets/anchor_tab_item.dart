import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/widgets/anchor_tab_spec.dart';

/// 底部导航的单个 Tab 槽位内容：图标 + 文案。
///
/// 白底药丸不在这一层画 —— 整条导航只共享一枚药丸，由 [AnchorTabBar] 统一
/// 定位并做弹簧平移。这里只按 [activation]（0 = 未激活，1 = 激活）把描边图标
/// 交叉淡入成实心图标、把文案淡入；父级给出的槽位宽度会同步展开，
/// 超出的文字被 [ClipRect] 裁掉，于是文字是「随胶囊展开被挤出来」而不是突然出现。
///
/// [activation] 允许动画中间态，所以组件本身仍然是无状态、可复用的纯展示层。
class AnchorTabItem extends StatelessWidget {
  const AnchorTabItem({
    super.key,
    required this.spec,
    required this.selected,
    required this.activation,
    required this.onTap,
    this.onLongPress,
  });

  static Key keyFor(int index) => Key('anchor_tab_$index');

  final AnchorTabSpec spec;

  /// 目标选中态（给 Semantics 与调用方读，动画期间就已经是新值）。
  final bool selected;

  /// 当前激活程度，动画中通常介于 0 与 1 之间。
  final double activation;

  final VoidCallback onTap;

  /// 隐藏的开发预览入口（长按 Today）；为空时长按不产生任何行为。
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final double a = activation.clamp(0.0, 1.0);
    const double iconInset = (AppTabBarMetrics.itemSize - AppTabBarMetrics.iconSize) / 2;
    const double iconTop = iconInset;
    // AppTextStyles.labelMedium：14 号字 / 20 行高。
    const double labelTop = (AppTabBarMetrics.itemSize - 20) / 2;
    final double iconLeft =
        iconInset + (AppTabBarMetrics.activeLeft - iconInset) * a;
    final double labelLeft = AppTabBarMetrics.activeLeft +
        AppTabBarMetrics.iconSize +
        AppTabBarMetrics.activeGap;

    Widget icon(String asset, Color color, double opacity) => Positioned(
          left: iconLeft,
          top: iconTop,
          width: AppTabBarMetrics.iconSize,
          height: AppTabBarMetrics.iconSize,
          child: Opacity(
            opacity: opacity,
            child: Image.asset(
              asset,
              width: AppTabBarMetrics.iconSize,
              height: AppTabBarMetrics.iconSize,
              color: color,
              colorBlendMode: BlendMode.srcIn,
              excludeFromSemantics: true,
            ),
          ),
        );

    return Semantics(
      button: true,
      selected: selected,
      label: spec.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: SizedBox.expand(
          child: ClipRect(
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: <Widget>[
                icon(
                  spec.icon,
                  AppTabBarColors.onContainer,
                  AppTabBarMetrics.inactiveOpacity * (1 - a),
                ),
                icon(spec.activeIcon, AppTabBarColors.content, a),
                if (a > 0)
                  Positioned(
                    left: labelLeft,
                    top: labelTop,
                    child: Opacity(
                      opacity: a,
                      child: Text(
                        spec.label,
                        maxLines: 1,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: AppTabBarColors.content,
                        ),
                      ),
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
