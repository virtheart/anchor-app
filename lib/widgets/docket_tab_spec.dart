/// 一个底部导航 Tab 的描述：文案 + 两套图标。
///
/// 图标资源都是单色透明 PNG，运行时用 `BlendMode.srcIn` 按前景色着色，
/// 所以 [icon] 和 [activeIcon] 只需要区分**图形**（描边 / 实心），不用管颜色。
class DocketTabSpec {
  const DocketTabSpec({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  /// 激活态胶囊里显示的文字；未激活时只有图标。
  final String label;

  /// 未激活态图标（描边版本）。
  final String icon;

  /// 激活态图标（实心版本）。
  final String activeIcon;
}
