import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// A10 Connect calendar：三张日历卡片。
/// 设计稿默认 Google Calendar 已连接；没有后端，点 Connect 只切换本地状态。
class CalendarTab extends StatefulWidget {
  const CalendarTab({super.key, required this.strings});

  final AppStrings strings;

  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  final Set<int> _connected = <int>{0};

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: SingleChildScrollView(
        child: Column(
          children: <Widget>[
            for (int i = 0; i < 3; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 10),
              _card(i),
            ],
          ],
        ),
      ),
    );
  }

  Widget _card(int i) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool connected = _connected.contains(i);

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
                  widget.strings.calendarNames[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      AppTextStyles.headingH5.copyWith(color: c.textPrimary),
                ),
                Text(
                  widget.strings.calendarSubtitles[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.captionRegular
                      .copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (connected)
            _ConnectedChip(label: widget.strings.connected)
          else
            _ConnectButton(
              key: Key('setup_connect_$i'),
              label: widget.strings.connect,
              onTap: () => setState(() => _connected.add(i)),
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

class _ConnectedChip extends StatelessWidget {
  const _ConnectedChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.check, size: 14, color: c.textPrimary),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.labelSmallSemiBold.copyWith(color: c.textPrimary),
          ),
        ],
      ),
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
              style: AppTextStyles.labelSmallSemiBold
                  .copyWith(color: c.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
