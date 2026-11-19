import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/widgets/anchor_tab_spec.dart';

/// 桌面端左侧导航：移动端底部深色胶囊 Tab Bar 的竖向版本。
///
/// 配色、圆角、白色激活药丸、分割线、Capture 按钮都沿用 [AppTabBarColors] /
/// [AppTabBarMetrics]，只是排列方向由横变竖；Tab 仍然来自同一份 [AnchorTabSpec]。
class DesktopNavRail extends StatelessWidget {
  const DesktopNavRail({
    super.key,
    required this.tabs,
    required this.index,
    required this.onSelect,
    required this.onCapture,
    required this.captureLabel,
    this.width = 176,
  });

  final List<AnchorTabSpec> tabs;
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onCapture;
  final String captureLabel;

  /// 胶囊本体宽度（不含外边距）。
  final double width;

  @override
  Widget build(BuildContext context) {
    // 无边框窗口下内容顶到窗口边缘，胶囊要给交通灯让位。
    final double topInset = MediaQuery.paddingOf(context).top;
    const double margin = 16;

    return Padding(
      padding: EdgeInsets.fromLTRB(margin, topInset + margin, 0, margin),
      child: Container(
        width: width,
        padding: const EdgeInsets.all(AppTabBarMetrics.padding),
        decoration: BoxDecoration(
          color: AppTabBarColors.containerOf(context),
          borderRadius: BorderRadius.circular(28),
          boxShadow: AppTabBarMetrics.shadows,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
              child: Row(
                children: <Widget>[
                  Image.asset(
                    'assets/images/anchor_symbol.png',
                    width: 22,
                    height: 22,
                    color: AppTabBarColors.onContainer,
                    colorBlendMode: BlendMode.srcIn,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'HostBox',
                    style: AppTextStyles.headingH5.copyWith(
                      color: AppTabBarColors.onContainer,
                    ),
                  ),
                ],
              ),
            ),
            for (int i = 0; i < tabs.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTabBarMetrics.gap),
                child: _NavRailItem(
                  spec: tabs[i],
                  selected: i == index,
                  onTap: () => onSelect(i),
                ),
              ),
            const Spacer(),
            Center(
              child: Container(
                width: AppTabBarMetrics.dividerHeight,
                height: AppTabBarMetrics.dividerWidth,
                margin: const EdgeInsets.symmetric(vertical: 10),
                color: AppTabBarColors.onContainer,
              ),
            ),
            _CaptureButton(label: captureLabel, onTap: onCapture),
          ],
        ),
      ),
    );
  }
}

/// 单个导航项：激活态是白色药丸 + 实心图标 + 文案，未激活只是半透明描边图标 + 文案。
class _NavRailItem extends StatelessWidget {
  const _NavRailItem({
    required this.spec,
    required this.selected,
    required this.onTap,
  });

  final AnchorTabSpec spec;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color foreground = selected
        ? AppTabBarColors.content
        : AppTabBarColors.onContainer.withValues(
            alpha: AppTabBarMetrics.inactiveOpacity,
          );

    return Semantics(
      button: true,
      selected: selected,
      label: spec.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          height: AppTabBarMetrics.itemSize,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTabBarMetrics.activeLeft,
          ),
          decoration: BoxDecoration(
            color: selected ? AppTabBarColors.pill : Colors.transparent,
            borderRadius: BorderRadius.circular(AppTabBarMetrics.itemRadius),
          ),
          child: Row(
            children: <Widget>[
              Image.asset(
                selected ? spec.activeIcon : spec.icon,
                width: AppTabBarMetrics.iconSize,
                height: AppTabBarMetrics.iconSize,
                color: foreground,
                colorBlendMode: BlendMode.srcIn,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: AppTabBarMetrics.activeGap + 4),
              Expanded(
                child: Text(
                  spec.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 底部 Capture 按钮：白色圆角底 + 加号 + 文案（对应移动端最右侧的 + 按钮）。
class _CaptureButton extends StatelessWidget {
  const _CaptureButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: AppTabBarMetrics.itemSize,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTabBarMetrics.activeLeft,
          ),
          decoration: BoxDecoration(
            color: AppTabBarColors.pill,
            borderRadius: BorderRadius.circular(AppTabBarMetrics.itemRadius),
          ),
          child: Row(
            children: <Widget>[
              Image.asset(
                'assets/icons/nav/plus.png',
                width: AppTabBarMetrics.captureIconSize,
                height: AppTabBarMetrics.captureIconSize,
                color: AppTabBarColors.content,
                colorBlendMode: BlendMode.srcIn,
              ),
              const SizedBox(width: AppTabBarMetrics.activeGap + 2),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppTabBarColors.content,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
