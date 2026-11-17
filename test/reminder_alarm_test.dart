import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/local_notifications.dart';
import 'package:anchor_app/features/today/reminder_alarm_page.dart';

void main() {
  test('任务提醒 payload 可以还原成全屏提醒页数据', () {
    final LocalReminder reminder = LocalReminder(
      id: 42,
      when: DateTime(2026, 11, 17, 23, 10),
      taskId: 'task-1',
      title: '查看抖音消息',
      body: '该做这件事了',
    );

    final ReminderAlarm? alarm = ReminderAlarm.fromPayload(reminder.payload, 0);

    expect(alarm, isNotNull);
    expect(alarm!.notificationId, 42);
    expect(alarm.taskId, 'task-1');
    expect(alarm.habitId, isNull);
    expect(alarm.title, '查看抖音消息');
    expect(alarm.body, '该做这件事了');
    expect(alarm.when, DateTime(2026, 11, 17, 23, 10));
  });

  test('习惯提醒保留 habit 标记', () {
    final LocalReminder reminder = LocalReminder(
      id: 7,
      when: DateTime(2026, 11, 17, 8),
      habitId: 'habit-9',
      title: 'Morning run',
      body: 'Time to check in',
    );

    final ReminderAlarm? alarm = ReminderAlarm.fromPayload(reminder.payload, 7);

    expect(alarm, isNotNull);
    expect(alarm!.taskId, isNull);
    expect(alarm.habitId, 'habit-9');
  });

  test('旧格式或损坏的 payload 不构造提醒页', () {
    expect(ReminderAlarm.fromPayload(null, 1), isNull);
    expect(ReminderAlarm.fromPayload('', 1), isNull);
    expect(ReminderAlarm.fromPayload('habit:h1', 1), isNull);
    expect(ReminderAlarm.fromPayload('{"when":"2026-11-17"}', 1), isNull);
  });
}
