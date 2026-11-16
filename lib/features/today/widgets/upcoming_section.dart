import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/task_api.dart';

/// B01 底部的未来 7 天预告：只读列表，点行进任务详情、点圆点完成。
///
/// 这里不复制任务卡：Upcoming 是「看一眼接下来几天」的上下文，
/// 不承担改期 / 删除，避免把 Today 的滑动操作带到另一段时间上。
class UpcomingSection extends StatelessWidget {
  const UpcomingSection({
    super.key,
    required this.tasks,
    required this.strings,
    required this.onOpen,
    required this.onToggle,
  });

  final List<TaskData> tasks;
  final AppStrings strings;
  final ValueChanged<TaskData> onOpen;
  final ValueChanged<TaskData> onToggle;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          height: 24,
          child: Row(
            children: <Widget>[
              Text(
                strings.upcomingTitle,
                style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
              ),
              const Spacer(),
              Text(
                strings.taskCount(tasks.length),
                style: AppTextStyles.bodySmallRegular.copyWith(
                  color: c.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: c.borderSubtle),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: Column(
            children: <Widget>[
              for (int i = 0; i < tasks.length; i++) ...<Widget>[
                if (i > 0) Divider(height: 1, color: c.borderSubtle),
                _UpcomingRow(
                  task: tasks[i],
                  strings: strings,
                  colors: c,
                  onOpen: () => onOpen(tasks[i]),
                  onToggle: () => onToggle(tasks[i]),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _UpcomingRow extends StatelessWidget {
  const _UpcomingRow({
    required this.task,
    required this.strings,
    required this.colors,
    required this.onOpen,
    required this.onToggle,
  });

  final TaskData task;
  final AppStrings strings;
  final AppSemanticColors colors;
  final VoidCallback onOpen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final DateTime? day = task.scheduledOn;
    final String dateLabel = day == null ? '' : strings.calendarDateShort(day);
    final String? timeLabel = task.scheduledAt == null
        ? null
        : strings.calendarTime(
            DateTime(
              day?.year ?? 2000,
              day?.month ?? 1,
              day?.day ?? 1,
              task.scheduledAt!.hour,
              task.scheduledAt!.minute,
            ),
          );

    return GestureDetector(
      key: Key('today_upcoming_${task.id}'),
      onTap: onOpen,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 56,
        child: Row(
          children: <Widget>[
            GestureDetector(
              key: Key('today_upcoming_toggle_${task.id}'),
              onTap: onToggle,
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.borderStrong),
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 96,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    dateLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.captionRegular.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  if (timeLabel != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      timeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.captionRegular.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyMediumMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  if (task.projectName != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      task.projectName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.captionRegular.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
