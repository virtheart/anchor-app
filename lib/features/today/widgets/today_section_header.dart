import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// B01 的 `Top 3 that move the day` 区块头（y=336，高 26）。
///
/// 黑底白字的 Top 3 标签在 Dark 下自动变成白底黑字（bg/primary + text/on-primary）。
/// 标签与 Edit 都打开 Top 3 编辑弹窗（勾选 + 拖拽排序）。
class TopThreeHeader extends StatelessWidget {
  const TopThreeHeader({super.key, required this.strings, this.onEdit});

  final AppStrings strings;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return SizedBox(
      height: 26,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          GestureDetector(
            onTap: onEdit,
            child: Container(
              height: 24,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.bgPrimary,
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
              child: Text(
                strings.topThreeLabel,
                style: AppTextStyles.labelSmallSemiBold.copyWith(
                  color: c.textOnPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // 用 Expanded 吃满中间剩余空间；配 Spacer 会把说明文字挤成省略号。
          Expanded(
            child: Text(
              strings.topThreeHint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyMediumRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onEdit,
            child: Text(
              strings.editLabel,
              style: AppTextStyles.bodySmallMedium.copyWith(
                color: c.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// B01 的 `Later today` 区块头（y=626，高 24）。
/// 右侧只数未完成项，初始正好是设计稿的 `4 tasks`。
class LaterHeader extends StatelessWidget {
  const LaterHeader({
    super.key,
    required this.strings,
    required this.remaining,
  });

  final AppStrings strings;
  final int remaining;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return SizedBox(
      height: 24,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Text(
            strings.laterToday,
            style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
          ),
          const Spacer(),
          Text(
            strings.taskCount(remaining),
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
