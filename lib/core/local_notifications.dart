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
    required this.title,
    required this.body,
    this.taskId,
    this.habitId,
  });

  final int id;
  final DateTime when;
  final String? taskId;
  final String? habitId;
  final String title;
  final String body;

  /// 点通知时用来定位对象：任务直接是 id，习惯带 `habit:` 前缀。
  String get payload => habitId == null ? (taskId ?? '') : 'habit:$habitId';
}

/// 习惯提醒的最小输入：周几提醒、本周已打卡的日期由调用方从习惯数据里取。
class LocalHabit {
  const LocalHabit({
    required this.id,
    required this.name,
    required this.reminderTime,
    required this.cadence,
    this.done = false,
    this.doneDates = const <DateTime>[],
  });

  final String id;
  final String name;

  /// `HH:mm:ss`；没设提醒时为 null。
  final String? reminderTime;

  /// `every_day` / `weekdays` / `three_per_week`，与后端一致。
  final String cadence;
  final bool done;

  /// 最近已完成打卡的本地日期（用于跳过今天和 three_per_week 的周计数）。
  final List<DateTime> doneDates;
}

/// iOS 待处理通知上限 64，留点余量只排最近 50 条。
const int localReminderLimit = 50;
const int defaultQuietHoursStart = 22;
const int defaultQuietHoursEnd = 8;

/// 把绝对提醒时刻换算成本地墙钟时间；落在免打扰时段就顺延到时段结束。
///
/// 支持跨午夜（22:00–08:00）与同一天内的窗口，和后端 `quiet_shift` 同语义。
DateTime quietAdjusted(
  DateTime local, {
  int startHour = defaultQuietHoursStart,
  int endHour = defaultQuietHoursEnd,
}) {
  if (startHour == endHour) return local;
  final int hour = local.hour;
  final bool inQuiet = startHour > endHour
      ? hour >= startHour || hour < endHour
      : hour >= startHour && hour < endHour;
  if (!inQuiet) return local;
  if (startHour < endHour) {
    return DateTime(local.year, local.month, local.day, endHour);
  }
  if (hour >= startHour) {
    return DateTime(local.year, local.month, local.day + 1, endHour);
  }
  return DateTime(local.year, local.month, local.day, endHour);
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
  int quietStartHour = defaultQuietHoursStart,
  int quietEndHour = defaultQuietHoursEnd,
  required String Function(TaskData task) body,
  int limit = localReminderLimit,
}) {
  if (!enabled) return const <LocalReminder>[];
  final DateTime localNow = now.toLocal();
  final Set<int> ids = <int>{};
  final List<LocalReminder> planned = <LocalReminder>[];
  for (final TaskData task in tasks) {
    final DateTime? remindAt = task.remindAt;
    if (remindAt == null || task.done || task.skipped) continue;
    final DateTime local = remindAt.toLocal();
    final DateTime when = quietHours
        ? quietAdjusted(local, startHour: quietStartHour, endHour: quietEndHour)
        : local;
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
  if (planned.length <= limit) return planned;
  return planned.sublist(0, limit);
}

/// 习惯提醒：未来 7 天逐日排期。
///
/// 与后端 `process_due_habit_reminders` 同语义：工作日习惯跳过周末；
/// 今天已打卡就跳过；three_per_week 在本周完成 / 已排满 3 次后不再提醒。
List<LocalReminder> planHabitReminders(
  Iterable<LocalHabit> habits, {
  required DateTime now,
  required bool enabled,
  required bool quietHours,
  int quietStartHour = defaultQuietHoursStart,
  int quietEndHour = defaultQuietHoursEnd,
  required String body,
  int limit = localReminderLimit,
}) {
  if (!enabled) return const <LocalReminder>[];
  final DateTime localNow = now.toLocal();
  final DateTime today = DateTime(localNow.year, localNow.month, localNow.day);
  final List<LocalReminder> planned = <LocalReminder>[];

  for (final LocalHabit habit in habits) {
    final DateTime? atTime = _parseReminderTime(habit.reminderTime);
    if (atTime == null) continue;
    final Set<DateTime> doneDates = <DateTime>{
      for (final DateTime date in habit.doneDates)
        DateTime(date.year, date.month, date.day),
    };
    final Map<DateTime, int> weekCounts = <DateTime, int>{};
    for (final DateTime date in doneDates) {
      final DateTime week = _weekStart(date);
      weekCounts[week] = (weekCounts[week] ?? 0) + 1;
    }

    for (int offset = 0; offset < 7; offset++) {
      final DateTime day = today.add(Duration(days: offset));
      if (habit.cadence == 'weekdays' && day.weekday >= DateTime.saturday) {
        continue;
      }
      if (habit.done && offset == 0) continue;
      if (doneDates.contains(day)) continue;
      if (habit.cadence == 'three_per_week' &&
          (weekCounts[_weekStart(day)] ?? 0) >= 3) {
        continue;
      }
      final DateTime when = DateTime(
        day.year,
        day.month,
        day.day,
        atTime.hour,
        atTime.minute,
      );
      if (!when.isAfter(localNow)) continue;
      if (habit.cadence == 'three_per_week') {
        final DateTime week = _weekStart(day);
        weekCounts[week] = (weekCounts[week] ?? 0) + 1;
      }
      final String dateKey =
          '${day.year}-${day.month.toString().padLeft(2, '0')}-'
          '${day.day.toString().padLeft(2, '0')}';
      planned.add(
        LocalReminder(
          id: localReminderId('habit:${habit.id}:$dateKey'),
          when: quietHours
              ? quietAdjusted(
                  when,
                  startHour: quietStartHour,
                  endHour: quietEndHour,
                )
              : when,
          habitId: habit.id,
          title: habit.name,
          body: body,
        ),
      );
    }
  }

  planned.sort((LocalReminder a, LocalReminder b) => a.when.compareTo(b.when));
  if (planned.length <= limit) return planned;
  return planned.sublist(0, limit);
}

DateTime? _parseReminderTime(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final List<String> parts = raw.split(':');
  if (parts.length < 2) return null;
  final int? hour = int.tryParse(parts[0]);
  final int? minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
  return DateTime(2000, 1, 1, hour, minute);
}

DateTime _weekStart(DateTime date) => DateTime(
  date.year,
  date.month,
  date.day,
).subtract(Duration(days: date.weekday - DateTime.monday));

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
    int quietStartHour = defaultQuietHoursStart,
    int quietEndHour = defaultQuietHoursEnd,
    required DateTime now,
    required String Function(TaskData task) body,
    List<LocalHabit> habits = const <LocalHabit>[],
    bool habitRemindersEnabled = false,
    String habitBody = '',
  }) async {
    await initialize();
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      final List<LocalReminder> planned = <LocalReminder>[
        ...planLocalReminders(
          tasks,
          now: now,
          enabled: enabled,
          quietHours: quietHours,
          quietStartHour: quietStartHour,
          quietEndHour: quietEndHour,
          body: body,
          limit: localReminderLimit,
        ),
        ...planHabitReminders(
          habits,
          now: now,
          enabled: habitRemindersEnabled,
          quietHours: quietHours,
          quietStartHour: quietStartHour,
          quietEndHour: quietEndHour,
          body: habitBody,
          limit: localReminderLimit,
        ),
      ]..sort((LocalReminder a, LocalReminder b) => a.when.compareTo(b.when));
      for (final LocalReminder reminder in planned.take(localReminderLimit)) {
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
        payload: reminder.payload,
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
