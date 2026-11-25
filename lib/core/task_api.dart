import 'package:dio/dio.dart';
import 'package:flutter/material.dart' show TimeOfDay;

import 'package:anchor_app/core/auth_api.dart';

class ProjectSectionData {
  const ProjectSectionData({
    required this.id,
    required this.name,
    required this.position,
  });

  final String id;
  final String name;
  final int position;

  factory ProjectSectionData.fromJson(Map<String, dynamic> json) =>
      ProjectSectionData(
        id: json['id'] as String,
        name: json['name'] as String,
        position: json['position'] as int? ?? 0,
      );
}

class ProjectData {
  const ProjectData({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.defaultView,
    this.dueOn,
    required this.position,
    required this.memberCount,
    required this.taskCount,
    required this.doneCount,
    required this.sections,
    this.myRole = 'owner',
    this.shared = false,
    this.pendingInviteCount = 0,
  });

  final String id;
  final String name;
  final String icon;
  final String color;
  final String defaultView;
  final DateTime? dueOn;
  final int position;
  final int memberCount;
  final int taskCount;
  final int doneCount;
  final List<ProjectSectionData> sections;

  /// 当前账号在该项目里的角色：owner / editor / viewer。
  final String myRole;

  /// 服务端口径：多人、或被邀请（含仍待接受的邀请）。
  final bool shared;
  final int pendingInviteCount;

