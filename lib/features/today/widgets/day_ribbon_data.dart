import 'package:flutter/material.dart';

import 'package:anchor_app/core/focus_api.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';

/// 「你的一天」时间条的一块。位置与宽度由真实开始 / 结束时间算出来，
/// 不再是设计稿里的固定比例。
enum DayRibbonKind { meeting, focus, task }

class DayRibbonBlock {
  const DayRibbonBlock({
    required this.start,
    required this.end,
    required this.kind,
  });

  final DateTime start;
  final DateTime end;
  final DayRibbonKind kind;

  int get minutes => end.difference(start).inMinutes;
}

/// 会议没有独立的数据源，用任务标签区分：带 meeting / 会议 标签的任务
/// 在时间条上画成会议色，其余任务画成任务色。
const Set<String> dayRibbonMeetingLabels = <String>{
  'meeting',
  'meetings',
  '会议',
  '开会',
  '例会',
};

bool isMeetingTask(TaskData task) => task.labels.any(
  (String label) => dayRibbonMeetingLabels.contains(label.trim().toLowerCase()),
);

class DayRibbonData {
  const DayRibbonData({
    required this.windowStart,
    required this.windowEnd,
    required this.now,
    required this.blocks,
    required this.freeMinutes,
    required this.focusMinutes,
    required this.meetingCount,
    required this.taskCount,
  });

  final DateTime windowStart;
  final DateTime windowEnd;
  final DateTime now;
  final List<DayRibbonBlock> blocks;

  /// 「空档」= 现在到下班之间还没有被任务 / 专注占用的分钟数。
  final int freeMinutes;

  /// 时间条上专注块的总分钟数（今日已完成的专注会话）。
  final int focusMinutes;
  final int meetingCount;
  final int taskCount;

  bool get isEmpty => blocks.isEmpty;

  /// 现在在时间条里的位置（0–1）；不在工作时间范围内时为 null。
  double? get nowFraction {
    final int total = windowEnd.difference(windowStart).inMinutes;
    if (total <= 0) return null;
    if (now.isBefore(windowStart) || now.isAfter(windowEnd)) return null;
    return now.difference(windowStart).inMinutes / total;
  }

  double fractionOf(DateTime moment) {
    final int total = windowEnd.difference(windowStart).inMinutes;
    if (total <= 0) return 0;
    return moment.difference(windowStart).inMinutes / total;
  }
}

/// 把真实任务与今日专注会话压进工作时间的轨道里。
///
/// - 任务的时长取 `durationMinutes`，没有时按 30 分钟（和日历一致）。
/// - 专注会话只有完成时刻与分钟数，块从「完成时刻 − 分钟」画到完成时刻。
/// - 落在工作时间之外的块会被裁掉；完全在范围外的直接忽略。
DayRibbonData buildDayRibbon({
  required DateTime now,
  required Iterable<TaskData> tasks,
  required List<FocusSessionData> focusSessions,
  required TimeOfDay workStart,
  required TimeOfDay workEnd,
  int defaultTaskMinutes = 30,
}) {
  final DateTime day = DateTime(now.year, now.month, now.day);
  final DateTime windowStart = DateTime(
    day.year,
    day.month,
    day.day,
    workStart.hour,
    workStart.minute,
  );
  DateTime windowEnd = DateTime(
    day.year,
    day.month,
    day.day,
    workEnd.hour,
    workEnd.minute,
  );
  if (!windowEnd.isAfter(windowStart)) {
    windowEnd = windowStart.add(const Duration(hours: 1));
  }

  final List<DayRibbonBlock> blocks = <DayRibbonBlock>[];

  for (final TaskData task in tasks) {
    final DateTime? on = task.scheduledOn;
    final TimeOfDay? at = task.scheduledAt;
    if (on == null || at == null || !isSameDay(on, day)) continue;
    final DateTime start = DateTime(
      day.year,
      day.month,
      day.day,
      at.hour,
      at.minute,
    );
    final int minutes = (task.durationMinutes ?? defaultTaskMinutes).clamp(
      1,
      12 * 60,
    );
    final DayRibbonBlock? block = _clip(
      start,
      start.add(Duration(minutes: minutes)),
      windowStart,
      windowEnd,
      isMeetingTask(task) ? DayRibbonKind.meeting : DayRibbonKind.task,
    );
    if (block != null) blocks.add(block);
  }

  for (final FocusSessionData session in focusSessions) {
    final DateTime end = session.completedAt;
    if (!isSameDay(end, day) || session.minutes <= 0) continue;
    final DayRibbonBlock? block = _clip(
      end.subtract(Duration(minutes: session.minutes)),
      end,
      windowStart,
      windowEnd,
      DayRibbonKind.focus,
    );
    if (block != null) blocks.add(block);
  }

  blocks.sort((DayRibbonBlock a, DayRibbonBlock b) => a.start.compareTo(b.start));

  int focusMinutes = 0;
  int meetingCount = 0;
  int taskCount = 0;
  for (final DayRibbonBlock block in blocks) {
    switch (block.kind) {
      case DayRibbonKind.focus:
        focusMinutes += block.minutes;
      case DayRibbonKind.meeting:
        meetingCount++;
      case DayRibbonKind.task:
        taskCount++;
    }
  }

  final DateTime freeFrom = now.isAfter(windowStart) ? now : windowStart;
  final int freeMinutes = freeFrom.isBefore(windowEnd)
      ? windowEnd.difference(freeFrom).inMinutes -
            _busyMinutes(blocks, freeFrom, windowEnd)
      : 0;

  return DayRibbonData(
    windowStart: windowStart,
    windowEnd: windowEnd,
    now: now,
    blocks: blocks,
    freeMinutes: freeMinutes < 0 ? 0 : freeMinutes,
    focusMinutes: focusMinutes,
    meetingCount: meetingCount,
    taskCount: taskCount,
  );
}

DayRibbonBlock? _clip(
  DateTime start,
  DateTime end,
  DateTime windowStart,
  DateTime windowEnd,
  DayRibbonKind kind,
) {
  final DateTime clippedStart = start.isBefore(windowStart) ? windowStart : start;
  final DateTime clippedEnd = end.isAfter(windowEnd) ? windowEnd : end;
  if (!clippedEnd.isAfter(clippedStart)) return null;
  return DayRibbonBlock(start: clippedStart, end: clippedEnd, kind: kind);
}

/// 合并重叠区间后求忙碌分钟，避免任务与专注重叠时把空档扣两次。
int _busyMinutes(
  List<DayRibbonBlock> blocks,
  DateTime from,
  DateTime to,
) {
  final List<List<DateTime>> ranges = <List<DateTime>>[
    for (final DayRibbonBlock block in blocks)
      <DateTime>[
        block.start.isAfter(from) ? block.start : from,
        block.end.isBefore(to) ? block.end : to,
      ],
  ]..sort((List<DateTime> a, List<DateTime> b) => a[0].compareTo(b[0]));

  int busy = 0;
  DateTime? cursorStart;
  DateTime? cursorEnd;
  for (final List<DateTime> range in ranges) {
    if (!range[1].isAfter(range[0])) continue;
    if (cursorEnd == null || range[0].isAfter(cursorEnd)) {
      if (cursorStart != null && cursorEnd != null) {
        busy += cursorEnd.difference(cursorStart).inMinutes;
      }
      cursorStart = range[0];
      cursorEnd = range[1];
    } else if (range[1].isAfter(cursorEnd)) {
      cursorEnd = range[1];
    }
  }
  if (cursorStart != null && cursorEnd != null) {
    busy += cursorEnd.difference(cursorStart).inMinutes;
  }
  return busy;
}
