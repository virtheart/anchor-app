import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/priority_badge.dart';

/// C07 的属性卡：日期、时长、提醒、优先级、焦点、标签。
///
/// 每一行都能点开对应的抽屉（C03 / C04 / C06），值由调用方重新排版。
class TaskPropertiesCard extends StatelessWidget {
  const TaskPropertiesCard({
    super.key,
    required this.strings,
    required this.detail,
    required this.onDate,
    required this.onDuration,
    required this.onReminder,
    required this.onPriority,
    required this.onLabels,
    required this.onHighlight,
    this.today,
  });

  final AppStrings strings;
  final TaskDetail detail;
  final VoidCallback onDate;
  final VoidCallback onDuration;
  final VoidCallback onReminder;
  final VoidCallback onPriority;
  final VoidCallback onLabels;

  /// 「设为当前焦点」：打开后同一时间由服务端清掉同日其他高亮。
  final VoidCallback onHighlight;

  /// 测试注入「今天」，日期行才能稳定显示 Today。
  final DateTime? today;

  String get _reminderText {
    if (detail.date == null || detail.reminder == ReminderOption.none) {
      return strings.captureReminderNone;
    }
    if (detail.endDate != null) {
      final TimeOfDay time =
          detail.dailyReminderTime ??
          detail.time ??
          const TimeOfDay(hour: 9, minute: 0);
      final String clock = '${time.hour.toString().padLeft(2, '0')}:'
          '${time.minute.toString().padLeft(2, '0')}';
      return strings.captureDailyReminderValue(clock);
    }
    return switch (detail.reminder) {
      ReminderOption.none => strings.captureReminderNone,
      ReminderOption.atTime => strings.captureReminderAt(
        detail.time ?? const TimeOfDay(hour: 9, minute: 0),
      ),
      ReminderOption.tenMinutesBefore => strings.captureReminderTen,
      ReminderOption.oneHourBefore => strings.captureReminderHour,
    };
  }

  String get _dateText {
    final DateTime date = detail.date ?? (today ?? DateTime.now());
    if (detail.date == null) return strings.captureScheduleNoDate;
    return strings.captureDateValue(date, today ?? DateTime.now(), detail.time);
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final int priorityValueInt = detail.priority.index + 1;
    final Color priorityAccent = priorityAccentColor(priorityValueInt, c);
    final Color prioritySoft = prioritySoftColor(priorityValueInt, c);
    final String priorityValue =
        '${detail.priority.label} ${strings.taskDetailText(detail.priority.nameKey)}';

    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        children: <Widget>[
          _row(
            c,
            icon: Icons.calendar_today_outlined,
            label: strings.captureDateLabel,
            onTap: onDate,
            trailing: Text(
              _dateText,
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: c.textPrimary,
              ),
            ),
          ),
          _divider(c),
          _row(
            c,
            icon: Icons.hourglass_empty_rounded,
            label: strings.captureDurationLabel,
            onTap: onDuration,
            trailing: Text(
              strings.captureDurationShort(detail.durationMinutes),
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: c.textPrimary,
              ),
            ),
          ),
          _divider(c),
          _row(
            c,
            icon: Icons.notifications_none_rounded,
            label: strings.captureReminderLabel,
            onTap: onReminder,
            trailing: Text(
              _reminderText,
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: c.textPrimary,
              ),
            ),
          ),
          _divider(c),
          _row(
            c,
            icon: Icons.flag_outlined,
            label: strings.capturePriority,
            onTap: onPriority,
            trailing: detail.priority.filled
                ? Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: prioritySoft,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      border: Border.all(
                        color: priorityAccent.withValues(alpha: 0.34),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.flag_outlined,
                          size: 14,
                          color: priorityAccent,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          priorityValue,
                          style: AppTextStyles.bodySmallMedium.copyWith(
                            color: priorityAccent,
                          ),
                        ),
                      ],
                    ),
                  )
                : Text(
                    strings.taskDetailText(detail.priority.nameKey),
                    style: AppTextStyles.bodyLargeRegular.copyWith(
                      color: c.textTertiary,
                    ),
                  ),
          ),
          _divider(c),
          _row(
            c,
            icon: Icons.wb_sunny_outlined,
            label: strings.taskDetailHighlight,
            onTap: onHighlight,
            trailing: AnchorSwitch(
              key: const Key('task_detail_highlight_switch'),
              value: detail.isHighlighted,
              onChanged: (_) => onHighlight(),
              label: strings.taskDetailHighlight,
            ),
          ),
          _divider(c),
          _row(
            c,
            icon: Icons.sell_outlined,
            label: strings.captureLabels,
            onTap: onLabels,
            trailing: detail.labels.isEmpty
                ? Text(
                    strings.taskDetailText('priority_none'),
                    style: AppTextStyles.bodyLargeRegular.copyWith(
                      color: c.textTertiary,
                    ),
                  )
                : Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 6,
                    runSpacing: 4,
                    children: <Widget>[
                      for (final String label in detail.labels)
                        Container(
                          height: 30,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: c.bgSubtle,
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(Icons.tag, size: 13, color: c.textPrimary),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodySmallMedium.copyWith(
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _row(
    AppSemanticColors c, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Widget trailing,
  }) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 22, color: c.textSecondary),
            const SizedBox(width: 12),
            Text(
              label,
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Align(alignment: Alignment.centerRight, child: trailing),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _divider(AppSemanticColors c) => Padding(
    padding: const EdgeInsets.only(left: 50),
    child: Divider(height: 1, thickness: 1, color: c.borderSubtle),
  );
}
