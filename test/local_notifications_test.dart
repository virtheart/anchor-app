import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/local_notifications.dart';
import 'package:anchor_app/core/task_api.dart';

TaskData _task(
  String id, {
  DateTime? remindAt,
  bool done = false,
  bool skipped = false,
}) => TaskData(
  id: id,
  title: 'Task $id',
  description: '',
  priority: 3,
  done: done,
  skipped: skipped,
  triaged: true,
  todayGroup: 'later',
  isHighlighted: false,
  reminder: 'ten_minutes_before',
  remindAtPlace: false,
  remindAt: remindAt,
  repeatKind: 'never',
  repeatWeekdays: const <int>[],
  repeatEnd: 'never',
  labels: const <String>[],
  position: 0,
  subtasks: const <SubtaskData>[],
);

void main() {
  final DateTime now = DateTime(2026, 11, 17, 9, 0);
  String body(TaskData task) => 'body ${task.id}';

  test('关闭提醒时不排任何系统通知', () {
    final List<LocalReminder> planned = planLocalReminders(
      <TaskData>[_task('a', remindAt: DateTime(2026, 11, 17, 10))],
      now: now,
      enabled: false,
      quietHours: false,
      body: body,
    );
    expect(planned, isEmpty);
  });

  test('跳过已完成、已跳过、没有提醒时刻和已经过期的任务', () {
    final List<LocalReminder> planned = planLocalReminders(
      <TaskData>[
        _task('done', remindAt: DateTime(2026, 11, 17, 10), done: true),
        _task('skipped', remindAt: DateTime(2026, 11, 17, 11), skipped: true),
        _task('none'),
        _task('past', remindAt: DateTime(2026, 11, 17, 8, 59)),
        _task('later', remindAt: DateTime(2026, 11, 17, 12)),
        _task('sooner', remindAt: DateTime(2026, 11, 17, 10)),
      ],
      now: now,
      enabled: true,
      quietHours: false,
      body: body,
    );

    expect(planned.map((LocalReminder item) => item.taskId).toList(), <String>[
      'sooner',
      'later',
    ]);
    expect(planned.first.body, 'body sooner');
  });

  test('免打扰时段顺延到 8:00', () {
    expect(
      quietAdjusted(DateTime(2026, 11, 17, 23, 15)),
      DateTime(2026, 11, 18, 8),
    );
    expect(
      quietAdjusted(DateTime(2026, 11, 17, 6, 30)),
      DateTime(2026, 11, 17, 8),
    );
    expect(
      quietAdjusted(DateTime(2026, 11, 17, 8, 0)),
      DateTime(2026, 11, 17, 8, 0),
    );
    expect(
      quietAdjusted(DateTime(2026, 11, 17, 12, 30)),
      DateTime(2026, 11, 17, 12, 30),
    );
  });

  test('免打扰时段支持服务端下发的自定义窗口', () {
    expect(
      quietAdjusted(DateTime(2026, 11, 17, 23, 30), startHour: 23, endHour: 7),
      DateTime(2026, 11, 18, 7),
    );
    expect(
      quietAdjusted(DateTime(2026, 11, 17, 13, 30), startHour: 13, endHour: 14),
      DateTime(2026, 11, 17, 14),
    );
    expect(
      quietAdjusted(DateTime(2026, 11, 17, 12, 30), startHour: 13, endHour: 14),
      DateTime(2026, 11, 17, 12, 30),
    );
  });

  test('免打扰关闭时保留原提醒时刻', () {
    final List<LocalReminder> planned = planLocalReminders(
      <TaskData>[_task('late', remindAt: DateTime(2026, 11, 17, 23))],
      now: now,
      enabled: true,
      quietHours: false,
      body: body,
    );
    expect(planned.single.when, DateTime(2026, 11, 17, 23));
  });

  test('最多只排最近 50 条，且同一任务 id 稳定可复现', () {
    final List<TaskData> tasks = <TaskData>[
      for (int i = 0; i < 80; i++)
        _task('task-$i', remindAt: now.add(Duration(minutes: i + 1))),
    ];
    final List<LocalReminder> planned = planLocalReminders(
      tasks,
      now: now,
      enabled: true,
      quietHours: false,
      body: body,
    );

    expect(planned.length, localReminderLimit);
    expect(planned.first.taskId, 'task-0');
    expect(planned.last.taskId, 'task-49');
    expect(planned.map((LocalReminder item) => item.id).toSet().length, 50);
    expect(localReminderId('task-7'), localReminderId('task-7'));
  });

  test('习惯提醒按每天设置的时刻排未来 7 天', () {
    final List<LocalReminder> planned = planHabitReminders(
      <LocalHabit>[
        LocalHabit(
          id: 'h1',
          name: 'Morning run',
          reminderTime: '10:00:00',
          cadence: 'every_day',
        ),
      ],
      now: now,
      enabled: true,
      quietHours: false,
      body: 'habit body',
    );

    expect(planned.length, 7);
    expect(planned.first.when, DateTime(2026, 11, 17, 10));
    expect(planned.last.when, DateTime(2026, 11, 23, 10));
    expect(planned.first.habitId, 'h1');
    expect(planned.first.payload, 'habit:h1');
    expect(planned.first.body, 'habit body');
  });

  test('工作日习惯跳过周末，今天已打卡则从明天开始', () {
    final List<LocalReminder> planned = planHabitReminders(
      <LocalHabit>[
        LocalHabit(
          id: 'h2',
          name: 'Stretch',
          reminderTime: '10:00:00',
          cadence: 'weekdays',
          done: true,
        ),
      ],
      now: DateTime(2026, 11, 20, 9),
      enabled: true,
      quietHours: false,
      body: 'habit body',
    );

    expect(planned.map((LocalReminder item) => item.when).toList(), <DateTime>[
      DateTime(2026, 11, 23, 10),
      DateTime(2026, 11, 24, 10),
      DateTime(2026, 11, 25, 10),
      DateTime(2026, 11, 26, 10),
    ]);
  });

  test('每周三次的习惯本周已完成两次，只再排一次', () {
    final List<LocalReminder> planned = planHabitReminders(
      <LocalHabit>[
        LocalHabit(
          id: 'h3',
          name: 'Gym',
          reminderTime: '10:00:00',
          cadence: 'three_per_week',
          doneDates: <DateTime>[DateTime(2026, 11, 16), DateTime(2026, 11, 17)],
        ),
      ],
      now: now,
      enabled: true,
      quietHours: false,
      body: 'habit body',
    );

    expect(planned.map((LocalReminder item) => item.when).toList(), <DateTime>[
      DateTime(2026, 11, 18, 10),
      DateTime(2026, 11, 23, 10),
    ]);
  });

  test('习惯提醒遵循开关与免打扰时段', () {
    final LocalHabit late = LocalHabit(
      id: 'h4',
      name: 'Read',
      reminderTime: '23:15:00',
      cadence: 'every_day',
    );
    expect(
      planHabitReminders(
        <LocalHabit>[late],
        now: now,
        enabled: false,
        quietHours: false,
        body: 'habit body',
      ),
      isEmpty,
    );
    final List<LocalReminder> planned = planHabitReminders(
      <LocalHabit>[late],
      now: now,
      enabled: true,
      quietHours: true,
      body: 'habit body',
    );
    expect(planned.first.when, DateTime(2026, 11, 18, 8));
  });
}
