import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/features/profile/pro_paywall_page.dart';

/// 免费用户提醒达到上限时，给出明确说明并引导开通 Pro。
///
/// 返回 true 表示错误已被处理，调用方不要再弹通用的「同步失败」。
Future<bool> handleReminderLimitError(
  BuildContext context,
  ApiException error,
) async {
  if (error.code != 'reminder_limit_reached') return false;

  final AppSemanticColors c = AppSemanticColors.of(context);
  final AppStrings s = AppStrings.of(context);
  final bool? go = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      backgroundColor: c.bgSurface,
      title: Text(
        s.reminderLimitTitle,
        style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
      ),
      content: Text(
        error.detail ?? s.reminderLimitBody,
        style: AppTextStyles.bodyMediumRegular.copyWith(color: c.textSecondary),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(s.reminderLimitKnown, style: TextStyle(color: c.textSecondary)),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(s.reminderLimitUpgrade),
        ),
      ],
    ),
  );

  if (go == true && context.mounted) {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (BuildContext _) => const ProPaywallPage()),
    );
  }
  return true;
}
