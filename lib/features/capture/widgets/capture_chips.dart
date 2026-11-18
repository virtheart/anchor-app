import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/capture_parser.dart';
import 'package:anchor_app/widgets/priority_badge.dart';

/// C01 的「已识别」chip 行（设计稿 316×30，胶囊 30 高、描边 `border/default`）。
///
/// 三个 chip 与设计稿一一对应：日期时间合一条、优先级、项目。识别到几个就画
/// 几个，一条都没有时留一个 30 高的空位 —— 卡片高度不随输入跳动。
class CaptureChips extends StatelessWidget {
  const CaptureChips({
    super.key,
    required this.draft,
    required this.strings,
    required this.onSchedule,
  });

  static const Key rowKey = Key('capture_chips');

  final CaptureDraft draft;
  final AppStrings strings;

  /// 点日期 chip（或还没有日期时的「安排」chip）打开 C03。
  final VoidCallback onSchedule;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<Widget> chips = <Widget>[
      if (draft.date != null || draft.time != null)
        CaptureChip(
          key: const Key('capture_chip_date'),
          icon: Icons.calendar_today_outlined,
          label: _when(),
          onTap: onSchedule,
        )
      else
        CaptureChip(
          key: const Key('capture_chip_schedule'),
          icon: Icons.calendar_today_outlined,
          label: strings.captureScheduleTitle,
          onTap: onSchedule,
        ),
      if (draft.priority != null)
        CaptureChip(
          key: const Key('capture_chip_priority'),
          icon: Icons.flag_outlined,
          label: 'P${draft.priority}',
          color: priorityAccentColor(draft.priority!, c),
          background: prioritySoftColor(draft.priority!, c),
        ),
      if (draft.project != null)
        CaptureChip(
          key: const Key('capture_chip_project'),
          icon: Icons.tag,
          label: draft.project!,
        ),
    ];

    if (chips.isEmpty) return const SizedBox(height: CaptureChip.height);

    // 用 SingleChildScrollView + Row 而不是 ListView：最多三个 chip，一次全建出来，
    // 不会因为窄屏 / 大字号把第三个 chip 变成「还没构建」，断言和读屏都能拿到它。
    return SizedBox(
      key: rowKey,
      height: CaptureChip.height,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: <Widget>[
            for (int i = 0; i < chips.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 8),
              chips[i],
            ],
          ],
        ),
      ),
    );
  }

  /// `Wed, Nov 12 · 4:00 PM`；只有其中一个时只显示那个。
  String _when() {
    final DateTime? date = draft.date;
    final TimeOfDay? time = draft.time;
    if (date != null && time != null) {
      return '${strings.captureDateChip(date)} · ${strings.time(time)}';
    }
    if (date != null) return strings.captureDateChip(date);
    return strings.time(time!);
  }
}

/// 单颗识别结果。
class CaptureChip extends StatelessWidget {
  const CaptureChip({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.color,
    this.background,
  });

  static const double height = 30;

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  /// 前景色（图标 + 文字）；优先级 chip 用对应档位主色。
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: onTap != null,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: height,
          padding: const EdgeInsets.only(left: 8, right: 10, top: 6, bottom: 6),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(
              color: color?.withValues(alpha: 0.34) ?? c.borderDefault,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 16, color: color ?? c.textPrimary),
              const SizedBox(width: 6),
              Text(
                label,
                maxLines: 1,
                style: AppTextStyles.labelSmall.copyWith(
                  color: color ?? c.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
