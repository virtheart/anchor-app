import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/widgets/anchor_capture_button.dart';
import 'package:anchor_app/widgets/anchor_tab_item.dart';
import 'package:anchor_app/widgets/anchor_tab_layout.dart';
import 'package:anchor_app/widgets/anchor_tab_spec.dart';

/// Anchor Tab Bar：深色胶囊 + N 个 Tab + 分割线 + Capture 按钮。
///
/// 只负责「怎么排、怎么动」，不关心有哪些页面 —— Tab 由 [tabs] 传进来，
/// 选中态由外部持有（[index] / [onSelect]），换一套 Tab 就能复用。
///
/// 白底药丸是整条导航共享的一枚（不是每个 Tab 自己画一个），切 Tab 时用
/// [SpringSimulation] 把它从旧激活项弹性平移到新激活项：略微越过目标再回弹。
/// 药丸位置、各槽位让位、容器变宽共用同一条动画进度，所以不会各跑各的。
/// 设计稿：组件集 node 2006:4320（Active=Today / Inbox / Calendar / Habits）。
class AnchorTabBar extends StatefulWidget {
  const AnchorTabBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onSelect,
    required this.onCapture,
    required this.captureLabel,
    this.onLongPress,
  });

  static const Key captureKey = Key('anchor_capture');

  /// 深色胶囊容器，测试用它读 Light / Dark 两态的容器色。
  static const Key barKey = Key('anchor_tab_bar_container');

  /// 共享白药丸，测试用它量动画中间态的位置。
  static const Key pillKey = Key('anchor_active_pill');

  final List<AnchorTabSpec> tabs;
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onCapture;
  final String captureLabel;

  /// 长按某个 Tab（开发预览入口），正常产品交互不使用。
  final ValueChanged<int>? onLongPress;

  @override
  State<AnchorTabBar> createState() => _AnchorTabBarState();
}

