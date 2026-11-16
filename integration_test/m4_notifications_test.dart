import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/app.dart';
import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/notification_scope.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/auth/email_auth_page.dart';
import 'package:anchor_app/features/auth/password_login_page.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/search/notifications_page.dart';
import 'package:anchor_app/features/search/search_data.dart';
import 'package:anchor_app/features/today/widgets/today_header.dart';
import 'package:anchor_app/main.dart' as app;

/// M4 真机链路：创建带提醒的任务 → 后端调度器落通知 → WebSocket 推到
/// 通知中心 → 点开标已读 → 重启后 REST 回放仍在。
///
/// `flutter test integration_test/m4_notifications_test.dart -d simulator`
/// `--dart-define=E2E_EMAIL=... --dart-define=E2E_PASSWORD=...`
const String _email = String.fromEnvironment('E2E_EMAIL');
const String _password = String.fromEnvironment('E2E_PASSWORD');

Future<void> _waitFor(
  WidgetTester tester,
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 30),
  required String reason,
}) async {
  final DateTime deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (condition()) return;
  }
  fail('Timed out waiting for $reason');
}

Future<void> _waitForFinder(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) => _waitFor(
  tester,
  () => finder.evaluate().isNotEmpty,
  timeout: timeout,
  reason: finder.describeMatch(Plurality.one),
);

TaskStore _store(WidgetTester tester) =>
    TaskStoreScope.of(tester.element(find.byType(HomePage)));

NotificationsStore _notifications(WidgetTester tester) =>
    NotificationsScope.of(tester.element(find.byType(HomePage)));

Future<void> _login(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await _waitForFinder(tester, find.byIcon(Icons.mail_outline));
  await tester.tap(find.byIcon(Icons.mail_outline));
  await tester.pumpAndSettle();
  expect(find.byType(EmailAuthPage), findsOneWidget);

  await tester.enterText(find.byKey(EmailStep.inputKey), _email);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(EmailStep.usePasswordKey));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(PasswordLoginPage.passwordInputKey),
    _password,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(PasswordLoginPage.submitKey));
  await _waitForFinder(tester, find.byType(HomePage));
}

AppNotification _notificationFor(NotificationsStore store, String title) {
  return store.items.firstWhere(
    (AppNotification item) => item.body == title,
    orElse: () => throw StateError('notification for $title not found'),
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('M4 reminder lands as notification and survives relaunch', (
    WidgetTester tester,
  ) async {
    expect(_email, isNotEmpty, reason: 'pass --dart-define=E2E_EMAIL');
    expect(_password, isNotEmpty, reason: 'pass --dart-define=E2E_PASSWORD');

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await app.main();
    await _login(tester);

    final TaskStore store = _store(tester);
    await _waitFor(tester, () => store.loaded, reason: 'task store first load');
    final NotificationsStore notifications = _notifications(tester);

    // 清掉上一次失败运行留下的同名任务，标题唯一，避免旧通知干扰断言。
    for (final TaskData task in List<TaskData>.of(store.tasks)) {
      if (task.title.startsWith('M4 E2E ')) {
        await store.deleteTask(task.id);
      }
    }

    final DateTime now = DateTime.now();
    final DateTime due = now.add(const Duration(minutes: 5));
    final String scheduledTime =
        '${due.hour.toString().padLeft(2, '0')}:'
        '${due.minute.toString().padLeft(2, '0')}';
    final String title = 'M4 E2E ${now.microsecondsSinceEpoch}';

    // 默认 ten_minutes_before：提醒时刻比现在早 5 分钟，落在调度器 15 分钟
    // grace 窗口里，下一轮轮询（20s）就会落成通知并通过 WebSocket 推来。
    final TaskData created = await store.createTask(
      title: title,
      scheduledOn: DateTime(due.year, due.month, due.day),
      scheduledTime: scheduledTime,
      priority: 2,
      isTriaged: true,
    );

    await _waitFor(
      tester,
      () =>
          notifications.items.any((AppNotification item) => item.body == title),
      timeout: const Duration(seconds: 90),
      reason: 'reminder notification pushed over WebSocket',
    );
    final AppNotification pushed = _notificationFor(notifications, title);
    expect(pushed.unread, isTrue);
    expect(notifications.unreadCount, greaterThan(0));

    // B01 铃铛 → K03，列表用的是同一份 store。
    await tester.tap(find.byKey(TodayHeader.notificationsKey));
    await tester.pumpAndSettle();
    await _waitForFinder(
      tester,
      find.textContaining(title, findRichText: true),
    );

    await tester.tap(find.byKey(Key('notification_${pushed.id}')));
    await tester.pumpAndSettle();
    expect(_notificationFor(notifications, title).unread, isFalse);

    // 重新构造 App：通知应通过 REST 回放，并保留已读状态。
    Navigator.of(tester.element(find.byType(NotificationsCenterPage))).pop();
    await tester.pumpAndSettle();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      AnchorTodoApp(
        key: const ValueKey<String>('notifications-relaunch'),
        auth: AuthRepository(prefs),
        settings: AppSettings(prefs: prefs),
      ),
    );
    await _waitForFinder(
      tester,
      find.byType(HomePage),
      timeout: const Duration(seconds: 40),
    );
    final NotificationsStore reloaded = _notifications(tester);
    await _waitFor(
      tester,
      () => reloaded.items.any(
        (AppNotification item) => item.body == title && !item.unread,
      ),
      timeout: const Duration(seconds: 40),
      reason: 'notification replayed from REST after relaunch',
    );

    // 清理这次生成的任务与通知，测试账号保持干净。
    final TaskStore reloadedStore = _store(tester);
    if (reloadedStore.taskById(created.id) != null) {
      await reloadedStore.deleteTask(created.id);
    }
    reloaded.clear();
  });
}
