import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/today/today_task.dart';

/// TaskData ↔ TaskDetail / TodayTask 的映射。
///
/// Today 与 Calendar 共用同一套详情页，两边都需要把后端任务翻译成
/// [TaskDetail]、再把保存结果翻译回 PATCH，所以放在这里而不是某一页里。

TaskPriority priorityFromValue(int value) =>
    TaskPriority.values[(value - 1).clamp(0, 3)];

ReminderOption reminderFromWire(String? wire) => switch (wire) {
  'none' => ReminderOption.none,
  'at_time' => ReminderOption.atTime,
  'ten_minutes_before' => ReminderOption.tenMinutesBefore,
  'one_hour_before' => ReminderOption.oneHourBefore,
  _ => ReminderOption.atTime,
};

TimeOfDay? timeFromWire(String? value) {
  if (value == null) return null;
  final List<String> parts = value.split(':');
  if (parts.length < 2) return null;
  final int? hour = int.tryParse(parts[0]);
  final int? minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  return TimeOfDay(hour: hour, minute: minute);
}

String? timeToWire(TimeOfDay? value) =>
    value == null ? null : formatApiTime(value);

String reminderToWire(ReminderOption reminder) => reminder.apiValue;

RepeatSetting repeatFromData(TaskData data) => RepeatSetting(
  kind: switch (data.repeatKind) {
    'daily' => RepeatKind.daily,
    'weekdays' => RepeatKind.weekdays,
    'weekly' => RepeatKind.weekly,
    'monthly' => RepeatKind.monthly,
    'custom' => RepeatKind.custom,
    _ => RepeatKind.never,
  },
  weekdays: data.repeatWeekdays.isEmpty
      ? const <int>{1, 2, 3, 4, 5}
      : data.repeatWeekdays.toSet(),
  end: switch (data.repeatEnd) {
    'on_date' => RepeatEnd.onDate,
    'after_count' => RepeatEnd.afterCount,
    _ => RepeatEnd.never,
  },
  endOn: data.repeatEndOn,
  count: data.repeatCount ?? 10,
);

TaskDetail detailFromData(
  TaskData data, {
  TimeOfDay? fallbackTime,
  DateTime? on,
}) => TaskDetail(
  id: data.id,
  titleKey: data.title,
  descriptionKey: data.description,
  date: data.scheduledOn,
  time: data.scheduledAt ?? fallbackTime,
  durationMinutes: data.durationMinutes ?? 60,
  reminder: reminderFromWire(data.reminder),
  endDate: data.endOn,
  dailyReminderTime: timeFromWire(data.dailyReminderTime),
  priority: priorityFromValue(data.priority),
  labels: data.labels,
  subtasks: <TaskSubtask>[
    for (final SubtaskData subtask in data.subtasks)
      TaskSubtask(id: subtask.id, key: subtask.title, done: subtask.done),
  ],
  repeat: repeatFromData(data),
  done: on == null ? data.done : data.doneOn(on),
  isHighlighted: data.isHighlighted,
);

/// 保存时回写的完整 PATCH；[fallbackDate] 是重复任务结束日期的兜底。
Map<String, dynamic> detailPatch(
  TaskDetail detail, {
  required DateTime fallbackDate,
  required AppStrings strings,
}) {
  final bool hasDate = detail.date != null;
  final bool isRepeat = hasDate && detail.repeat.kind != RepeatKind.never;
  final bool isSpan = hasDate && !isRepeat && detail.endDate != null;
  final RepeatSetting repeat = isRepeat ? detail.repeat : const RepeatSetting();
  return <String, dynamic>{
    'title': strings.taskTitle(detail.titleKey).trim(),
    'description': detail.descriptionKey.isEmpty
        ? ''
        : strings.taskDetailText(detail.descriptionKey),
    'scheduled_on': hasDate ? formatApiDate(detail.date!) : null,
    'scheduled_time': hasDate && detail.time != null
        ? formatApiTime(detail.time!)
        : null,
    'duration_minutes': detail.durationMinutes,
    'reminder': hasDate ? reminderToWire(detail.reminder) : 'none',
    'end_on': isSpan ? formatApiDate(detail.endDate!) : null,
    'daily_reminder_time': isSpan ? timeToWire(detail.dailyReminderTime) : null,
    'priority': detail.priority.index + 1,
    'is_highlighted': detail.isHighlighted,
    'labels': detail.labels,
    'repeat_kind': repeat.kind.name,
    'repeat_weekdays': repeat.apiWeekdays,
    'repeat_end': repeat.apiEnd,
    'repeat_end_on': repeat.end == RepeatEnd.onDate
        ? formatApiDate(
            repeat.endOn ??
                (detail.date ?? fallbackDate).add(const Duration(days: 30)),
          )
        : null,
    'repeat_count': repeat.apiCount,
    'done': detail.done,
    'subtasks': <Map<String, dynamic>>[
      for (final TaskSubtask subtask in detail.subtasks)
        <String, dynamic>{
          'id': ?subtask.id,
          'title': strings.taskDetailText(subtask.key),
          'done': subtask.done,
        },
    ],
  };
}

/// 日历里没有 Today 的分组概念，统一落到 later；项目色点交给任务数据。
TodayTask todayTaskFromData(
  TaskData data, {
  TodayGroup group = TodayGroup.later,
  DateTime? on,
}) {
  final int subtaskTotal = data.subtasks.length;
  final DateTime? day = on;
  return TodayTask(
    id: data.id,
    titleKey: data.title,
    group: group,
    project: TodayProject.inbox,
    projectName: data.projectName,
    projectColor: data.projectColor,
    time: data.scheduledAt,
    priority: TodayPriority.values[(data.priority - 1).clamp(0, 3)],
    done: day == null ? data.done : data.doneOn(day),
    highlighted: data.isHighlighted,
    metaKind: subtaskTotal > 0
        ? TodayMetaKind.subtasks
        : (data.repeatKind == 'never' ? null : TodayMetaKind.repeat),
    metaValue: subtaskTotal > 0
        ? '${data.subtaskDoneCount}/$subtaskTotal'
        : null,
  );
}
