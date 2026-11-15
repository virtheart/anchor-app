import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// M02 Sync error 的对话框规格（node 2032:8160 / 2044:15191）。
///
/// 设计稿里唯一一套「确认 / 提示」对话框：Scrim `#0D0D0F` @45%、
/// Dialog 330×328 圆角 28、64×64 图标框 + 24 红色徽标、居中标题与说明、
/// 282×56 胶囊主按钮、40 高纯文字次按钮。
/// 删除二次确认与同步失败共用这一套规格，只换文案 / 图标 / 主按钮色，
/// 不另造弹窗风格。
class AnchorDialog extends StatelessWidget {
  const AnchorDialog({
    super.key,
    required this.title,
    required this.description,
    required this.primaryLabel,
    required this.secondaryLabel,
    required this.icon,
    this.badgeIcon = Icons.close,
    this.destructive = false,
    required this.onPrimary,
    required this.onSecondary,
  });

  static const Key dialogKey = Key('anchor_dialog');
  static const Key primaryKey = Key('anchor_dialog_primary');
  static const Key secondaryKey = Key('anchor_dialog_secondary');

  /// 设计稿 Dialog radius 28（Spacing and radius 阶梯里没有这一档）。
  static const double radius = 28;

  /// 设计稿 Scrim = `#0D0D0F` @45% → alpha 0x73。
  static const Color scrim = Color(0x730D0D0F);

  final String title;
  final String description;
  final String primaryLabel;
  final String secondaryLabel;
  final IconData icon;
  final IconData badgeIcon;

  /// 破坏性动作：主按钮用 B04 Delete 已有的 `bg/danger`，文字固定白色。
  final bool destructive;
  final VoidCallback onPrimary;
  final VoidCallback onSecondary;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Color buttonColor = destructive ? c.bgDanger : c.bgPrimary;
    final Color buttonText = destructive
        ? AppSemanticColors.light.textOnContrast
        : c.textOnPrimary;

    return Dialog(
      key: dialogKey,
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 36),
      child: Container(
        width: 330,
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // 64 图标框 + 右上角 24 红色徽标（M02 的 Error badge）。
            SizedBox(
              width: 64,
              height: 64,
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: c.bgSurface,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      border: Border.all(color: c.borderSubtle),
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, size: 32, color: c.textPrimary),
                  ),
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: c.bgDanger,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        badgeIcon,
                        size: 14,
                        color: AppSemanticColors.light.textOnContrast,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              maxLines: 3,
              style: AppTextStyles.bodyMediumRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            Semantics(
              button: true,
              label: primaryLabel,
              child: GestureDetector(
                key: primaryKey,
                onTap: onPrimary,
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: buttonColor,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    primaryLabel,
                    style: AppTextStyles.headingH5.copyWith(color: buttonText),
                  ),
                ),
              ),
            ),
            Semantics(
              button: true,
              label: secondaryLabel,
              child: GestureDetector(
                key: secondaryKey,
                onTap: onSecondary,
                child: Container(
                  height: 40,
                  alignment: Alignment.center,
                  child: Text(
                    secondaryLabel,
                    style: AppTextStyles.bodyMediumMedium.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 点主按钮 true；点次按钮 / 遮罩 / 返回键都是 false。
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String description,
    required String primaryLabel,
    required String secondaryLabel,
    required IconData icon,
    IconData badgeIcon = Icons.close,
    bool destructive = false,
  }) async {
    final bool? result = await showDialog<bool>(
      context: context,
      barrierColor: scrim,
      builder: (BuildContext dialogContext) => AnchorDialog(
        title: title,
        description: description,
        primaryLabel: primaryLabel,
        secondaryLabel: secondaryLabel,
        icon: icon,
        badgeIcon: badgeIcon,
        destructive: destructive,
        onPrimary: () => Navigator.of(dialogContext).pop(true),
        onSecondary: () => Navigator.of(dialogContext).pop(false),
      ),
    );
    return result ?? false;
  }
}
