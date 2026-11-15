import 'package:flutter/foundation.dart';

import 'package:anchor_app/core/app_theme.dart';

/// 「某个 Tab 处于激活态」时，整条导航栏的几何快照。
///
/// 设计稿（node 2006:4320）里四个变体的差异不只是白药丸的位置，还有：
/// 激活项展开后把后面的 Tab 依次向右挤开、整条胶囊随之变宽
/// （Today 338 / Inbox 334 / Calendar 357 / Habits 340）。
/// 把这些尺寸一次性算出来，再对两个快照做线性插值，药丸平移、让位、
/// 容器变宽就能共用同一条动画进度，不会各自跑各自的曲线。
@immutable
class AnchorTabLayout {
  const AnchorTabLayout({
    required this.index,
    required this.tabLefts,
    required this.tabWidths,
    required this.pillLeft,
    required this.pillWidth,
    required this.dividerLeft,
    required this.captureLeft,
    required this.barWidth,
  });

  /// 按设计稿尺寸算出 [index] 激活时的完整布局。
  ///
  /// [labelWidths] 由调用方用 `TextPainter` 量好传进来（要考虑语言与
  /// textScaler），这样一次 build 就能定位所有元素，不需要 GlobalKey 或
  /// postFrame 回调再测一次。
  factory AnchorTabLayout.compute(List<double> labelWidths, int index) {
    assert(labelWidths.isNotEmpty, 'Tab Bar 至少需要一个 Tab');
    assert(index >= 0 && index < labelWidths.length, '激活下标越界');

    final int count = labelWidths.length;
    final List<double> lefts = List<double>.filled(count, 0);
    final List<double> widths = List<double>.filled(count, 0);

    // 序列：N 个 Tab → 竖线 → Capture，相邻子项之间统一 6 间距。
    double x = AppTabBarMetrics.padding;
    for (int i = 0; i < count; i++) {
      widths[i] = i == index
          ? AppTabBarMetrics.activeLeft +
              AppTabBarMetrics.iconSize +
              AppTabBarMetrics.activeGap +
              labelWidths[i] +
              AppTabBarMetrics.activeRight
          : AppTabBarMetrics.itemSize;
      lefts[i] = x;
      x += widths[i] + AppTabBarMetrics.gap;
    }
    final double dividerLeft = x;
    x += AppTabBarMetrics.dividerWidth + AppTabBarMetrics.gap;
    final double captureLeft = x;
    x += AppTabBarMetrics.itemSize;

    // 白药丸严格贴合激活项的槽位；但它是独立字段，动画时才能从「旧激活项」
    // 平移到「新激活项」，而不是跟着新槽位一起从收起态长出来。
    return AnchorTabLayout(
      index: index,
      tabLefts: lefts,
      tabWidths: widths,
      pillLeft: lefts[index],
      pillWidth: widths[index],
      dividerLeft: dividerLeft,
      captureLeft: captureLeft,
      barWidth: x + AppTabBarMetrics.padding,
    );
  }

  /// 当前激活下标。
  final int index;

  /// 每个 Tab 槽位相对胶囊左边缘的 x 与宽度。
  final List<double> tabLefts;
  final List<double> tabWidths;

  /// 共享白药丸的位置与宽度。
  final double pillLeft;
  final double pillWidth;

  final double dividerLeft;
  final double captureLeft;

  /// 整条深色胶囊的宽度（含左右各 8 内边距）。
  final double barWidth;

  AnchorTabLayout copyWith({int? index}) => AnchorTabLayout(
        index: index ?? this.index,
        tabLefts: tabLefts,
        tabWidths: tabWidths,
        pillLeft: pillLeft,
        pillWidth: pillWidth,
        dividerLeft: dividerLeft,
        captureLeft: captureLeft,
        barWidth: barWidth,
      );

  /// 两个布局之间插值。[t] 允许 >1（弹簧回弹）或 <0，按线性外插处理。
  ///
  /// Tab 数量变化属于配置变更，不走动画，直接落到目标布局。
  AnchorTabLayout lerpTo(AnchorTabLayout b, double t) {
    if (tabLefts.length != b.tabLefts.length) return b;
    double mix(double a, double c) => a + (c - a) * t;
    return AnchorTabLayout(
      index: b.index,
      tabLefts: <double>[
        for (int i = 0; i < tabLefts.length; i++) mix(tabLefts[i], b.tabLefts[i]),
      ],
      tabWidths: <double>[
        for (int i = 0; i < tabWidths.length; i++)
          mix(tabWidths[i], b.tabWidths[i]),
      ],
      pillLeft: mix(pillLeft, b.pillLeft),
      pillWidth: mix(pillWidth, b.pillWidth),
      dividerLeft: mix(dividerLeft, b.dividerLeft),
      captureLeft: mix(captureLeft, b.captureLeft),
      barWidth: mix(barWidth, b.barWidth),
    );
  }
}
