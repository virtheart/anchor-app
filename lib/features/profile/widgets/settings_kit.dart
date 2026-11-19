import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/desktop_layout.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// L · Profile, Settings & Pro 的共用组件层（node 2008:13 / 2044:14273）。
///
/// 8 张稿共用同一套规格：402×874、20 边距、362 宽白色卡片（radius 16）、
/// 32×32 描边图标块 + 14 间距、分组标题 12px 大写、行高 54 / 62 / 64、
/// 行间 1px 分割线。抽出来是为了换文案或换主题时只改一处。
///
/// 深色稿的取样结论：普通卡片 = dark/bg-surface #1D1E24；原本 ink 的大卡
/// （L01 Pro 横幅、L06 年付卡、L08 方案卡）= surface/inverse #2D2E36。
/// 见 [AppSettingsColors.inkCardOf]，不要直接用 bgContrast，否则深色下会变白。
abstract class AppSettingsColors {
  static Color inkCardOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? AppSemanticColors.dark.surfaceInverse
      : AppSemanticColors.light.bgContrast;

  /// 深色稿的开关：开 = 白轨道 + ink 旋钮，关 = bg/muted 轨道 + 白旋钮。
  static Color switchKnobOn(AppSemanticColors c) => c.textOnPrimary;
  static Color switchKnobOff(AppSemanticColors c) =>
      AppSemanticColors.light.bgSurface;
}

/// 一页 = 状态栏安全区 + 52 高顶栏 + 可滚动内容 + 可选的底部固定动作。
/// 根必须是 Material：全屏路由缺 Material 祖先时，debug 构建会给所有 Text
/// 画黄色提示下划线。
class SettingsPageScaffold extends StatelessWidget {
  const SettingsPageScaffold({
    super.key,
    this.title = '',
    this.trailing,
    this.closeIcon = false,
    this.onLeading,
    required this.children,
    this.bottomBar,
    this.showTopBar = true,
    this.titleWidget,
  });

  final String title;

  /// 顶栏居中的自定义内容（L06 的 Restore 是 14px 文字，不是标题样式）。
  final Widget? titleWidget;
  final Widget? trailing;
  final bool closeIcon;
  final VoidCallback? onLeading;
  final List<Widget> children;
  final Widget? bottomBar;
  final bool showTopBar;

  /// 顶栏左上角按钮的 key，便于测试点击返回 / 关闭。
  static const Key leadingKey = Key('settings_top_bar_leading');

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double top = systemTop > 0
        ? systemTop + 6
        : AppSplashMetrics.statusBarHeight.toDouble();
    final double systemBottom = MediaQuery.viewPaddingOf(context).bottom;
    final double bottom = systemBottom > 0
        ? systemBottom + 8
        : AppSplashMetrics.homeIndicatorHeight.toDouble();

    final Widget body = Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        top,
        AppSpacing.screenMargin,
        bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (showTopBar) ...<Widget>[
            SettingsTopBar(
              title: title,
              titleWidget: titleWidget,
              trailing: trailing,
              closeIcon: closeIcon,
              onLeading: onLeading,
            ),
            const SizedBox(height: 8),
          ],
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
          if (bottomBar != null) ...<Widget>[
            const SizedBox(height: 8),
            bottomBar!,
          ],
        ],
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(context),
      child: Material(
        color: c.bgCanvas,
        // 个人中心 / 设置都是单列内容：桌面端限宽居中，避免卡片被拉到整窗宽，
        // 移动端保持原来的全宽排版。
        child: useDesktopLayout(context)
            ? SizedBox.expand(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: kDesktopContentMaxWidth,
                    ),
                    child: body,
                  ),
                ),
              )
            : body,
      ),
    );
  }
}

/// 52 高顶栏：左 40×40 圆形返回 / 关闭，居中标题，右 40×40 操作位。
class SettingsTopBar extends StatelessWidget {
  const SettingsTopBar({
    super.key,
    required this.title,
    this.titleWidget,
    this.trailing,
    this.closeIcon = false,
    this.onLeading,
  });

