import 'package:flutter/material.dart' show TimeOfDay;

import '../../core/app_strings.dart';
import '../../core/task_api.dart';

/// Top 3 推荐的四个分层，严格按顺序取用，不做加权总分。
enum Top3Tier { overdue, timedToday, dueToday, advance }

class Top3Suggestion {
  const Top3Suggestion({
    required this.task,
    required this.tier,
    this.overdueDays = 0,
    this.advanceDays,
    this.missedDays = 0,
  });

  final TaskData task;
  final Top3Tier tier;

  /// 逾期天数（仅 [Top3Tier.overdue]）。
  final int overdueDays;

  /// 还有几天到期（仅 [Top3Tier.advance]）；无日期任务为 null。
  final int? advanceDays;

  /// 重复任务最近一次未完成距今几天；0 表示没有漏记。
  final int missedDays;

  /// 一句话入选理由，直接展示在弹窗和空态推荐里。
  String reason(AppStrings strings) {
    if (missedDays > 0) return strings.top3ReasonMissed(missedDays);
    switch (tier) {
      case Top3Tier.overdue:
        return strings.top3ReasonOverdue(overdueDays);
      case Top3Tier.timedToday:
        final TimeOfDay? at = task.scheduledAt;
        return strings.top3ReasonTimed(at == null ? '' : strings.top3Clock(at));
      case Top3Tier.dueToday:
        return task.priority < 4
            ? strings.top3ReasonPriority(task.priority)
            : strings.top3ReasonDueToday;
      case Top3Tier.advance:
        final int? days = advanceDays;
        if (days == null) return strings.top3ReasonAdvanceUnscheduled;
        return strings.top3ReasonAdvanceIn(days);
    }
  }
}

DateTime _dayOf(DateTime value) => DateTime(value.year, value.month, value.day);

int _priorityRank(TaskData task) => task.priority.clamp(1, 4);

/// 重复任务作为「日常锚点」在同层里优先。
int _repeatRank(TaskData task) =>
    task.repeatKind != 'never' || task.seriesId != null ? 0 : 1;

int _timeRank(TaskData task) {
  final TimeOfDay? at = task.scheduledAt;
  if (at == null) return 24 * 60;
  return at.hour * 60 + at.minute;
}

int _tieBreak(TaskData a, TaskData b) {
  final int byPriority = _priorityRank(a).compareTo(_priorityRank(b));
  if (byPriority != 0) return byPriority;
  final int byTime = _timeRank(a).compareTo(_timeRank(b));
  if (byTime != 0) return byTime;
  final int byRepeat = _repeatRank(a).compareTo(_repeatRank(b));
  if (byRepeat != 0) return byRepeat;
  return a.position.compareTo(b.position);
}

/// 分层生成 Top 3 推荐：
/// 1. 逾期未完成（逾期越久越前）
/// 2. 今天有固定时刻（时间越早越前）
/// 3. 今天到期但无时刻（P1→P4）
/// 4. 不在今天但可提前推进（未来 7 天 / 无日期，用于填空槽）
List<Top3Suggestion> buildTop3Suggestions({
  required List<TaskData> tasks,
  required DateTime today,
  Set<String> excludeIds = const <String>{},
  int limit = 3,
}) {
  final DateTime day = _dayOf(today);
  final DateTime horizon = day.add(const Duration(days: 7));
  final List<Top3Suggestion> overdue = <Top3Suggestion>[];
  final List<Top3Suggestion> timedToday = <Top3Suggestion>[];
  final List<Top3Suggestion> dueToday = <Top3Suggestion>[];
  final List<Top3Suggestion> advance = <Top3Suggestion>[];
  final Set<String> seen = <String>{};

  for (final TaskData task in tasks) {
    if (task.doneOn(day) ||
        task.skippedOn(day) ||
        excludeIds.contains(task.id)) {
      continue;
    }
    if (seen.contains(task.id)) continue;

    final int missedDays = task.isRecurring && task.missedOn != null
        ? day.difference(_dayOf(task.missedOn!)).inDays.clamp(0, 366)
        : 0;
    final DateTime? start = task.scheduledOn;
    final DateTime? end = task.endOn ?? start;
    final bool overdueTask =
        !task.isRecurring && end != null && _dayOf(end).isBefore(day);
    if (overdueTask) {
      seen.add(task.id);
      overdue.add(
        Top3Suggestion(
          task: task,
          tier: Top3Tier.overdue,
          overdueDays: day.difference(_dayOf(end)).inDays,
        ),
      );
      continue;
    }

    if (task.coversDay(day)) {
      seen.add(task.id);
      if (task.scheduledAt != null) {
        timedToday.add(
          Top3Suggestion(
            task: task,
            tier: Top3Tier.timedToday,
            missedDays: missedDays,
          ),
        );
      } else {
        dueToday.add(
          Top3Suggestion(
            task: task,
            tier: Top3Tier.dueToday,
            missedDays: missedDays,
          ),
        );
      }
      continue;
    }

    if (start == null) {
      seen.add(task.id);
      advance.add(Top3Suggestion(task: task, tier: Top3Tier.advance));
      continue;
    }
    final DateTime startDay = _dayOf(start);
    if (startDay.isAfter(day) && !startDay.isAfter(horizon)) {
      seen.add(task.id);
      advance.add(
        Top3Suggestion(
          task: task,
          tier: Top3Tier.advance,
          advanceDays: startDay.difference(day).inDays,
        ),
      );
    }
  }

  overdue.sort((Top3Suggestion a, Top3Suggestion b) {
    final int byDays = b.overdueDays.compareTo(a.overdueDays);
    if (byDays != 0) return byDays;
    return _tieBreak(a.task, b.task);
  });
  timedToday.sort((Top3Suggestion a, Top3Suggestion b) {
    final int byTime = _timeRank(a.task).compareTo(_timeRank(b.task));
    if (byTime != 0) return byTime;
    return _tieBreak(a.task, b.task);
  });
  dueToday.sort(
    (Top3Suggestion a, Top3Suggestion b) => _tieBreak(a.task, b.task),
  );
  advance.sort((Top3Suggestion a, Top3Suggestion b) {
    final int aDays = a.advanceDays ?? 999;
    final int bDays = b.advanceDays ?? 999;
    final int byDays = aDays.compareTo(bDays);
    if (byDays != 0) return byDays;
    return _tieBreak(a.task, b.task);
  });

  final List<Top3Suggestion> ordered = <Top3Suggestion>[
    ...overdue,
    ...timedToday,
    ...dueToday,
    ...advance,
  ];
  return ordered.take(limit).toList(growable: false);
}
