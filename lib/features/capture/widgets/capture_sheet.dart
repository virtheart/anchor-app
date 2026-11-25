import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// C03–C06 四个详情抽屉共用的内容外壳：`Cancel / 标题 / Done` 顶栏 + 滚动区。
///
/// 设计稿里四个抽屉的顶栏完全一致，只是标题不同。外壳本身不再包
/// [AnchorSheet]：抽屉由各自的 `show` 直接交给 `AnchorSheet.show` 渲染，
/// 否则会出现两层抽屉、两根 grabber，内容高度也会被内层 520 截断。
class CaptureSheetScaffold extends StatelessWidget {
  const CaptureSheetScaffold({
    super.key,
    required this.strings,
    required this.title,
    required this.child,
    required this.onDone,
    this.doneLabel,
  });

  static const Key cancelKey = Key('capture_sheet_cancel');
  static const Key doneKey = Key('capture_sheet_done');

  final AppStrings strings;
  final String title;
  final Widget child;
  final VoidCallback onDone;

  /// C06 的主按钮是 Save，顶栏右侧仍然是 Done；需要时覆盖文案。
  final String? doneLabel;

  /// 设计稿在 874 屏高下的抽屉高度；键盘弹起时压缩到可用空间以内。
  static double sheetHeight(BuildContext context, double designHeight) {
    final double screen = MediaQuery.sizeOf(context).height;
    final double topGap = MediaQuery.paddingOf(context).top + 24;
    final double keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return math.min(designHeight, math.max(0, screen - topGap - keyboard));
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 2),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Positioned(
                  left: 0,
                  child: _HeaderAction(
                    key: CaptureSheetScaffold.cancelKey,
                    label: strings.cancelLabel,
                    color: c.textTertiary,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
                ),
                Positioned(
                  right: 0,
                  child: _HeaderAction(
                    key: CaptureSheetScaffold.doneKey,
                    label: doneLabel ?? strings.done,
                    color: c.textPrimary,
                    onTap: onDone,
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              24 + MediaQuery.paddingOf(context).bottom,
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    super.key,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Text(
          label,
          style: AppTextStyles.bodyLargeRegular.copyWith(color: color),
        ),
      ),
    ),
  );
}

/// 单选行：C04 的提醒、C05 的重复方式共用。
class CaptureRadioRow extends StatelessWidget {
  const CaptureRadioRow({
    super.key,
    required this.label,
    this.subtitle,
    required this.selected,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  /// 提前提醒已经落到过去时置灰，点按不会改变选择。
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool tall = subtitle != null;

    return Semantics(
      selected: selected,
      button: enabled,
      enabled: enabled,
      label: label,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          height: tall ? 64 : 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: selected ? c.bgSubtle : c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: selected ? null : Border.all(color: c.borderSubtle),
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
                      style: AppTextStyles.bodyLargeRegular.copyWith(
                        color: enabled ? c.textPrimary : c.textDisabled,
                      ),
                    ),
                    if (subtitle != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMediumRegular.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              CaptureRadioDot(selected: selected, enabled: enabled),
            ],
          ),
        ),
      ),
    );
  }
}

/// 20 的圆点：未选中空心描边，选中实心黑 + 内白点。
class CaptureRadioDot extends StatelessWidget {
  const CaptureRadioDot({
    super.key,
    required this.selected,
    this.enabled = true,
  });

  final bool selected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: selected ? c.bgPrimary : Colors.transparent,
        shape: BoxShape.circle,
        border: selected
            ? null
            : Border.all(
                color: enabled ? c.borderStrong : c.borderSubtle,
                width: 1.5,
              ),
      ),
      alignment: Alignment.center,
      child: selected
          ? Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: c.textOnPrimary,
                shape: BoxShape.circle,
              ),
            )
          : null,
    );
  }
}

/// 一行「图标 + 名称 + 右侧值 + 箭头」；C03 的时间 / 重复、C07 的属性卡共用。
class CaptureNavRow extends StatelessWidget {
  const CaptureNavRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.valueColor,
    this.showChevron = true,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final Color? valueColor;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      label: '$label, $value',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 56,
          child: Row(
            children: <Widget>[
              Icon(icon, size: 20, color: c.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLargeRegular.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // 右侧值按内容宽度靠行尾，超长时最多占半屏并省略。
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: math.min(
                    240,
                    MediaQuery.sizeOf(context).width * 0.55,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: AppTextStyles.bodyMediumRegular.copyWith(
                          color: valueColor ?? c.textSecondary,
                        ),
                      ),
                    ),
                    if (showChevron) ...<Widget>[
                      const SizedBox(width: 6),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: c.borderStrong,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
