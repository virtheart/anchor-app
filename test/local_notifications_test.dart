import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/local_notifications.dart';
import 'package:anchor_app/core/reminder_sound.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:timezone/data/latest.dart' as tzdata;

TaskData _task(
  String id, {
  DateTime? remindAt,
  bool done = false,
  bool skipped = false,
  String? seriesId,
  DateTime? seriesStartOn,
  List<TaskRecurrenceStateData> recurrenceStates =
      const <TaskRecurrenceStateData>[],
  String repeatKind = 'never',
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
  remindAt: remindAt,
  seriesId: seriesId,
  seriesStartOn: seriesStartOn,
  recurrenceStates: recurrenceStates,
  repeatKind: repeatKind,
  repeatWeekdays: const <int>[],
  repeatEnd: 'never',
  labels: const <String>[],
  position: 0,
  subtasks: const <SubtaskData>[],
);

void main() {
  final DateTime now = DateTime(2026, 11, 17, 9, 0);
  String body(TaskData task) => 'body ${task.id}';

  setUpAll(tzdata.initializeTimeZones);

  test('重复提醒按档案时区判断完成日期，不随设备时区偏移', () {
    final DateTime instant = DateTime.utc(2026, 11, 17, 7, 30);
    final TaskData recurring = _task(
      'daily',
      remindAt: instant,
      seriesId: 'series',
      seriesStartOn: DateTime(2026, 11, 15),
      recurrenceStates: <TaskRecurrenceStateData>[
        TaskRecurrenceStateData(
          date: DateTime(2026, 11, 16),
          done: true,
          skipped: false,
          markedAt: instant,
        ),
      ],
      repeatKind: 'daily',
    );

    final List<LocalReminder> planned = planLocalReminders(
      <TaskData>[
        recurring,
        _task(
          'open',
          remindAt: instant,
          seriesId: 'open-series',
          seriesStartOn: DateTime(2026, 11, 15),
          repeatKind: 'daily',
        ),
      ],
      now: DateTime.utc(2026, 11, 17, 6),
      enabled: true,
      quietHours: false,
      body: body,
      timezone: 'America/Los_Angeles',
    );

    expect(planned.single.taskId, 'open');
    expect(planned.single.taskDate, DateTime(2026, 11, 16));
  });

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
    final Map<String, dynamic> payload =
        jsonDecode(planned.first.payload) as Map<String, dynamic>;
    expect(payload['habit'], 'h1');
    expect(payload['task'], isNull);
    expect(payload['title'], 'Morning run');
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

  test('稍后提醒使用独立通知 id，关闭当前提醒不会取消稍后排期', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final LocalNotificationService service = LocalNotificationService(
      prefs: prefs,
    );
    final LocalReminder reminder = LocalReminder(
      id: 42,
      when: DateTime(2026, 11, 17, 23, 10),
      title: 'T',
      body: 'B',
      taskId: 't1',
    );

    await service.snooze(reminder, delay: const Duration(minutes: 10));
    List<String> raw =
        prefs.getStringList('anchor.snoozes') ?? const <String>[];
    expect(raw, hasLength(1));
    final LocalReminder snoozed = LocalReminder.fromJson(raw.single)!;
    expect(snoozed.id, isNot(42));
    expect(snoozed.snoozeOf, 42);
    expect(snoozed.taskId, 't1');

    // 再次稍后仍指向同一个源提醒，只保留最新一条排期。
    await service.snooze(snoozed, delay: const Duration(minutes: 10));
    raw = prefs.getStringList('anchor.snoozes') ?? const <String>[];
    expect(raw, hasLength(1));
    final LocalReminder again = LocalReminder.fromJson(raw.single)!;
    expect(again.id, isNot(snoozed.id));
    expect(again.snoozeOf, 42);
  });

  test('稍后提醒可按任务查询，并在重启后仍能恢复', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final LocalNotificationService service = LocalNotificationService(
      prefs: prefs,
    );
    final LocalReminder reminder = LocalReminder(
      id: 43,
      when: DateTime.now(),
      title: 'T',
      body: 'B',
      taskId: 't1',
    );

    expect(service.snoozeForTask('t1'), isNull);
    await service.snooze(reminder, delay: const Duration(minutes: 10));
    final LocalReminder? snoozed = service.snoozeForTask('t1');
    expect(snoozed, isNotNull);
    expect(snoozed!.when.isAfter(DateTime.now()), isTrue);
    expect(service.snoozeForTask('t2'), isNull);

    final LocalNotificationService restarted = LocalNotificationService(
      prefs: prefs,
    );
    expect(restarted.snoozeForTask('t1'), isNotNull);

    await service.dismiss(reminder);
    expect(service.snoozeForTask('t1'), isNull);
  });

  test('通知通道按提醒音区分，默认音沿用旧通道', () {
    expect(localReminderChannelId('task_alarms', ''), 'task_alarms');
    expect(localReminderChannelId('task_reminders', ''), 'task_reminders');
    expect(
      localReminderChannelId('task_alarms', 'silent'),
      'task_alarms-silent',
    );
    expect(localReminderChannelId('task_alarms', 'chime'), 'task_alarms-chime');
    expect(
      localReminderChannelId('task_reminders', 'deep'),
      'task_reminders-deep',
    );
    // 旧版本存的是系统铃声 URI，现在回落系统默认音，不再生成哈希通道。
    expect(
      localReminderChannelId(
        'task_alarms',
        'content://media/internal/audio/media/42',
      ),
      'task_alarms',
    );
  });

  test('任意存储值都能归一成设置页的可选键', () {
    expect(reminderSoundKey(''), '');
    expect(reminderSoundKey('silent'), 'silent');
    expect(reminderSoundKey('bright'), 'bright');
    expect(reminderSoundKey('content://media/internal/audio/media/42'), '');
    expect(ReminderTone.fromKey('soft')?.rawResource, 'anchor_tone_soft');
    expect(ReminderTone.fromKey('nope'), isNull);
    expect(reminderSoundKeys.first, '');
    expect(reminderSoundKeys.last, reminderSoundSilent);
  });
}
