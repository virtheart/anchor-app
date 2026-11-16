import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:anchor_app/core/task_api.dart';

/// 一条待排进系统通知中心的提醒。
class LocalReminder {
  const LocalReminder({
    required this.id,
    required this.when,
    required this.taskId,
    required this.title,
    required this.body,
  });

  final int id;
  final DateTime when;
  final String taskId;
  final String title;
  final String body;
}

/// iOS 待处理通知上限 64，留点余量只排最近 50 条。
const int localReminderLimit = 50;
const int quietHoursStart = 22;
const int quietHoursEnd = 7;

/// 把绝对提醒时刻换算成本地墙钟时间；落在免打扰时段就顺延到 7:00。
///
/// 只处理 22:00–07:00 这一段：22 点后的提醒挪到次日 7 点，凌晨的挪到当天 7 点。
DateTime quietAdjusted(DateTime local) {
  if (local.hour >= quietHoursStart) {
    return DateTime(local.year, local.month, local.day + 1, quietHoursEnd);
  }
  if (local.hour < quietHoursEnd) {
    return DateTime(local.year, local.month, local.day, quietHoursEnd);
  }
  return local;
}

/// FNV-1a：同一任务的系统通知 id 在每次排期时都一样，先 cancelAll 也不会串号。
int localReminderId(String taskId) {
  int hash = 0x811c9dc5;
  for (final int unit in taskId.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
  }
  return hash;
}

/// 纯函数：按服务端算好的 remind_at 生成要排的通知。后台 / 前台切换时反复
/// 调用，先 cancelAll 再按这里的结果重排，所以不需要增量 diff。
List<LocalReminder> planLocalReminders(
  Iterable<TaskData> tasks, {
  required DateTime now,
  required bool enabled,
  required bool quietHours,
  required String Function(TaskData task) body,
}) {
  if (!enabled) return const <LocalReminder>[];
  final DateTime localNow = now.toLocal();
  final Set<int> ids = <int>{};
  final List<LocalReminder> planned = <LocalReminder>[];
  for (final TaskData task in tasks) {
    final DateTime? remindAt = task.remindAt;
    if (remindAt == null || task.done || task.skipped) continue;
    final DateTime local = remindAt.toLocal();
    final DateTime when = quietHours ? quietAdjusted(local) : local;
    if (!when.isAfter(localNow)) continue;
    final int id = localReminderId(task.id);
    if (!ids.add(id)) continue;
    planned.add(
      LocalReminder(
        id: id,
        when: when,
        taskId: task.id,
        title: task.title,
        body: body(task),
      ),
    );
  }
  planned.sort((LocalReminder a, LocalReminder b) => a.when.compareTo(b.when));
  if (planned.length <= localReminderLimit) return planned;
  return planned.sublist(0, localReminderLimit);
}

/// 本地系统通知：App 退到后台时把接下来的提醒排进系统，回到前台再撤销，
/// 与 WebSocket 的前台推送不重复。排期时刻全部来自服务端的 remind_at。
class LocalNotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _initializing;
  bool _ready = false;
  bool _exact = true;

  Future<void> initialize() => _initializing ??= _initialize();

  Future<void> _initialize() async {
    try {
      tzdata.initializeTimeZones();
      try {
        final TimezoneInfo info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        // 拿不到 IANA 名也不影响排期：TZDateTime.from 仍按绝对时刻换算。
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            // 权限只在 L04 开启任务提醒时主动申请，启动不弹窗。
            requestAlertPermission: false,
            requestSoundPermission: false,
            requestBadgePermission: false,
          ),
        ),
      );
      _ready = true;
    } on Exception catch (error) {
      // widget test / 缺少插件实现时静默降级，不影响 App 主流程。
      debugPrint('LocalNotificationService.initialize failed: $error');
    }
  }

  Future<void> cancelAll() async {
    await initialize();
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (error) {
      debugPrint('LocalNotificationService.cancelAll failed: $error');
    }
  }

  Future<void> sync({
    required List<TaskData> tasks,
    required bool enabled,
    required bool quietHours,
    required DateTime now,
    required String Function(TaskData task) body,
  }) async {
    await initialize();
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      final List<LocalReminder> planned = planLocalReminders(
        tasks,
        now: now,
        enabled: enabled,
        quietHours: quietHours,
        body: body,
      );
      for (final LocalReminder reminder in planned) {
        await _schedule(reminder);
      }
    } catch (error) {
      debugPrint('LocalNotificationService.sync failed: $error');
    }
  }

  Future<void> _schedule(LocalReminder reminder) async {
    final AndroidScheduleMode mode = _exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    try {
      await _plugin.zonedSchedule(
        id: reminder.id,
        scheduledDate: tz.TZDateTime.from(reminder.when, tz.local),
        title: reminder.title,
        body: reminder.body,
        payload: reminder.taskId,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'task_reminders',
            'Task reminders',
            channelDescription: 'Reminders for scheduled tasks',
            importance: Importance.high,
            priority: Priority.high,
            category: AndroidNotificationCategory.reminder,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: mode,
      );
    } on PlatformException catch (error) {
      // Android 13+ 默认不给精确闹钟；退到不精确模式，提醒仍会送达。
      if (!_exact || error.code != 'exact_alarms_not_permitted') rethrow;
      _exact = false;
      await _schedule(reminder);
    }
  }
}
