import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/desktop_layout.dart';

/// D / G / K 三个分区共用的一组小控件。
///
/// 设计稿里这些控件的规格高度重复，逐页重写会出现「同一颗返回按钮在三页
/// 里尺寸不同」的问题，所以统一收在这里，页面只管传文案与回调。
/// 所有颜色都走语义色，深色下自动跟随（白底按钮 → `bg/surface`）。

/// 顶栏/标题行右侧的圆形图标按钮（设计稿 40×40、图标 20、描边 `border/default`）。
///
/// D01 的搜索与更多、D04 的加成员与更多、K03 的齿轮、G03 的编辑都是它。
/// [filled] 用于「当前已激活」的形态（黑底白图标，深色下自动反转）。
class AnchorRoundIconButton extends StatelessWidget {
  const AnchorRoundIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.label,
    this.size = 40,
    this.iconSize = 20,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback? onTap;

  /// 无障碍朗读文本：纯图标按钮必须给，否则 TalkBack 只念「按钮」。
  final String? label;
  final double size;
  final double iconSize;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: filled ? c.bgPrimary : c.bgSurface,
            shape: BoxShape.circle,
            border: filled ? null : Border.all(color: c.borderDefault),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: iconSize,
            color: filled ? c.textOnPrimary : c.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// 胶囊筛选/状态标签（D02 的动作格、K01/K02/K03 的筛选、G02 的模板）。
///
/// 选中态是实心 `bg/primary`（深色下白底黑字），未选中是描边透明底 ——
/// 与设计稿 K02 的 `All 6` 选中 / `Tasks 4` 未选中一致。
class AnchorChip extends StatelessWidget {
  const AnchorChip({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.onTap,
    this.height = 34,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Color fg = selected ? c.textOnPrimary : c.textPrimary;
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: height,
          padding: EdgeInsets.only(
            left: icon == null ? 14 : 10,
            right: 14,
            top: 8,
            bottom: 8,
          ),
          decoration: BoxDecoration(
            color: selected ? c.bgPrimary : null,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: selected ? null : Border.all(color: c.borderDefault),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 16, color: selected ? fg : c.textTertiary),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                maxLines: 1,
                style: AppTextStyles.labelSmall.copyWith(color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 全大写分组标签（`THIS WEEK` / `MORNING` / `Projects` 的 12px 形态）。
///
/// 设计稿对分组用大写 + 轻微字距，中文没有大小写，所以中文字串按原样输出。
class AnchorSectionLabel extends StatelessWidget {
  const AnchorSectionLabel(this.text, {super.key, this.trailing});

  final String text;

  /// 右侧动作（D03 的 `Edit`、K01 的 `Clear`）。
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return SizedBox(
      height: trailing == null ? 16 : 20,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSmall.copyWith(color: c.textTertiary),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// 全屏子页顶栏：左圆钮、居中标题、右侧动作组（设计稿 52 高）。
///
/// D02 / D04 / D05 / D07 / G02 / G03 / G05 / K03 都是这个骨架；标题居中而不是
/// 靠左，是因为设计稿里这些页都是「流程内页」而非 Tab 页。
class AnchorPageTopBar extends StatelessWidget {
  const AnchorPageTopBar({
    super.key,
    required this.title,
    this.onBack,
    this.leadingIcon = Icons.arrow_back,
    this.showLeading = true,
    this.trailing = const <Widget>[],
    this.trailingText,
  });

  final String title;
  final VoidCallback? onBack;
  final IconData leadingIcon;

  /// 专注进行中等不可返回的页面把它设为 false，左侧留空保持标题居中。
  final bool showLeading;

  /// 右侧按钮组（1–2 个 [AnchorRoundIconButton]）。
  final List<Widget> trailing;

  /// 右侧纯文字（D02 的 `3 of 6`），与 [trailing] 二选一。
  final String? trailingText;

  /// 页面没显式传 onBack 时的默认行为。
  ///
  /// 手机端：弹掉当前路由；桌面详情栏里：如果详情页内还有子路由先弹子路由，
  /// 已经是根路由就关闭详情栏。这样返回按钮和抽屉关闭语义一致，不需要额外 X。
  static VoidCallback _fallbackBack(BuildContext context) {
    final NavigatorState navigator = Navigator.of(context);
    if (navigator.canPop()) return navigator.pop;
    final DesktopDetailController? detail = DesktopDetailHost.maybeOf(context);
    if (detail != null) return detail.close;
    return navigator.maybePop;
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return SizedBox(
      height: 52,
      child: Row(
        children: <Widget>[
          if (showLeading)
            AnchorRoundIconButton(
              icon: leadingIcon,
              label: MaterialLocalizations.of(context).backButtonTooltip,
              onTap: onBack ?? _fallbackBack(context),
            )
          else
            const SizedBox(width: 48),
          Expanded(
            child: Center(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
              ),
            ),
          ),
          if (trailingText != null)
            SizedBox(
              width: 40,
              child: Text(
                trailingText!,
                textAlign: TextAlign.right,
                maxLines: 1,
                style: AppTextStyles.bodySmallMedium.copyWith(
                  color: c.textSecondary,
                ),
              ),
            )
          else
            for (int i = 0; i < trailing.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 8),
              trailing[i],
            ],
        ],
      ),
    );
  }
}

/// 细进度条（项目 8/14、习惯完成率）：底 `bg/subtle`、前景 `bg/primary`。
///
/// [value] 直接给 0–1，越界自动夹紧，避免数据脏了以后条子画到卡片外。
class AnchorProgressBar extends StatelessWidget {
  const AnchorProgressBar({super.key, required this.value, this.height = 6});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double ratio = value.isNaN ? 0 : value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: Stack(
        children: <Widget>[
          Container(height: height, color: c.borderSubtle),
          FractionallySizedBox(
            widthFactor: ratio,
            child: Container(height: height, color: c.bgPrimary),
          ),
        ],
      ),
    );
  }
}
