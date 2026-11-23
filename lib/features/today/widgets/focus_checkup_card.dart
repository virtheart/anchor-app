import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// 「当前焦点」的整体体检提示。
///
/// 只解释、不给操作：排序由规则决定，这里故意不做「一键重排」，否则用户会
/// 以为点一下 AI 就会替他改顺序。文案是服务端生成的整句（例如「三件加起来
/// 要 6 小时，今天只剩 90 分钟」），所以这里只负责排版。
class FocusCheckupCard extends StatelessWidget {
  const FocusCheckupCard({
    super.key,
    required this.strings,
    required this.flags,
  });

  final AppStrings strings;

  /// 0–2 条提示；为空时整张卡片不占位。
  final List<String> flags;

  static const Key cardKey = Key('focus_checkup_card');

  @override
  Widget build(BuildContext context) {
    if (flags.isEmpty) return const SizedBox.shrink();
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Container(
      key: cardKey,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.monitor_heart_outlined,
                size: 16,
                color: c.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                strings.focusCheckup,
                style: AppTextStyles.labelSmallSemiBold.copyWith(
                  color: c.textSecondary,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
          for (final String flag in flags) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              flag,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: c.textPrimary,
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
