import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:anchor_app/core/local_notifications.dart';
import 'package:anchor_app/core/task_api.dart';

/// 本地系统通知的真机校验：排期 / 撤销能真正落到系统通知中心。
///
/// `flutter test integration_test/m4_local_notification_test.dart -d simulator`
TaskData _task(String id, DateTime remindAt) => TaskData(
  id: id,
  title: 'Local E2E $id',
  description: '',
  priority: 3,
  done: false,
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
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('local reminder schedules into system center and cancels', (
    WidgetTester tester,
  ) async {
    final LocalNotificationService service = LocalNotificationService();
    await service.initialize();
    final FlutterLocalNotificationsPlugin plugin =
        FlutterLocalNotificationsPlugin();
    // 模拟器上没人能点系统授权弹窗；provisional 授权静默通过，足以验证
    // 排期本身（正式 App 由 A11 / L04 显式申请）。
    await plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
          provisional: true,
        );

    final DateTime now = DateTime.now();
    await service.sync(
      tasks: <TaskData>[
        _task('future', now.add(const Duration(minutes: 2))),
        _task('past', now.subtract(const Duration(minutes: 2))),
      ],
      enabled: true,
      quietHours: false,
      now: now,
      body: (TaskData _) => 'Body',
    );

    final List<PendingNotificationRequest> pending = await plugin
        .pendingNotificationRequests();
    expect(pending, hasLength(1));
    expect(pending.single.id, localReminderId('future'));
    expect(pending.single.title, 'Local E2E future');

    await service.cancelAll();
    expect(await plugin.pendingNotificationRequests(), isEmpty);
  });
}
