import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/desktop_layout.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';

/// B05 Overdue reschedule 的底部弹层外壳（node 2010:551）。
///
/// 规格：Scrim `#0D0D0F` @45%、Sheet 402×520 顶部圆角 28、顶部居中
/// 36×5 的 Grabber（`#D4D4D4` = border/strong）。内容由调用方传入，
/// B05 重排与流程预览共用这一套外壳，不各画一份。
class AnchorSheet extends StatelessWidget {
  const AnchorSheet({super.key, required this.child, this.height = 520});

  static const Key sheetKey = Key('anchor_sheet');

  /// 设计稿 Sheet 顶部圆角 28（与 M02 Dialog 同档）。
  static const double radius = 28;
  static const double grabberWidth = 36;
  static const double grabberHeight = 5;
  static const Color scrim = Color(0x730D0D0F);

  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    key: sheetKey,
    width: double.infinity,
    height: height,
    decoration: BoxDecoration(
      color: AppSemanticColors.of(context).bgSurface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(radius)),
    ),
    child: Column(
      children: <Widget>[
        const SizedBox(height: 10),
        Container(
          width: grabberWidth,
          height: grabberHeight,
          decoration: BoxDecoration(
            color: AppSemanticColors.of(context).borderStrong,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        Expanded(child: child),
      ],
    ),
  );

  /// 自适应弹层：手机沿用贴底抽屉，桌面改为居中对话框。
  ///
  /// 散落的 `showModalBottomSheet` 都收敛到这里，避免桌面端还留着手机式抽屉。
  /// 桌面端只取 builder 的内容，统一套 Dialog：限宽 520、四角圆角、点遮罩关闭。
  static Future<T?> showAdaptive<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool isScrollControlled = false,
    bool isDismissible = true,
    bool enableDrag = true,
    Color? backgroundColor,
    Color? barrierColor,
    ShapeBorder? shape,
  }) {
    if (useDesktopLayout(context)) {
      return showDialog<T>(
        context: context,
        barrierColor: barrierColor ?? scrim,
        barrierDismissible: isDismissible,
        builder: (BuildContext dialogContext) => Dialog(
          backgroundColor:
              backgroundColor ?? AppSemanticColors.of(dialogContext).bgSurface,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 40,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(radius)),
              child: builder(dialogContext),
            ),
          ),
        ),
      );
    }
    return showModalBottomSheet<T>(
      context: context,
      backgroundColor: backgroundColor,
      barrierColor: barrierColor ?? scrim,
      isScrollControlled: isScrollControlled,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      shape: shape,
      builder: builder,
    );
  }

  static Future<T?> show<T>(
    BuildContext context, {
    required Widget child,
    double height = 520,
  }) {
    if (useDesktopLayout(context)) {
      return showDialog<T>(
        context: context,
        barrierColor: scrim,
        builder: (BuildContext dialogContext) => Dialog(
          backgroundColor: AppSemanticColors.of(dialogContext).bgSurface,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 40,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(radius)),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 520, maxHeight: height + 40),
            child: Padding(padding: const EdgeInsets.all(20), child: child),
          ),
        ),
      );
    }
    return showModalBottomSheet<T>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: scrim,
      isScrollControlled: true,
      // 弹层是固定高度、贴底渲染的，键盘弹起时会被整个盖住；
      // 按 inset 把弹层抬到键盘上方（如 C06 的标签搜索）。
      builder: (BuildContext context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: AnchorSheet(height: height, child: child),
      ),
    );
  }
}

/// B05 的动作行：两颗 56 高胶囊，左描边、右实心（各占一半，间距 10）。
class AnchorSheetActions extends StatelessWidget {
  const AnchorSheetActions({
    super.key,
    required this.secondaryLabel,
    required this.primaryLabel,
    required this.onSecondary,
    required this.onPrimary,
    this.secondaryKey = const Key('anchor_sheet_secondary'),
    this.primaryKey = const Key('anchor_sheet_primary'),
  });

  final String secondaryLabel;
  final String primaryLabel;
  final VoidCallback onSecondary;
  final VoidCallback onPrimary;
  final Key secondaryKey;
  final Key primaryKey;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Expanded(
        child: AnchorActionButton(
          key: secondaryKey,
          label: secondaryLabel,
          outlined: true,
          onTap: onSecondary,
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: AnchorActionButton(
          key: primaryKey,
          label: primaryLabel,
          onTap: onPrimary,
        ),
      ),
    ],
  );
}
