import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/notification_api.dart';
import 'package:anchor_app/features/search/search_data.dart';

NotificationData _data(
  String id,
  String kind, {
  Map<String, dynamic> data = const <String, dynamic>{},
  String? taskId,
  DateTime? createdAt,
}) => NotificationData(
  id: id,
  kind: kind,
  title: 't',
  body: 'b',
  taskId: taskId,
  data: data,
  scheduledFor: DateTime.utc(2026, 11, 17, 1),
  createdAt: createdAt ?? DateTime.utc(2026, 11, 17, 1),
);

void main() {
  final DateTime now = DateTime(2026, 11, 17, 9);

  test('习惯与项目通知映射到对应分类并带跳转上下文', () {
    final AppNotification habit = AppNotification.fromServer(
      _data('n1', 'habit_reminder', data: <String, dynamic>{'habit_id': 'h1'}),
      now,
    );
    expect(habit.kind, NotificationKind.habit);
    expect(habit.habitId, 'h1');
    expect(habit.titleKey, 'habit_reminder_title');

    final AppNotification project = AppNotification.fromServer(
      _data(
        'n2',
        'invitation_accepted',
        data: <String, dynamic>{'project_id': 'p1'},
      ),
      now,
    );
    expect(project.kind, NotificationKind.project);
    expect(project.projectId, 'p1');

    final AppNotification assigned = AppNotification.fromServer(
      _data('n3', 'task_assigned', taskId: 't1'),
      now,
    );
    expect(assigned.kind, NotificationKind.assignment);
    expect(assigned.taskId, 't1');

    final AppNotification comment = AppNotification.fromServer(
      _data('n4', 'comment_added', taskId: 't1'),
      now,
    );
    expect(comment.kind, NotificationKind.mention);

    final AppNotification brief = AppNotification.fromServer(
      _data('n5', 'morning_brief'),
      now,
    );
    expect(brief.kind, NotificationKind.brief);
  });

  test('后台公告与 Pro 开通各有独立分类与标题', () {
    final AppNotification announcement = AppNotification.fromServer(
      _data('a1', 'announcement'),
      now,
    );
    expect(announcement.kind, NotificationKind.announcement);
    expect(announcement.serverKind, 'announcement');

    final AppNotification membership = AppNotification.fromServer(
      _data('m1', 'membership'),
      now,
    );
    expect(membership.kind, NotificationKind.membership);
    expect(membership.titleKey, 'membership_granted_title');
  });

  test('未知类型兜底为提醒，昨天的通知归到 earlier', () {
    final AppNotification unknown = AppNotification.fromServer(
      _data('n1', 'something_new'),
      now,
    );
    expect(unknown.kind, NotificationKind.reminder);
    expect(unknown.group, 'today');

    final AppNotification earlier = AppNotification.fromServer(
      _data('n2', 'habit_reminder', createdAt: DateTime.utc(2026, 11, 15, 2)),
      now,
    );
    expect(earlier.group, 'earlier');
  });

  test('提醒筛选同时包含任务提醒与习惯提醒', () {
    final NotificationsStore store = NotificationsStore(
      clock: () => now,
      items: <AppNotification>[
        AppNotification.fromServer(_data('n1', 'task_reminder'), now),
        AppNotification.fromServer(
          _data(
            'n2',
            'habit_reminder',
            data: <String, dynamic>{'habit_id': 'h1'},
          ),
          now,
        ),
        AppNotification.fromServer(
          _data(
            'n3',
            'project_invitation',
            data: <String, dynamic>{'project_id': 'p1'},
          ),
          now,
        ),
        AppNotification.fromServer(_data('n4', 'mention'), now),
      ],
    );

    expect(store.countOf(NotificationFilter.reminders), 2);
    expect(store.countOf(NotificationFilter.projects), 1);
    expect(store.countOf(NotificationFilter.mentions), 1);

    store.setFilter(NotificationFilter.reminders);
    expect(store.visible.length, 2);
    store.setFilter(NotificationFilter.all);
    expect(store.visible.length, 4);
  });
}