  final String title;
  final Widget? titleWidget;
  final Widget? trailing;
  final bool closeIcon;
  final VoidCallback? onLeading;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String label = closeIcon ? s.closeLabel : s.backLabel;

    return SizedBox(
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          if (titleWidget != null)
            Center(child: titleWidget!)
          else if (title.isNotEmpty)
            Center(
              child: Text(
                title,
                style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              button: true,
              label: label,
              child: GestureDetector(
                key: SettingsPageScaffold.leadingKey,
                onTap: onLeading ?? () => Navigator.of(context).maybePop(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: c.bgSurface,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    closeIcon ? Icons.close : Icons.arrow_back,
                    size: 20,
                    color: c.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          if (trailing != null)
            Align(alignment: Alignment.centerRight, child: trailing!),
        ],
      ),
    );
  }
}

/// 分组标题 + 一张白色卡片，行之间自动补 1px 分割线（左右各缩进 16）。
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.label,
    required this.rows,
    this.showLabel = true,
    this.verticalPadding = 4,
  });

  final String label;
  final List<Widget> rows;
  final bool showLabel;

  /// 设计稿卡片上下各有 4 留白（L02: 3×54 + 2 分割线 + 8 = 172）。
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (showLabel) ...<Widget>[
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              label,
              style: AppTextStyles.captionMedium.copyWith(
                color: c.textTertiary,
                letterSpacing: 0.6,
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        Container(
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: verticalPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < rows.length; i++) ...<Widget>[
                  if (i > 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Divider(height: 1, thickness: 1),
                    ),
                  rows[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 一张行：32×32 描边图标块 + 标题 / 副标题，右侧是值 + 箭头、开关或自定义。
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.showChevron = false,
    this.onTap,
    this.height = 54,
    this.iconSize = 18,
    this.tileSize = 32,
    this.tileGap = 14,
    this.tileBorder = true,
    this.tile,
  });

  /// 自定义图标块（L05 的品牌 logo）；不传就用 [icon] 的描边方块。
  final Widget? tile;

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;
  final double height;
  final double iconSize;
  final double tileSize;
  final double tileGap;
  final bool tileBorder;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Widget rowContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: <Widget>[
          tile ??
              Container(
                width: tileSize,
                height: tileSize,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: tileBorder
                      ? Border.all(color: c.borderDefault)
                      : null,
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: iconSize, color: c.textPrimary),
              ),
          SizedBox(width: tileGap),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (value != null) ...<Widget>[
            const SizedBox(width: 8),
            // 值的右缘必须贴死在「行右缘 − 32」（设计稿 L02/L08：值右缘 896、
            // 箭头 908–928、行右缘 928）。这里不能用 Flexible —— 它默认 flex 1，
            // 会和 Expanded 的标题平分剩余空间，值只在自己的半格里靠左落位，
            // 箭头也被挤到值后面，整行看起来没靠右。
            // 非弹性子项按自身内容宽度先占位，Expanded 的标题吃掉剩下的空间，
            // 值才会真的落到最右边。maxWidth 兜住超长值，标题至少还能显示一截。
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 172),
              child: Text(
                value!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: AppTextStyles.bodyMediumRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ),
          ],
          if (trailing != null) ...<Widget>[
            const SizedBox(width: 8),
            trailing!,
          ],
          if (showChevron) ...<Widget>[
            const SizedBox(width: 12),
            Icon(Icons.chevron_right, size: 20, color: c.textTertiary),
          ],
        ],
      ),
    );

    final Widget box = SizedBox(height: height, child: rowContent);
    if (onTap == null) return box;
    // 纯文字行自己拼一条完整朗读（标题 / 副标题 / 当前值），并用
    // excludeSemantics 吃掉子节点的重复文本；带 trailing 的行（比如开关）
    // 由子组件提供语义，外层只补 button 角色。
    final bool hasTrailing = trailing != null;
    final String label = <String>[title, ?subtitle, ?value].join(', ');
    return Semantics(
      button: true,
      label: hasTrailing ? null : label,
      excludeSemantics: !hasTrailing,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: box,
      ),
    );
  }
}

