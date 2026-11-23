import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/features/profile/pro_paywall_page.dart';

/// 协作相关操作（邀请成员、指派任务、改角色等）遇到 `pro_required` 时，
/// 统一给出「需要 HostBox Pro」的明确提示，并引导到开通页。
///
/// 返回 true 表示该错误已经被处理（已弹出会员提示），调用方不要再弹通用的
/// 「操作失败」，否则用户会看到误导性的失败文案。
Future<bool> handleCollaborationError(
  BuildContext context,
  ApiException error,
) async {
  if (!error.isProRequired) return false;

  final AppSemanticColors c = AppSemanticColors.of(context);
  final bool? go = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      backgroundColor: c.bgSurface,
      title: Text(
        '需要 HostBox Pro',
        style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
      ),
      content: Text(
        '多人协作（邀请成员、指派任务）需要开通 HostBox Pro。一次买断，长期可用。',
        style: AppTextStyles.bodyMediumRegular.copyWith(color: c.textSecondary),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text('暂不', style: TextStyle(color: c.textSecondary)),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('去开通'),
        ),
      ],
    ),
  );

  if (go == true && context.mounted) {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => const ProPaywallPage(),
      ),
    );
  }
  return true;
}
