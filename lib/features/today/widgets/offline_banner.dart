import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// 首页顶部的断网提示条。
///
/// 用 `bgPrimary / textOnPrimary` 取反色：浅色主题是黑卡片，深色主题自动变成
/// 白卡片，不用为两套主题各写一遍。改动不会丢——TaskStore 的 outbox 会把
/// 离线操作排队，恢复后重放，所以文案是「先保存，稍后同步」。
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, this.onRetry});

  static const Key bannerKey = Key('offline_banner');

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Container(
      key: bannerKey,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s20,
        AppSpacing.s16,
        12,
        16,
      ),
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.wifi_off_rounded,
              size: 22,
              color: c.textOnPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  s.offlineTitle,
                  style: AppTextStyles.bodyLargeMedium.copyWith(
                    color: c.textOnPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  s.offlineBody,
                  style: AppTextStyles.bodyMediumRegular.copyWith(
                    color: c.textOnPrimary.withValues(alpha: 0.72),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: c.textOnPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                s.offlineRetry,
                style: AppTextStyles.labelSmallSemiBold.copyWith(
                  color: c.textOnPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