/// 稿上的开关：52×32 轨道，26 旋钮。开 = bg/primary + text/on-primary 旋钮，
/// 关 = bg/muted + 白旋钮（深色稿里白旋钮不变）。
class AnchorSwitch extends StatelessWidget {
  const AnchorSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  static const double width = 52;
  static const double height = 32;
  static const double knob = 26;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Color track = value ? c.bgPrimary : c.bgMuted;
    final Color circle = value
        ? AppSettingsColors.switchKnobOn(c)
        : AppSettingsColors.switchKnobOff(c);

    return Semantics(
      toggled: value,
      label: label,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: Container(
          width: width,
          height: height,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: track,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          child: Align(
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: knob,
              height: knob,
              decoration: BoxDecoration(color: circle, shape: BoxShape.circle),
            ),
          ),
        ),
      ),
    );
  }
}

/// L02 里「当前值」的通用选项抽屉，复用 B05 的 AnchorSheet 外壳。
/// 选中项右侧打勾；点遮罩 / 返回键返回 null，调用方保持原值。
///
/// 列表本身可滚动：时区一项就有 10 条，固定 Column 在 520 高的壳里会溢出。
class SettingsOptionSheet extends StatefulWidget {
  const SettingsOptionSheet({
    super.key,
    required this.title,
    required this.optionKeys,
    required this.selectedKey,
  });

  final String title;

  /// 存进 AppSettings 的规范 key，显示文字统一由 [AppStrings.optionLabel] 翻译。
  final List<String> optionKeys;
  final String selectedKey;

  static const Key listKey = Key('settings_option_list');
  static const double rowHeight = 56;

  static Future<String?> show(
    BuildContext context, {
    required String title,
    required List<String> optionKeys,
    required String selectedKey,
  }) => AnchorSheet.show<String>(
    context,
    height: (132 + optionKeys.length * rowHeight).clamp(240.0, 520.0),
    child: SettingsOptionSheet(
      title: title,
      optionKeys: optionKeys,
      selectedKey: selectedKey,
    ),
  );

  @override
  State<SettingsOptionSheet> createState() => _SettingsOptionSheetState();
}

class _SettingsOptionSheetState extends State<SettingsOptionSheet> {
  /// 打开时直接滚到当前选中项（时区有 10 条，选中项常在可视区外，
  /// 看不到勾会以为没选中）。留一行上下文在上面，和 iOS 一样。
  late final ScrollController _controller = ScrollController(
    initialScrollOffset: _scrollToSelected(),
  );