  int get openCount => taskCount - doneCount;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'icon': icon,
    'color': color,
    'default_view': defaultView,
    'due_on': dueOn == null ? null : formatApiDate(dueOn!),
    'position': position,
    'member_count': memberCount,
    'task_count': taskCount,
    'done_count': doneCount,
    'sections': <Map<String, dynamic>>[
      for (final ProjectSectionData section in sections)
        <String, dynamic>{
          'id': section.id,
          'name': section.name,
          'position': section.position,
        },
    ],
    'my_role': myRole,
    'shared': shared,
    'pending_invite_count': pendingInviteCount,
  };

  factory ProjectData.fromJson(Map<String, dynamic> json) => ProjectData(
    id: json['id'] as String,
    name: json['name'] as String,
    icon: json['icon'] as String? ?? 'hash',
    color: json['color'] as String? ?? 'blue',
    defaultView: json['default_view'] as String? ?? 'list',
    dueOn: parseApiDate(json['due_on'] as String?),
    position: json['position'] as int? ?? 0,
    memberCount: json['member_count'] as int? ?? 1,
    taskCount: json['task_count'] as int? ?? 0,
    doneCount: json['done_count'] as int? ?? 0,
    sections: (json['sections'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(ProjectSectionData.fromJson)
        .toList(growable: false),
    myRole: json['my_role'] as String? ?? 'owner',
    shared: json['shared'] as bool? ?? false,
    pendingInviteCount: json['pending_invite_count'] as int? ?? 0,
  );
}

class SubtaskData {
  const SubtaskData({
    required this.id,
    required this.title,
    required this.done,
    required this.position,
  });

  final String id;
  final String title;
  final bool done;
  final int position;

  factory SubtaskData.fromJson(Map<String, dynamic> json) => SubtaskData(
    id: json['id'] as String,
    title: json['title'] as String,
    done: json['done'] as bool? ?? false,
    position: json['position'] as int? ?? 0,
  );

  Map<String, dynamic> toPatch() => <String, dynamic>{
    'id': id,
    'title': title,
    'done': done,
  };
}

class TaskRecurrenceStateData {
  const TaskRecurrenceStateData({
    required this.date,
    required this.done,
    required this.skipped,
    this.markedAt,
  });

  final DateTime date;
  final bool done;
  final bool skipped;
  final DateTime? markedAt;

  factory TaskRecurrenceStateData.fromJson(Map<String, dynamic> json) =>
      TaskRecurrenceStateData(
        date: parseApiDate(json['local_date'] as String?)!,
        done: json['status'] == 'done',
        skipped: json['status'] == 'skipped',
        markedAt: DateTime.tryParse(json['marked_at'] as String? ?? ''),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'local_date': formatApiDate(date),
    'status': done ? 'done' : 'skipped',
    'marked_at': markedAt?.toIso8601String(),
  };
}

class TaskData {
  const TaskData({
    required this.id,
    required this.title,
    required this.description,
    this.projectId,
    this.projectName,
    this.projectColor,
    this.sectionId,
    this.sectionName,
    required this.priority,
    required this.done,
    this.completedAt,
    this.skipped = false,
    this.skippedAt,
    this.seriesId,
    this.seriesStartOn,
    this.contextOn,
    this.missedOn,
    this.recurrenceStates = const <TaskRecurrenceStateData>[],
    this.occurrenceOn,
    this.occurrenceIndex,
    required this.triaged,
    this.triagedAt,
    required this.todayGroup,
    required this.isHighlighted,
    this.top3On,
    this.top3Position,
    this.scheduledOn,
    this.scheduledTime,
    this.durationMinutes,
    required this.reminder,
    this.remindAt,
    this.endOn,
    this.dailyReminderTime,
    this.dailyReminds = const <DateTime>[],
    required this.repeatKind,
    required this.repeatWeekdays,
    required this.repeatEnd,
    this.repeatEndOn,
    this.repeatCount,
    required this.labels,
    required this.position,
    required this.subtasks,
    this.assigneeId,
    this.assigneeName,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String description;
  final String? projectId;
  final String? projectName;
  final String? projectColor;
  final String? sectionId;
  final String? sectionName;
  final int priority;
  final bool done;
  final DateTime? completedAt;
  final bool skipped;
  final DateTime? skippedAt;
  final String? seriesId;
  final DateTime? seriesStartOn;
  final DateTime? contextOn;
  final DateTime? missedOn;
  final List<TaskRecurrenceStateData> recurrenceStates;
  final DateTime? occurrenceOn;
  final int? occurrenceIndex;
  final bool triaged;
  final DateTime? triagedAt;
  final String todayGroup;
  final bool isHighlighted;

  /// Top 3 归属日；为空表示不是任何一天的 Top 3。
  final DateTime? top3On;

  /// 当天 Top 3 内的展示顺序（1–3）。
  final int? top3Position;
  final DateTime? scheduledOn;
  final String? scheduledTime;
  final int? durationMinutes;
  final String reminder;

  /// 服务端算好的绝对提醒时刻（UTC），本地系统通知按它排期。
  final DateTime? remindAt;

  /// 区间任务：从 scheduledOn 到 endOn（含）每天都显示这个任务。
  final DateTime? endOn;

  /// 每日提醒时刻；为空时沿用 scheduledTime。
  final String? dailyReminderTime;

  /// 服务端算好的后续每日提醒时刻（不含开始日，开始日仍用 remindAt）。
  final List<DateTime> dailyReminds;
  final String repeatKind;
  final List<int> repeatWeekdays;
  final String repeatEnd;
  final DateTime? repeatEndOn;
  final int? repeatCount;
  final List<String> labels;
  final int position;
  final List<SubtaskData> subtasks;

  /// 共享项目任务的负责人；个人任务通常为空（等于创建者）。
  final String? assigneeId;
  final String? assigneeName;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  TimeOfDay? get scheduledAt {
    final String? value = scheduledTime;
    if (value == null || value.isEmpty) return null;
    final List<String> parts = value.split(':');
    if (parts.length < 2) return null;
    final int? hour = int.tryParse(parts[0]);
    final int? minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  int get subtaskDoneCount =>
      subtasks.where((SubtaskData item) => item.done).length;

  bool get isRecurring => seriesId != null || repeatKind != 'never';

  TaskRecurrenceStateData? recurrenceStateOn(DateTime day) {
    final DateTime target = DateTime(day.year, day.month, day.day);
    for (final TaskRecurrenceStateData state in recurrenceStates) {
      if (state.date == target) return state;
    }
    return null;
  }

  bool doneOn(DateTime day) {
    if (!isRecurring) return done;
    final TaskRecurrenceStateData? state = recurrenceStateOn(day);
    if (state != null) return state.done;
    final DateTime? context = contextOn;
    return context != null &&
        context.year == day.year &&
        context.month == day.month &&
        context.day == day.day &&
        done;
  }

  bool skippedOn(DateTime day) {
    if (!isRecurring) return skipped;
    final TaskRecurrenceStateData? state = recurrenceStateOn(day);
    if (state != null) return state.skipped;
    final DateTime? context = contextOn;
    return context != null &&
        context.year == day.year &&
        context.month == day.month &&
        context.day == day.day &&
        skipped;
  }

  bool _matchesRepeat(DateTime day, DateTime start) => switch (repeatKind) {
    'daily' => true,
    'weekdays' => day.weekday <= DateTime.friday,
    'weekly' => day.weekday == start.weekday,
    'monthly' => day.day == start.day,
    'custom' => repeatWeekdays.contains(day.weekday),
    _ => false,
  };

  int? _occurrenceIndex(DateTime day, DateTime start) {
    if (day.year == start.year &&
        day.month == start.month &&
        day.day == start.day) {
      return 1;
    }
    final int days = _calendarDays(start, day);
    if (days < 0 || !_matchesRepeat(day, start)) return null;
    return switch (repeatKind) {
      'daily' => days + 1,
      'weekly' => days ~/ 7 + 1,
      'monthly' => () {
        int index = 1;
        DateTime cursor = DateTime(start.year, start.month, 1);
        while (cursor.isBefore(day)) {
          cursor = DateTime(cursor.year, cursor.month + 1, 1);
          final DateTime candidate = DateTime(
            cursor.year,
            cursor.month,
            start.day,
          );
          if (candidate.month == cursor.month && !candidate.isAfter(day)) {
            index++;
          }
        }
        return index;
      }(),
      'weekdays' || 'custom' => () {
        final int weeks = days ~/ 7;
        int count = 1;
        count +=
            weeks *
            (repeatKind == 'weekdays' ? 5 : repeatWeekdays.toSet().length);
        DateTime cursor = DateTime(
          start.year,
          start.month,
          start.day + weeks * 7 + 1,
        );
        for (int offset = 0; offset < days % 7; offset++) {
          if (repeatKind == 'weekdays'
              ? cursor.weekday <= DateTime.friday
              : repeatWeekdays.contains(cursor.weekday)) {
            count++;
          }
          cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
        }
        return count;
      }(),
      _ => null,
    };
  }

  static int _calendarDays(DateTime start, DateTime end) => DateTime.utc(
    end.year,
    end.month,
    end.day,
  ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;

  /// 区间任务和重复任务都按各自规则覆盖日期。
  bool coversDay(DateTime day) {
    final DateTime? scheduled = seriesStartOn ?? scheduledOn;
    if (scheduled == null) return false;
    final DateTime target = DateTime(day.year, day.month, day.day);
    final DateTime start = DateTime(
      scheduled.year,
      scheduled.month,
      scheduled.day,
    );
    if (isRecurring) {
      final int? index = _occurrenceIndex(target, start);
      if (index == null) return false;
      final DateTime? endOn = repeatEndOn;
      if (endOn != null && target.isAfter(endOn)) return false;
      return repeatEnd != 'after_count' ||
          repeatCount == null ||
          index <= repeatCount!;
    }
    if (target.isBefore(start)) return false;
    final DateTime? end = endOn;
    if (end == null) return target == start;
    final DateTime last = DateTime(end.year, end.month, end.day);
    return !target.isAfter(last);
  }

  bool isScheduledOn(DateTime day) => coversDay(day);

  TaskData copyWith({
    String? title,
    String? description,
    int? priority,
    bool? done,
    bool? skipped,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? skippedAt,
    bool clearSkippedAt = false,
    String? seriesId,
    DateTime? seriesStartOn,
    DateTime? contextOn,
    DateTime? missedOn,
    bool clearMissedOn = false,
    List<TaskRecurrenceStateData>? recurrenceStates,
    bool? triaged,
    String? todayGroup,
    bool? isHighlighted,
    DateTime? top3On,
    int? top3Position,
    bool clearTop3 = false,
    DateTime? scheduledOn,
    bool clearSchedule = false,
    String? scheduledTime,
    bool clearScheduledTime = false,
    int? durationMinutes,
    String? reminder,
    DateTime? remindAt,
    DateTime? endOn,
    String? dailyReminderTime,
    List<DateTime>? dailyReminds,
    bool clearSpan = false,
    String? repeatKind,
    List<int>? repeatWeekdays,
    String? repeatEnd,
    DateTime? repeatEndOn,
    int? repeatCount,
    List<String>? labels,
    List<SubtaskData>? subtasks,
    String? assigneeId,
    String? assigneeName,
    bool clearAssignee = false,
  }) => TaskData(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    projectId: projectId,
    projectName: projectName,
    projectColor: projectColor,
    sectionId: sectionId,
    sectionName: sectionName,
    priority: priority ?? this.priority,
    done: done ?? this.done,
    completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
    skipped: skipped ?? this.skipped,
    skippedAt: clearSkippedAt ? null : (skippedAt ?? this.skippedAt),
    seriesId: seriesId ?? this.seriesId,
    seriesStartOn: seriesStartOn ?? this.seriesStartOn,
    contextOn: contextOn ?? this.contextOn,
    missedOn: clearMissedOn ? null : (missedOn ?? this.missedOn),
    recurrenceStates: recurrenceStates ?? this.recurrenceStates,
    occurrenceOn: occurrenceOn,
    occurrenceIndex: occurrenceIndex,
    triaged: triaged ?? this.triaged,
    triagedAt: triagedAt,
    todayGroup: todayGroup ?? this.todayGroup,
    isHighlighted: isHighlighted ?? this.isHighlighted,
    top3On: clearTop3 ? null : (top3On ?? this.top3On),
    top3Position: clearTop3 ? null : (top3Position ?? this.top3Position),
    scheduledOn: clearSchedule ? null : (scheduledOn ?? this.scheduledOn),
    scheduledTime: clearScheduledTime
        ? null
        : (scheduledTime ?? this.scheduledTime),
    durationMinutes: durationMinutes ?? this.durationMinutes,
    reminder: reminder ?? this.reminder,
    remindAt: remindAt ?? this.remindAt,
    endOn: clearSpan ? null : (endOn ?? this.endOn),
    dailyReminderTime: clearSpan
        ? null
        : (dailyReminderTime ?? this.dailyReminderTime),
    dailyReminds: clearSpan
        ? const <DateTime>[]
        : (dailyReminds ?? this.dailyReminds),
    repeatKind: repeatKind ?? this.repeatKind,
    repeatWeekdays: repeatWeekdays ?? this.repeatWeekdays,
    repeatEnd: repeatEnd ?? this.repeatEnd,
    repeatEndOn: repeatEndOn ?? this.repeatEndOn,
    repeatCount: repeatCount ?? this.repeatCount,
    labels: labels ?? this.labels,
    position: position,
    subtasks: subtasks ?? this.subtasks,
    assigneeId: clearAssignee ? null : (assigneeId ?? this.assigneeId),
    assigneeName: clearAssignee ? null : (assigneeName ?? this.assigneeName),
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  factory TaskData.fromJson(Map<String, dynamic> json) => TaskData(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String? ?? '',
    projectId: json['project_id'] as String?,
    projectName: json['project_name'] as String?,
    projectColor: json['project_color'] as String?,
    sectionId: json['section_id'] as String?,
    sectionName: json['section_name'] as String?,
    priority: json['priority'] as int? ?? 4,
    done: json['done'] as bool? ?? false,
    completedAt: DateTime.tryParse(json['completed_at'] as String? ?? ''),
    skipped: json['skipped'] as bool? ?? false,
    skippedAt: DateTime.tryParse(json['skipped_at'] as String? ?? ''),
    seriesId: json['series_id'] as String?,
    seriesStartOn: parseApiDate(json['series_start_on'] as String?),
    contextOn: parseApiDate(json['context_on'] as String?),
    missedOn: parseApiDate(json['missed_on'] as String?),
    recurrenceStates: (json['recurrence_states'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(TaskRecurrenceStateData.fromJson)
        .toList(growable: false),
    occurrenceOn: parseApiDate(json['occurrence_on'] as String?),
    occurrenceIndex: json['occurrence_index'] as int?,
    triaged: json['triaged'] as bool? ?? false,
    triagedAt: DateTime.tryParse(json['triaged_at'] as String? ?? ''),
    todayGroup: json['today_group'] as String? ?? 'later',
    isHighlighted: json['is_highlighted'] as bool? ?? false,
    top3On: parseApiDate(json['top3_on'] as String?),
    top3Position: json['top3_position'] as int?,
    scheduledOn: parseApiDate(json['scheduled_on'] as String?),
    scheduledTime: json['scheduled_time'] as String?,
    durationMinutes: json['duration_minutes'] as int?,
    reminder: json['reminder'] as String? ?? 'at_time',
    remindAt: DateTime.tryParse(json['remind_at'] as String? ?? ''),
    endOn: parseApiDate(json['end_on'] as String?),
    dailyReminderTime: json['daily_reminder_time'] as String?,
    dailyReminds: (json['daily_reminds'] as List<dynamic>? ?? const <dynamic>[])
        .map((dynamic item) => DateTime.tryParse(item as String))
        .whereType<DateTime>()
        .toList(growable: false),
    repeatKind: json['repeat_kind'] as String? ?? 'never',
    repeatWeekdays: (json['repeat_weekdays'] as List<dynamic>? ?? const [])
        .whereType<int>()
        .toList(growable: false),
    repeatEnd: json['repeat_end'] as String? ?? 'never',
    repeatEndOn: parseApiDate(json['repeat_end_on'] as String?),
    repeatCount: json['repeat_count'] as int?,
    labels: (json['labels'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList(growable: false),
    position: json['position'] as int? ?? 0,
    subtasks: (json['subtasks'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(SubtaskData.fromJson)
        .toList(growable: false),
    assigneeId: json['assignee_id'] as String?,
    assigneeName: json['assignee_name'] as String?,
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'description': description,
    'project_id': projectId,
    'project_name': projectName,
    'project_color': projectColor,
    'section_id': sectionId,
    'section_name': sectionName,
    'priority': priority,
    'done': done,
    'completed_at': completedAt?.toIso8601String(),
    'skipped': skipped,
    'skipped_at': skippedAt?.toIso8601String(),
    'series_id': seriesId,
    'series_start_on': seriesStartOn == null
        ? null
        : formatApiDate(seriesStartOn!),
    'context_on': contextOn == null ? null : formatApiDate(contextOn!),
    'missed_on': missedOn == null ? null : formatApiDate(missedOn!),
    'recurrence_states': <Map<String, dynamic>>[
      for (final TaskRecurrenceStateData state in recurrenceStates)
        state.toJson(),
    ],
    'occurrence_on': occurrenceOn == null ? null : formatApiDate(occurrenceOn!),
    'occurrence_index': occurrenceIndex,
    'triaged': triaged,
    'triaged_at': triagedAt?.toIso8601String(),
    'today_group': todayGroup,
    'is_highlighted': isHighlighted,
    'top3_on': top3On == null ? null : formatApiDate(top3On!),
    'top3_position': top3Position,
    'scheduled_on': scheduledOn == null ? null : formatApiDate(scheduledOn!),
    'scheduled_time': scheduledTime,
    'duration_minutes': durationMinutes,
    'reminder': reminder,
    'remind_at': remindAt?.toIso8601String(),
    'end_on': endOn == null ? null : formatApiDate(endOn!),
    'daily_reminder_time': dailyReminderTime,
    'daily_reminds': <String>[
      for (final DateTime item in dailyReminds) item.toIso8601String(),
    ],
    'repeat_kind': repeatKind,
    'repeat_weekdays': repeatWeekdays,
    'repeat_end': repeatEnd,
    'repeat_end_on': repeatEndOn == null ? null : formatApiDate(repeatEndOn!),
    'repeat_count': repeatCount,
    'labels': labels,
    'position': position,
    'subtasks': <Map<String, dynamic>>[
      for (final SubtaskData subtask in subtasks)
        <String, dynamic>{
          'id': subtask.id,
          'title': subtask.title,
          'done': subtask.done,
          'position': subtask.position,
        },
    ],
    'assignee_id': assigneeId,
    'assignee_name': assigneeName,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };
}

DateTime? parseApiDate(String? value) {
  if (value == null || value.isEmpty) return null;
  final DateTime? parsed = DateTime.tryParse(value);
  if (parsed == null) return null;
  return DateTime(parsed.year, parsed.month, parsed.day);
}

String formatApiDate(DateTime value) {
  final String month = value.month.toString().padLeft(2, '0');
  final String day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}

String formatApiTime(TimeOfDay value) {
  final String hour = value.hour.toString().padLeft(2, '0');
  final String minute = value.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

/// 档案里的 `09:30` → TimeOfDay；没有或格式不对时为 null。
TimeOfDay? parseClockTime(String? value) {
  if (value == null) return null;
  final List<String> parts = value.split(':');
  if (parts.length < 2) return null;
  final int? hour = int.tryParse(parts[0]);
  final int? minute = int.tryParse(parts[1]);
  if (hour == null ||
      minute == null ||
      hour < 0 ||
      hour > 23 ||
      minute < 0 ||
      minute > 59) {
    return null;
  }
  return TimeOfDay(hour: hour, minute: minute);
}

/// 「当前焦点」的 AI 注解：每条一句人话理由 + 0–2 条整体体检提示。
///
/// 服务端按「用户 + 日期」存一行，理由是 `{task_id: 文案}`，所以这里只做展示，
/// 不参与排序——排序永远是本地规则算出来的。
class Top3Annotations {
  const Top3Annotations({
    this.status = 'idle',
    this.reasons = const <String, String>{},
    this.flags = const <String>[],
  });

  /// idle（没请求过）/ pending（服务端正在生成）/ ready / failed / skipped / disabled。
  final String status;
  final Map<String, String> reasons;

  /// 整体体检提示，例如「三件加起来约 6 小时，今天只剩 90 分钟」。
  final List<String> flags;

  bool get ready => status == 'ready';

  /// 服务端刚认领这一天，稍后再来取。
  bool get pending => status == 'pending';

  static const Top3Annotations none = Top3Annotations();

  factory Top3Annotations.fromJson(Map<String, dynamic> json) {
    final Object? rawReasons = json['reasons'];
    final Object? rawFlags = json['flags'];
    return Top3Annotations(
      status: json['status'] as String? ?? 'idle',
      reasons: rawReasons is Map<dynamic, dynamic>
          ? <String, String>{
              for (final MapEntry<dynamic, dynamic> entry in rawReasons.entries)
                if (entry.value is String)
                  '${entry.key}': entry.value as String,
            }
          : const <String, String>{},
      flags: rawFlags is List<dynamic>
          ? rawFlags.whereType<String>().toList(growable: false)
          : const <String>[],
    );
  }
}

/// 任务接口需要 access token；AuthRepository 负责在 401 时刷新并重放请求。
abstract interface class TaskApi {
  Future<List<ProjectData>> listProjects();

  Future<ProjectData> createProject({
    required String name,
    String icon = 'hash',
    String color = 'blue',
    String defaultView = 'list',
    DateTime? dueOn,
  });

  Future<ProjectData> updateProject(
    String projectId,
    Map<String, dynamic> patch,
  );

  Future<void> deleteProject(String projectId);

  Future<List<TaskData>> listTasks();

  /// 项目内任务（所有成员创建的都返回）；个人页仍用 [listTasks]。
  Future<List<TaskData>> listProjectTasks(String projectId);

  Future<TaskData> createTask(Map<String, dynamic> payload);

  Future<TaskData> updateTask(String taskId, Map<String, dynamic> patch);

  /// 原子替换某一天的 Top 3；[taskIds] 的顺序就是展示顺序，最多 3 个。
  Future<List<TaskData>> setTop3(DateTime day, List<String> taskIds);

  /// 某一天「当前焦点」的 AI 注解；服务端还在生成时 status 为 `pending`。
  Future<Top3Annotations> fetchTop3Annotations(DateTime day);

  Future<void> deleteTask(String taskId, {String scope = 'this'});
}

class DioTaskApi implements TaskApi {
  DioTaskApi(this._session, {String? baseUrl, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl ?? ApiConfig.baseUrl,
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 20),
              headers: const <String, String>{'Accept': 'application/json'},
            ),
          );

  final TaskAccessTokenSource _session;
  final Dio _dio;

  Never _fail(DioException error) {
    final Response<dynamic>? response = error.response;
    final dynamic data = response?.data;
    String? detail;
    String? code;
    String? feature;
    if (data is Map<String, dynamic>) {
      final dynamic raw = data['detail'];
      if (raw is String) {
        detail = raw;
      } else if (raw is Map<String, dynamic> && raw['message'] is String) {
        detail = raw['message'] as String;
        code = raw['code'] as String?;
        feature = raw['feature'] as String?;
      } else if (raw is List<dynamic>) {
        detail = raw
            .whereType<Map<String, dynamic>>()
            .map((Map<String, dynamic> item) => item['msg'])
            .whereType<String>()
            .join('；');
      }
    }
    if (detail == null && error.type != DioExceptionType.badResponse) {
      detail = '网络连接失败，请稍后重试';
    }
    throw ApiException(
      statusCode: response?.statusCode,
      detail: detail,
      code: code,
      feature: feature,
    );
  }

  Future<Response<dynamic>> _authorized(
    Future<Response<dynamic>> Function(String token) send,
  ) => _session.withAccessToken((String token) async {
    try {
      return await send(token);
    } on DioException catch (error) {
      _fail(error);
    }
  });

  Options _auth(String token) =>
      Options(headers: <String, String>{'Authorization': 'Bearer $token'});

  @override
  Future<List<ProjectData>> listProjects() async {
    final Response<dynamic> response = await _authorized(
      (String token) =>
          _dio.get<dynamic>('/app/projects', options: _auth(token)),
    );
    final dynamic data = response.data;
    final List<dynamic> items = data is Map<String, dynamic>
        ? (data['items'] as List<dynamic>? ?? const <dynamic>[])
        : data as List<dynamic>? ?? const <dynamic>[];
    return items
        .whereType<Map<String, dynamic>>()
        .map(ProjectData.fromJson)
        .toList(growable: false);
  }

  @override
  Future<ProjectData> createProject({
    required String name,
    String icon = 'hash',
    String color = 'blue',
    String defaultView = 'list',
    DateTime? dueOn,
  }) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/projects',
        data: <String, dynamic>{
          'name': name,
          'icon': icon,
          'color': color,
          'default_view': defaultView,
          if (dueOn != null) 'due_on': formatApiDate(dueOn),
        },
        options: _auth(token),
      ),
    );
    return ProjectData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<ProjectData> updateProject(
    String projectId,
    Map<String, dynamic> patch,
  ) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.patch<dynamic>(
        '/app/projects/$projectId',
        data: patch,
        options: _auth(token),
      ),
    );
    return ProjectData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> deleteProject(String projectId) async {
    await _authorized(
      (String token) => _dio.delete<dynamic>(
        '/app/projects/$projectId',
        options: _auth(token),
      ),
    );
  }

  @override
  Future<List<TaskData>> listTasks() async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.get<dynamic>(
        '/app/tasks',
        queryParameters: <String, dynamic>{'limit': 500},
        options: _auth(token),
      ),
    );
    return _taskList(response.data);
  }

  @override
  Future<List<TaskData>> listProjectTasks(String projectId) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.get<dynamic>(
        '/app/tasks',
        queryParameters: <String, dynamic>{
          'project_id': projectId,
          'limit': 500,
        },
        options: _auth(token),
      ),
    );
    return _taskList(response.data);
  }

  static List<TaskData> _taskList(dynamic data) {
    final List<dynamic> items = data is Map<String, dynamic>
        ? (data['items'] as List<dynamic>? ?? const <dynamic>[])
        : data as List<dynamic>? ?? const <dynamic>[];
    return items
        .whereType<Map<String, dynamic>>()
        .map(TaskData.fromJson)
        .toList(growable: false);
  }

  @override
  Future<TaskData> createTask(Map<String, dynamic> payload) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/tasks',
        data: payload,
        options: _auth(token),
      ),
    );
    return TaskData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<TaskData> updateTask(String taskId, Map<String, dynamic> patch) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.patch<dynamic>(
        '/app/tasks/$taskId',
        data: patch,
        options: _auth(token),
      ),
    );
    return TaskData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<List<TaskData>> setTop3(DateTime day, List<String> taskIds) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.put<dynamic>(
        '/app/top3',
        data: <String, dynamic>{
          'date': formatApiDate(day),
          'task_ids': taskIds,
        },
        options: _auth(token),
      ),
    );
    final Map<String, dynamic> body = response.data as Map<String, dynamic>;
    return (body['items'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(TaskData.fromJson)
        .toList(growable: false);
  }

  @override
  Future<Top3Annotations> fetchTop3Annotations(DateTime day) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.get<dynamic>(
        '/app/top3/annotations',
        queryParameters: <String, dynamic>{'date': formatApiDate(day)},
        options: _auth(token),
      ),
    );
    final Object? body = response.data;
    if (body is! Map<String, dynamic>) return Top3Annotations.none;
    return Top3Annotations.fromJson(body);
  }

  @override
  Future<void> deleteTask(String taskId, {String scope = 'this'}) async {
    await _authorized(
      (String token) => _dio.delete<dynamic>(
        '/app/tasks/$taskId',
        queryParameters: scope == 'this'
            ? null
            : <String, dynamic>{'scope': scope},
        options: _auth(token),
      ),
    );
  }
}

/// AuthRepository 实现该接口，保证任务请求也走单飞刷新。
abstract interface class TaskAccessTokenSource {
  Future<T> withAccessToken<T>(Future<T> Function(String accessToken) call);
}
