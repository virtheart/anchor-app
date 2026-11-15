import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// M01 Offline 的离线横幅（node 2032:7992 / 2044:15137）。
///
/// 设计稿 362×77、圆角 16、图标 + 标题 + 两行说明。和底部导航一样是
/// 「固定反色组件」：Light 用 `bg/contrast` #15161B，Dark 用
/// `surface/inverse` #2D2E36，两态都是白字，不能整套跟随语义色反成白底。
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.strings});

  static const Key bannerKey = Key('m01_offline_banner');

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color background = dark
        ? c.surfaceInverse
        : AppSemanticColors.light.bgContrast;
    // 横幅两态都是深色底：主文案纯白，副文案用 Dark 的 text/secondary
    // （#B4B4BA）固定浅灰，不随主题翻黑。
    final Color primary = AppSemanticColors.light.textOnContrast;
    final Color secondary = AppSemanticColors.dark.textSecondary;

    return Container(
      key: bannerKey,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.wifi_off, size: 20, color: primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.offlineTitle,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  strings.offlineDescription,
                  style: AppTextStyles.bodyMediumRegular.copyWith(
                    color: secondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
