import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// A10 Connect calendar：三张日历卡片。
///
/// OAuth 尚未接入，Connect 只提示即将开放，不会伪造「已连接」状态。
class CalendarTab extends StatelessWidget {
  const CalendarTab({super.key, required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: SingleChildScrollView(
        child: Column(
          children: <Widget>[
            for (int i = 0; i < 3; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 10),
              _card(context, i),
            ],
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, int i) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          _Logo(index: i),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.calendarNames[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
                ),
                Text(
                  strings.calendarSubtitles[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.captionRegular.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _ConnectButton(
            key: Key('setup_connect_$i'),
            label: strings.connect,
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(strings.calendarComingSoon),
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 44×44 白底 r12 的集成 Logo 瓦片。设计稿是各家彩色矢量，
/// 这里用品牌色 + 单字 / 图标近似，避免为 3 个小图标引入图片资源。
class _Logo extends StatelessWidget {
  const _Logo({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Widget mark = switch (index) {
      0 => const Text(
        'G',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Color(0xFF4280EF),
        ),
      ),
      1 => const Icon(Icons.mail_outline, size: 20, color: Color(0xFFF25022)),
      _ => Icon(Icons.apple, size: 22, color: c.textPrimary),
    };

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Center(child: mark),
    );
  }
}

class _ConnectButton extends StatelessWidget {
  const _ConnectButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Material(
      color: c.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.full),
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(color: c.borderDefault),
          ),
          child: Center(
            child: Text(
              label,
              style: AppTextStyles.labelSmallSemiBold.copyWith(
                color: c.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