class _AnchorTabBarState extends State<AnchorTabBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  /// 上一次同步时的配置，用来区分「只是换了选中项」和「换了一套 Tab / 语言」。
  List<AnchorTabSpec> _specs = const <AnchorTabSpec>[];
  List<double> _labelWidths = const <double>[];
  int _index = 0;

  /// 动画的起点与目标几何快照；两者相等表示静止。
  AnchorTabLayout? _from;
  AnchorTabLayout? _to;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      lowerBound: AppTabBarMotion.progressLowerBound,
      upperBound: AppTabBarMotion.progressUpperBound,
      value: 1,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(AnchorTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 用 TextPainter 量出每个标题的宽度（含语言与系统字号设置）。
  /// 有了它才能在一次 build 里定位所有元素，不需要 GlobalKey 或 postFrame 回调。
  List<double> _measureLabels() {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextDirection direction = Directionality.of(context);
    return <double>[
      for (final AnchorTabSpec spec in widget.tabs)
        _measureOne(spec.label, scaler, direction),
    ];
  }

  double _measureOne(String label, TextScaler scaler, TextDirection direction) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: label, style: AppTextStyles.labelMedium),
      textDirection: direction,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }

  /// 计算目标布局，并决定是直接落位还是从当前几何继续一段弹簧动画。
  void _sync() {
    final List<AnchorTabSpec> specs = List<AnchorTabSpec>.of(widget.tabs);
    final List<double> widths = _measureLabels();
    final AnchorTabLayout target = AnchorTabLayout.compute(
      widths,
      widget.index,
    );

    final bool specsChanged = !_sameSpecs(specs, _specs);
    final bool widthsChanged = !_sameWidths(widths, _labelWidths);
    final bool indexChanged = _index != widget.index;
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final AnchorTabLayout? previousTo = _to;
    _specs = specs;
    _labelWidths = widths;
    _index = widget.index;

    // 首次布局、换了 Tab 配置、语言/字号变化、系统关闭动效：直接落到目标。
    // 这些属于配置变更，不该让药丸从旧坐标飞过来。
    if (previousTo == null || specsChanged || widthsChanged || reduceMotion) {
      _controller.stop();
      _from = target;
      _to = target;
      _controller.value = 1;
      return;
    }
    if (!indexChanged) {
      // 父级只是重建，进度保持不变。
      _to = target;
      return;
    }

    // 从「当前这一帧的几何」继续，连点其它 Tab 也不会跳回起点。
    final AnchorTabLayout current = _from!.lerpTo(
      previousTo,
      _controller.value,
    );
    _controller.stop();
    _from = current.copyWith(index: previousTo.index);
    _to = target;
    _controller.value = 0;
    _controller.animateWith(
      SpringSimulation(
        AppTabBarMotion.selectionSpring,
        0,
        1,
        0,
        // 结束时精确落在 1，保证最终尺寸和设计稿逐像素一致。
        snapToEnd: true,
      ),
    );
  }

  static bool _sameSpecs(List<AnchorTabSpec> a, List<AnchorTabSpec> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _sameWidths(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > 0.01) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? _) {
        // value 可能 >1（回弹），几何用它做线性外插；淡入淡出只取 0..1。
        final double value = _controller.value;
        return _buildBar(
          _from!.lerpTo(_to!, value),
          value.clamp(0.0, 1.0),
          AppTabBarColors.containerOf(context),
        );
      },
    );
  }

  /// [container] 由 build 传入，确保取的是当前子树里的 Theme 亮度。
  /// 除容器外全部用固定的反色 token，见 [AppTabBarColors]。
  Widget _buildBar(AnchorTabLayout layout, double progress, Color container) {
    final int fromIndex = _from!.index;
    final int toIndex = _to!.index;

    double activationFor(int i) {
      if (fromIndex == toIndex) return i == toIndex ? 1.0 : 0.0;
      if (i == fromIndex) return 1 - progress;
      if (i == toIndex) return progress;
      return 0;
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.center,
      child: Container(
        key: AnchorTabBar.barKey,
        width: layout.barWidth,
        height: AppTabBarMetrics.height,
        decoration: BoxDecoration(
          color: container,
          borderRadius: BorderRadius.circular(AppTabBarMetrics.radius),
          boxShadow: AppTabBarMetrics.shadows,
        ),
        child: Stack(
          children: <Widget>[
            // 1. 共享白药丸：唯一会弹性平移的一层。
            Positioned(
              left: layout.pillLeft,
              top: AppTabBarMetrics.padding,
              width: layout.pillWidth,
              height: AppTabBarMetrics.itemSize,
              child: DecoratedBox(
                key: AnchorTabBar.pillKey,
                decoration: BoxDecoration(
                  color: AppTabBarColors.pill,
                  borderRadius: BorderRadius.circular(
                    AppTabBarMetrics.itemRadius,
                  ),
                ),
              ),
            ),
            // 2. 各 Tab 内容（图标 + 文案），槽位随动画展开/收起。
            for (int i = 0; i < widget.tabs.length; i++)
              Positioned(
                left: layout.tabLefts[i],
                top: AppTabBarMetrics.padding,
                width: layout.tabWidths[i],
                height: AppTabBarMetrics.itemSize,
                child: AnchorTabItem(
                  key: AnchorTabItem.keyFor(i),
                  spec: widget.tabs[i],
                  selected: i == widget.index,
                  activation: activationFor(i),
                  onTap: () => widget.onSelect(i),
                  onLongPress: widget.onLongPress == null
                      ? null
                      : () => widget.onLongPress!(i),
                ),
              ),
            // 3. Tab 区和 Capture 之间的 1 × 28 竖线。
            Positioned(
              left: layout.dividerLeft,
              top:
                  (AppTabBarMetrics.height - AppTabBarMetrics.dividerHeight) /
                  2,
              width: AppTabBarMetrics.dividerWidth,
              height: AppTabBarMetrics.dividerHeight,
              child: const _TabDivider(),
            ),
            // 4. 白色圆角 + 号。
            Positioned(
              left: layout.captureLeft,
              top: AppTabBarMetrics.padding,
              width: AppTabBarMetrics.itemSize,
              height: AppTabBarMetrics.itemSize,
              child: AnchorCaptureButton(
                key: AnchorTabBar.captureKey,
                onTap: widget.onCapture,
                label: widget.captureLabel,
              ),
            ),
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
      color: AppTabBarColors.onContainer,
    );
  }
}
