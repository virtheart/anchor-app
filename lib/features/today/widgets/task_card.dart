import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/local_notifications.dart';
import 'package:anchor_app/core/local_reminder_scope.dart';
import 'package:anchor_app/features/today/today_task.dart';
import 'package:anchor_app/widgets/priority_badge.dart';

/// B01 / B04 共用的 Task Item（组件 `2005:4202 / 4221 / 4241`）：
/// 362×72、圆角 20，三态 Default / Highlighted / Done。
///
/// 这是纯展示组件：完成态、点击行为都由外层传入，因此 B01 的任务列表、
/// B04 的滑动行、B05 的逾期卡都能直接复用。
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.strings,
    required this.onToggle,
    this.note,
  });

  final TodayTask task;
  final AppStrings strings;
  final VoidCallback onToggle;

  /// 覆盖时间位置的提示，例如 Top 3 里的「已逾期 2 天」。
  final String? note;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String title = strings.taskTitle(task.titleKey);

    return Container(
      height: 72,
      padding: const EdgeInsets.only(left: 17, right: 17),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Semantics(
            button: true,
            label: strings.done,
            child: GestureDetector(
              key: Key('today_check_${task.id}'),
              onTap: onToggle,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: task.done ? c.bgPrimary : null,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: task.done ? c.bgPrimary : c.borderStrong,
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: task.done
                    ? Icon(Icons.check, size: 14, color: c.textOnPrimary)
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _Title(task: task, title: title, colors: c),
                const SizedBox(height: 4),
                _Meta(task: task, strings: strings, colors: c, note: note),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PriorityBadge(priority: task.priority.value),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.task, required this.title, required this.colors});

  final TodayTask task;
  final String title;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    final TextStyle base = AppTextStyles.headingH5;

    if (task.highlighted && !task.done) {
      // 黄底不随主题反色：文字必须用 highlightOnMarker，不能用 textPrimary。
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: colors.highlightMarker,
          borderRadius: BorderRadius.circular(AppRadius.xs),
        ),
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: base.copyWith(color: colors.highlightOnMarker),
        ),
      );
    }

    return Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: base.copyWith(
        color: task.done ? colors.textTertiary : colors.textPrimary,
        decoration: task.done ? TextDecoration.lineThrough : null,
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({
    required this.task,
    required this.strings,
    required this.colors,
    this.note,
  });

  final TodayTask task;
  final AppStrings strings;
  final AppSemanticColors colors;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = AppTextStyles.captionRegular.copyWith(
      color: colors.textSecondary,
    );
    final String time = task.time == null
        ? strings.todayTag
        : strings.time(task.time!);
    // 稍后提醒期间用提醒状态代替时间，用户能直接看到还要等到几点。
    final LocalReminder? snooze = task.done
        ? null
        : LocalReminderScope.maybeOf(context)?.snoozeForTask(task.id);

    return Row(
      children: <Widget>[
        if (snooze != null) ...<Widget>[
          Icon(Icons.alarm_on, size: 14, color: colors.textWarning),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              strings.snoozedUntil(
                strings.time(TimeOfDay.fromDateTime(snooze.when)),
              ),
              style: style.copyWith(
                color: colors.textWarning,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ] else if (note != null) ...<Widget>[
          Icon(Icons.error_outline, size: 14, color: colors.textDanger),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              note!,
              style: style.copyWith(
                color: colors.textDanger,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ] else ...<Widget>[
          Icon(Icons.schedule, size: 14, color: colors.textSecondary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(time, style: style, overflow: TextOverflow.ellipsis),
          ),
        ],
        const SizedBox(width: 8),
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: task.projectColorOf(context),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            strings.projectName(task.projectLabel),
            style: style,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (task.metaKind != null) ...<Widget>[
          const SizedBox(width: 8),
          Icon(
            _metaIcon(task.metaKind!),
            size: 14,
            color: colors.textSecondary,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              task.metaKind == TodayMetaKind.repeat
                  ? strings.monthly
                  : (task.metaValue ?? ''),
              style: style,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );
  }

  static IconData _metaIcon(TodayMetaKind kind) => switch (kind) {
    TodayMetaKind.subtasks => Icons.check_circle_outline,
    TodayMetaKind.comments => Icons.chat_bubble_outline,
    TodayMetaKind.repeat => Icons.repeat,
  };
}
