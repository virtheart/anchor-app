import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/widgets/docket_capture_button.dart';
import 'package:anchor_app/widgets/docket_tab_item.dart';
import 'package:anchor_app/widgets/docket_tab_spec.dart';

/// Docket Tab Bar：深色胶囊 + N 个 Tab + 分割线 + Capture 按钮。
///
/// 只负责「怎么排」，不关心有哪些页面 —— Tab 由 [tabs] 传进来，
/// 选中态由外部持有（[index] / [onSelect]），换一套 Tab 就能复用。
/// 设计稿：组件集 node 2006:4320（Active=Today / Inbox / Calendar / Habits）。
class DocketTabBar extends StatelessWidget {
  const DocketTabBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onSelect,
    required this.onCapture,
    required this.captureLabel,
  });

  static const Key captureKey = Key('docket_capture');

  final List<DocketTabSpec> tabs;
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onCapture;
  final String captureLabel;

  @override
  Widget build(BuildContext context) {
    const AppSemanticColors c = AppSemanticColors.light;

    // Tab、分割线、Capture 之间统一 6 间距，所以当成一条子项序列铺开。
    final List<Widget> items = <Widget>[
      for (int i = 0; i < tabs.length; i++)
        DocketTabItem(
          key: DocketTabItem.keyFor(i),
          spec: tabs[i],
          selected: i == index,
          onTap: () => onSelect(i),
        ),
      const _TabDivider(),
      DocketCaptureButton(
        key: captureKey,
        onTap: onCapture,
        label: captureLabel,
      ),
    ];

    return Container(
      height: AppTabBarMetrics.height,
      padding: const EdgeInsets.all(AppTabBarMetrics.padding),
      decoration: BoxDecoration(
        color: c.bgContrast,
        borderRadius: BorderRadius.circular(AppTabBarMetrics.radius),
        boxShadow: AppTabBarMetrics.shadows,
      ),
      // scaleDown：设计稿是按 402 宽排的 338/357 胶囊。窄屏（或文案更长的语言）
      // 放不下时整条等比缩小，而不是让 Row 溢出；正常宽度下比例为 1，尺寸不变。
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (int i = 0; i < items.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: AppTabBarMetrics.gap),
              items[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Tab 区和 Capture 之间的 1 × 28 白色竖线。
class _TabDivider extends StatelessWidget {
  const _TabDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppTabBarMetrics.dividerWidth,
      height: AppTabBarMetrics.dividerHeight,
      color: AppSemanticColors.light.textOnContrast,
    );
  }
}
