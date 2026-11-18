import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/focus_api.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';
import 'package:anchor_app/features/today/widgets/day_ribbon_data.dart';

final DateTime _day = DateTime(2026, 11, 17);

TaskData _task(
  String id, {
  String? scheduledTime,
  int? durationMinutes,
  List<String> labels = const <String>[],
}) => TaskData(
  id: id,
  title: id,
  description: '',
  priority: 4,
  done: false,
  triaged: true,
  todayGroup: 'later',
  isHighlighted: false,
  scheduledOn: _day,
  scheduledTime: scheduledTime,
  durationMinutes: durationMinutes,
  reminder: 'ten_minutes_before',
  remindAtPlace: false,
  repeatKind: 'never',
  repeatWeekdays: const <int>[],
  repeatEnd: 'never',
  labels: labels,
  position: 0,
  subtasks: const <SubtaskData>[],
);

void main() {
  test('空数据：只有轨道，空档 = 现在到下班', () {
    final DayRibbonData data = buildDayRibbon(
      now: DateTime(2026, 11, 17, 10),
      tasks: const <TaskData>[],
      focusSessions: const <FocusSessionData>[],
      workStart: const TimeOfDay(hour: 9, minute: 0),
      workEnd: const TimeOfDay(hour: 18, minute: 0),
    );

    expect(data.blocks, isEmpty);
    expect(data.freeMinutes, 8 * 60);
    expect(data.focusMinutes, 0);
    expect(data.meetingCount, 0);
    expect(data.taskCount, 0);
    expect(data.nowFraction, closeTo(1 / 9, 1e-9));
  });

  test('标签 meeting 的任务画成会议，其余任务画成任务块', () {
    final DayRibbonData data = buildDayRibbon(
      now: DateTime(2026, 11, 17, 11),
      tasks: <TaskData>[
        _task('standup', scheduledTime: '10:00', durationMinutes: 30),
        _task(
          'sync',
          scheduledTime: '14:00',
          durationMinutes: 60,
          labels: const <String>['会议'],
        ),
      ],
      focusSessions: const <FocusSessionData>[],
      workStart: const TimeOfDay(hour: 9, minute: 0),
      workEnd: const TimeOfDay(hour: 18, minute: 0),
    );

    expect(data.blocks.map((DayRibbonBlock b) => b.kind), <DayRibbonKind>[
      DayRibbonKind.task,
      DayRibbonKind.meeting,
    ]);
    expect(data.taskCount, 1);
    expect(data.meetingCount, 1);
    // 空档从「现在」11:00 算到下班，只扣掉 14:00 的会议。
    expect(data.freeMinutes, 7 * 60 - 60);
  });

  test('专注会话按完成时刻往前推 minutes，重叠时不重复扣空档', () {
    final DayRibbonData data = buildDayRibbon(
      now: DateTime(2026, 11, 17, 11),
      tasks: <TaskData>[
        _task('deep', scheduledTime: '11:10', durationMinutes: 40),
      ],
      focusSessions: <FocusSessionData>[
        FocusSessionData(
          id: 'f1',
          minutes: 25,
          completedAt: DateTime(2026, 11, 17, 11, 35),
        ),
      ],
      workStart: const TimeOfDay(hour: 9, minute: 0),
      workEnd: const TimeOfDay(hour: 18, minute: 0),
    );

    expect(data.blocks.map((DayRibbonBlock b) => b.kind), <DayRibbonKind>[
      DayRibbonKind.task,
      DayRibbonKind.focus,
    ]);
    expect(data.focusMinutes, 25);
    // 11:10–11:50 与 11:10–11:35 合并后只占 40 分钟。
    expect(data.freeMinutes, 7 * 60 - 40);
  });

  test('任务超出工作时间时窗口自动扩展，块全部保留', () {
    final DayRibbonData data = buildDayRibbon(
      now: DateTime(2026, 11, 17, 9, 30),
      tasks: <TaskData>[
        _task('early', scheduledTime: '06:00', durationMinutes: 30),
        _task('late', scheduledTime: '20:00', durationMinutes: 30),
        _task('edge', scheduledTime: '17:40', durationMinutes: 60),
      ],
      focusSessions: const <FocusSessionData>[],
      workStart: const TimeOfDay(hour: 9, minute: 0),
      workEnd: const TimeOfDay(hour: 18, minute: 0),
    );

    expect(data.windowStart, DateTime(2026, 11, 17, 6));
    expect(data.windowEnd, DateTime(2026, 11, 17, 20, 30));
    expect(data.blocks, hasLength(3));
    expect(data.taskCount, 3);
    // 空档从 9:30 到最晚任务结束 20:30，扣掉 17:40–18:40 与 20:00–20:30。
    expect(data.freeMinutes, 11 * 60 - 60 - 30);
  });

  test('早上 4 点与晚上 11 点的任务都会把窗口撑开', () {
    final DayRibbonData data = buildDayRibbon(
      now: DateTime(2026, 11, 17, 10),
      tasks: <TaskData>[
        _task('dawn', scheduledTime: '04:00', durationMinutes: 60),
        _task('night', scheduledTime: '23:00', durationMinutes: 30),
      ],
      focusSessions: const <FocusSessionData>[],
      workStart: const TimeOfDay(hour: 9, minute: 0),
      workEnd: const TimeOfDay(hour: 20, minute: 0),
    );

    expect(data.windowStart, DateTime(2026, 11, 17, 4));
    expect(data.windowEnd, DateTime(2026, 11, 17, 23, 30));
    expect(data.blocks.map((DayRibbonBlock b) => b.start), <DateTime>[
      DateTime(2026, 11, 17, 4),
      DateTime(2026, 11, 17, 23),
    ]);
    expect(data.taskCount, 2);
  });

  test('刻度一定包含结束时间（9–20 点不会只到 19 点）', () {
    final DayRibbonData data = buildDayRibbon(
      now: DateTime(2026, 11, 17, 10),
      tasks: const <TaskData>[],
      focusSessions: const <FocusSessionData>[],
      workStart: const TimeOfDay(hour: 9, minute: 0),
      workEnd: const TimeOfDay(hour: 20, minute: 0),
    );

    expect(data.tickMarks.first, DateTime(2026, 11, 17, 9));
    expect(data.tickMarks.last, DateTime(2026, 11, 17, 20));
    expect(
      data.tickMarks.map((DateTime tick) => tick.hour),
      containsAll(<int>[9, 11, 13, 15, 17, 19, 20]),
    );
  });

  test('日历时间轴跟随档案工作时间，至少显示 8 小时', () {
    final CalendarStore store = CalendarStore(
      clock: () => DateTime(2026, 11, 17, 10),
    );
    addTearDown(store.dispose);

    store.setHourRange(9, 18);
    expect(store.firstHour, 8);
    expect(store.lastHour, 19);

    store.setHourRange(6, 23);
    expect(store.firstHour, 5);
    expect(store.lastHour, 24);

    store.setHourRange(14, 15);
    expect(store.lastHour - store.firstHour, greaterThanOrEqualTo(8));
  });
}