  double _scrollToSelected() {
    final int index = widget.optionKeys.indexOf(widget.selectedKey);
    if (index <= 1) return 0;
    return (index - 1) * SettingsOptionSheet.rowHeight;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<String> optionKeys = widget.optionKeys;
    final String selectedKey = widget.selectedKey;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            widget.title,
            textAlign: TextAlign.center,
            style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              key: SettingsOptionSheet.listKey,
              controller: _controller,
              padding: EdgeInsets.zero,
              itemCount: optionKeys.length,
              itemBuilder: (BuildContext context, int index) {
                final String key = optionKeys[index];
                final String label = s.optionLabel(key);
                return Semantics(
                  key: ValueKey<String>('option_$key'),
                  button: true,
                  selected: key == selectedKey,
                  label: label,
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pop(key),
                    child: Container(
                      height: SettingsOptionSheet.rowHeight,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: c.borderSubtle),
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              label,
                              style: AppTextStyles.bodyLargeRegular.copyWith(
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          if (key == selectedKey)
                            Icon(Icons.check, size: 20, color: c.textPrimary),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          AnchorTextAction(
            label: s.cancelLabel,
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// L02 的「语言」抽屉：iOS 那种底部弹层 + 可上下滚动的语言列表。
///
/// 第一项固定是「自动」——跟随系统语言；其余是强制指定的语言，标签用
/// 语言自身的写法（English / 简体中文），不随界面语言变化，和 iOS 一致。
class SettingsLanguageSheet extends StatelessWidget {
  const SettingsLanguageSheet({super.key, required this.selectedKey});

  /// 存进 AppSettings 的规范 key：[AppLanguage.name]。
  final String selectedKey;

  static const Key listKey = Key('settings_language_list');

  /// 每行 56，首行「自动」多一条副标题占 64。
  static const double rowHeight = 56;
  static const double autoRowHeight = 64;

  /// 标题 + 间距 + 列表 + 取消 + 上下留白；列表本身用 Expanded 兜住，
  /// 以后语言变多时抽屉变高、超出上限就上下滚动。
  static double heightFor(int count) =>
      116 + autoRowHeight + (count - 1) * rowHeight;

  static Future<String?> show(
    BuildContext context, {
    required String selectedKey,
  }) => AnchorSheet.show<String>(
    context,
    height: heightFor(AppLanguage.values.length).clamp(260.0, 520.0),
    child: SettingsLanguageSheet(selectedKey: selectedKey),
  );

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            s.settingLanguage,
            textAlign: TextAlign.center,
            style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              key: listKey,
              padding: EdgeInsets.zero,
              itemCount: AppLanguage.values.length,
              itemBuilder: (BuildContext context, int index) {
                final AppLanguage language = AppLanguage.values[index];
                final String key = language.name;
                final bool selected = key == selectedKey;
                final String label = s.optionLabel(language.labelKey);
                final String? subtitle = language == AppLanguage.system
                    ? s.languageAutoSub
                    : null;
                return Semantics(
                  key: ValueKey<String>('language_$key'),
                  button: true,
                  selected: selected,
                  label: <String>[label, ?subtitle].join(', '),
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pop(key),
                    child: Container(
                      height: subtitle == null
                          ? SettingsLanguageSheet.rowHeight
                          : SettingsLanguageSheet.autoRowHeight,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: c.borderSubtle),
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodyLargeRegular
                                      .copyWith(color: c.textPrimary),
                                ),
                                if (subtitle != null) ...<Widget>[
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.bodySmallRegular
                                        .copyWith(color: c.textSecondary),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (selected)
                            Icon(Icons.check, size: 20, color: c.textPrimary),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          AnchorTextAction(
            label: s.cancelLabel,
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// 黄色圆角方 + ink 品牌符号（L01 横幅 20×20 / L06 52×52 / L07 96×96 /
/// L08 24×24 共用）。anchor_symbol.png 本身是白色透明 PNG，用 srcIn 染成
/// highlight/on-marker（两态都是 ink #15161B）。
class ProGlyph extends StatelessWidget {
  const ProGlyph({super.key, required this.size, this.radius});

  final double size;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.highlightMarker,
        borderRadius: BorderRadius.circular(radius ?? size * 0.27),
      ),
      alignment: Alignment.center,
      padding: EdgeInsets.all(size * 0.16),
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(c.highlightOnMarker, BlendMode.srcIn),
        child: Image.asset(
          'assets/images/anchor_symbol.png',
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

/// 362 宽的普通白卡（L01 统计卡、L03 预览卡、L06 特性卡、L08 统计卡）。
class SettingsCard extends StatelessWidget {
  const SettingsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.radius = AppRadius.lg,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color ?? AppSemanticColors.of(context).bgSurface,
      borderRadius: BorderRadius.circular(radius),
    ),
    child: child,
  );
}
