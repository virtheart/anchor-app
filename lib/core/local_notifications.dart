import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:anchor_app/core/reminder_sound.dart';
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
    this.snoozeOf,
    this.taskDate,
  });

  final int id;
  final DateTime when;
  final String? taskId;
  final String? habitId;
  final String title;
  final String body;

  /// 稍后提醒的原提醒 id；普通提醒为 null。稍后提醒必须用独立的通知 id，
  /// 否则关闭当前提醒时会把 10 分钟后的排期一起撤掉。
  final int? snoozeOf;
  final DateTime? taskDate;

  /// 点通知时携带的 JSON：任务 / 习惯 id 加标题正文，冷启动也能直接渲染
  /// 全屏提醒页，不必等列表加载完成。
  String get payload => jsonEncode(<String, Object?>{
    'kind': 'reminder',
    'id': id,
    'when': when.toIso8601String(),
    'task': taskId,
    'habit': habitId,
    'task_date': taskDate == null ? null : formatApiDate(taskDate!),
    'title': title,
    'body': body,
  });

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'when': when.toIso8601String(),
    'task': taskId,
    'habit': habitId,
    'task_date': taskDate == null ? null : formatApiDate(taskDate!),
    'title': title,
    'body': body,
    'snooze_of': snoozeOf,
  };

  static LocalReminder? fromJson(Object? raw) {
    if (raw is! String) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final Object? id = decoded['id'];
      final Object? when = decoded['when'];
      final Object? title = decoded['title'];
      if (id is! int || when is! String || title is! String) return null;
      final DateTime? time = DateTime.tryParse(when);
      if (time == null) return null;
      return LocalReminder(
        id: id,
        when: time,
        taskId: decoded['task'] is String ? decoded['task'] as String : null,
        habitId: decoded['habit'] is String ? decoded['habit'] as String : null,
        title: title,
        body: decoded['body'] is String ? decoded['body'] as String : '',
        snoozeOf: decoded['snooze_of'] is int
            ? decoded['snooze_of'] as int
            : null,
        taskDate: parseApiDate(decoded['task_date'] as String?),
      );
    } on FormatException {
      return null;
    }
  }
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

/// 原生“拉起提醒页”闹钟（Android）：全屏通知在解锁状态只会出现 heads-up，
/// 需要同一时刻再从原生侧直接 startActivity。
const MethodChannel _launchChannel = MethodChannel(
  'anchor_app/reminder_launch',
);

/// 原生拉起与通知兜底错开 3 秒：页面先弹出并撤掉通知；拉起被系统拦截时
/// 通知仍会作为兜底出现，最多晚 3 秒。
const Duration _notificationFallbackDelay = Duration(seconds: 3);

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

/// 通知通道按提醒音分开：Android 通道一旦创建就不能再改声音，
/// 换铃声必须换一个新的 channel id。
String localReminderChannelId(String prefix, String soundUri) {
  final String suffix = reminderSoundChannelSuffix(soundUri);
  return suffix.isEmpty ? prefix : '$prefix-$suffix';
}

DateTime reminderTaskDate(DateTime instant, {String? timezone}) {
  try {
    final tz.Location location = tz.getLocation(
      timezone == null || timezone.isEmpty ? tz.local.name : timezone,
    );
    final tz.TZDateTime local = tz.TZDateTime.from(instant, location);
    return DateTime(local.year, local.month, local.day);
  } catch (_) {
    final DateTime local = instant.toLocal();
    return DateTime(local.year, local.month, local.day);
  }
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
  String? timezone,
  int limit = localReminderLimit,
}) {
  if (!enabled) return const <LocalReminder>[];
  final DateTime localNow = now.toLocal();
  final Set<int> ids = <int>{};
  final List<LocalReminder> planned = <LocalReminder>[];
  for (final TaskData task in tasks) {
    void add(DateTime at, String key, DateTime day) {
      if (task.isRecurring
          ? task.doneOn(day) || task.skippedOn(day)
          : task.done || task.skipped) {
        return;
      }
      final DateTime when = quietHours
          ? quietAdjusted(at, startHour: quietStartHour, endHour: quietEndHour)
          : at;
      if (!when.isAfter(localNow)) return;
      final int id = localReminderId(key);
      if (!ids.add(id)) return;
      planned.add(
        LocalReminder(
          id: id,
          when: when,
          taskId: task.id,
          taskDate: task.isRecurring ? day : null,
          title: task.title,
          body: body(task),
        ),
      );
    }

    final DateTime? remindAt = task.remindAt;
    if (remindAt == null) continue;
    final DateTime local = remindAt.toLocal();
    final DateTime day = reminderTaskDate(remindAt, timezone: timezone);
    add(local, task.isRecurring ? '${task.id}:$day' : task.id, day);
    if (task.isRecurring) {
      for (final DateTime daily in task.dailyReminds) {
        final DateTime localDaily = daily.toLocal();
        add(
          localDaily,
          '${task.id}:$localDaily',
          reminderTaskDate(daily, timezone: timezone),
        );
      }
    }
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
class LocalNotificationService extends ChangeNotifier {
  LocalNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    this.prefs,
    this.onReminderTap,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String _snoozeKey = 'anchor.snoozes';
  static const String _soundKey = 'anchor.reminder_sound';

  final FlutterLocalNotificationsPlugin _plugin;

  /// 稍后提醒需要跨进程保留，因此复用 App 的设置存储。
  final SharedPreferences? prefs;

  /// 用户点按 / 全屏唤醒提醒时回调（payload, notificationId）。
  final void Function(String payload, int id)? onReminderTap;

  Future<void>? _initializing;
  bool _ready = false;
  bool _exact = true;
  final List<LocalReminder> _snoozes = <LocalReminder>[];
  bool _snoozesLoaded = false;

  /// 当前提醒音：空串 = 系统默认，'silent' = 静音，否则是系统铃声 URI。
  /// 稍后提醒在进程被杀后重新排期时也要用同一个声音，所以跟稍后提醒一起落盘。
  String _soundUri = '';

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
          // macOS 与 iOS 共用 Darwin 配置：桌面端同样只在开启提醒时申请权限。
          macOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestSoundPermission: false,
            requestBadgePermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (NotificationResponse response) =>
            _handleTap(response.payload, response.id),
      );
      _loadSnoozes();
      _soundUri = prefs?.getString(_soundKey) ?? '';
      _ready = true;
      _launchChannel.setMethodCallHandler(_handleLaunchCall);
      // 全屏提醒会把 App 从冷启动拉起；普通点按也可能走到这里。
      final NotificationAppLaunchDetails? launch = await _plugin
          .getNotificationAppLaunchDetails();
      final NotificationResponse? response = launch?.notificationResponse;
      if (launch?.didNotificationLaunchApp == true && response != null) {
        _handleTap(response.payload, response.id);
      }
      await _consumePendingLaunch();
    } catch (error) {
      // widget test / 缺少插件实现时静默降级，不影响 App 主流程。
      debugPrint('LocalNotificationService.initialize failed: $error');
    }
  }

  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _handleLaunchCall(MethodCall call) async {
    if (call.method != 'launchReminder') return;
    final Object? arguments = call.arguments;
    if (arguments is! Map) return;
    final Object? payload = arguments['payload'];
    final Object? id = arguments['id'];
    if (payload is String && payload.isNotEmpty) {
      _handleTap(payload, id is int ? id : 0);
    }
  }

  /// 冷启动由原生闹钟拉起时，payload 存在 Activity 里，初始化后主动取走。
  Future<void> _consumePendingLaunch() async {
    if (!_android) return;
    try {
      final Map<String, Object?>? pending = await _launchChannel
          .invokeMapMethod<String, Object?>('consumePendingLaunch');
      if (pending == null) return;
      final Object? payload = pending['payload'];
      final Object? id = pending['id'];
      if (payload is String && payload.isNotEmpty) {
        _handleTap(payload, id is int ? id : 0);
      }
    } on MissingPluginException {
      // 非 Android 或测试环境没有原生实现。
    } on PlatformException catch (error) {
      debugPrint('LocalNotificationService.consume pending failed: $error');
    }
  }

  void _handleTap(String? payload, int? id) {
    if (payload == null || payload.isEmpty) return;
    onReminderTap?.call(payload, id ?? 0);
  }

  void _loadSnoozes() {
    if (_snoozesLoaded) return;
    _snoozesLoaded = true;
    final SharedPreferences? store = prefs;
    if (store == null) return;
    final DateTime now = DateTime.now();
    for (final String raw
        in store.getStringList(_snoozeKey) ?? const <String>[]) {
      final LocalReminder? reminder = LocalReminder.fromJson(raw);
      if (reminder != null && reminder.when.isAfter(now)) {
        _snoozes.add(reminder);
      }
    }
  }

  Future<void> _persistSnoozes() async {
    _snoozesLoaded = true;
    final SharedPreferences? store = prefs;
    if (store == null) return;
    await store.setStringList(_snoozeKey, <String>[
      for (final LocalReminder reminder in _snoozes)
        jsonEncode(reminder.toJson()),
    ]);
  }

  /// 回到前台时撤销后台排的提醒；稍后提醒交给前台定时器，
  /// 这样应用内到点也能直接弹全屏提醒页而不是只出一条通知。
  Future<void> cancelAll() async {
    await initialize();
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (error) {
      debugPrint('LocalNotificationService.cancelAll failed: $error');
    }
    await _cancelAllNativeLaunches();
  }

  /// 待响的稍后提醒；前台提醒调度与系统排期共用同一份数据。
  List<LocalReminder> get snoozes {
    _loadSnoozes();
    return List<LocalReminder>.unmodifiable(_snoozes);
  }

  /// 任务当前生效的稍后提醒（没有则为 null），任务卡 / 详情用它标记状态。
  LocalReminder? snoozeForTask(String taskId) {
    _loadSnoozes();
    final DateTime now = DateTime.now();
    for (final LocalReminder reminder in _snoozes) {
      if (reminder.taskId == taskId && reminder.when.isAfter(now)) {
        return reminder;
      }
    }
    return null;
  }

  /// 注销 / 退出登录：连同稍后提醒一起清空。
  Future<void> reset() async {
    await initialize();
    _snoozes.clear();
    await _persistSnoozes();
    notifyListeners();
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (error) {
      debugPrint('LocalNotificationService.reset failed: $error');
    }
    await _cancelAllNativeLaunches();
  }

  Future<void> sync({
    required List<TaskData> tasks,
    required bool enabled,
    required bool quietHours,
    int quietStartHour = defaultQuietHoursStart,
    int quietEndHour = defaultQuietHoursEnd,
    required DateTime now,
    required String Function(TaskData task) body,
    String? timezone,
    List<LocalHabit> habits = const <LocalHabit>[],
    bool habitRemindersEnabled = false,
    String habitBody = '',
    String soundUri = '',
  }) async {
    await initialize();
    _soundUri = soundUri;
    await prefs?.setString(_soundKey, soundUri);
    if (!_ready) return;
    try {
      _loadSnoozes();
      await _plugin.cancelAll();
      await _cancelAllNativeLaunches();

      final DateTime localNow = now.toLocal();
      final Map<String, TaskData> tasksById = <String, TaskData>{
        for (final TaskData task in tasks) task.id: task,
      };
      final int snoozeCount = _snoozes.length;
      _snoozes.removeWhere((LocalReminder reminder) {
        if (!reminder.when.isAfter(localNow)) return true;
        final String? taskId = reminder.taskId;
        if (taskId == null) return false;
        final TaskData? task = tasksById[taskId];
        if (task == null) return true;
        if (task.isRecurring) {
          return reminder.taskDate == null ||
              task.doneOn(reminder.taskDate!) ||
              task.skippedOn(reminder.taskDate!);
        }
        return task.done || task.skipped;
      });
      final Set<String> snoozedTasks = <String>{
        for (final LocalReminder reminder in _snoozes)
          if (reminder.taskId != null) reminder.taskId!,
      };

      final List<LocalReminder> planned =
          <LocalReminder>[
              ...planLocalReminders(
                tasks,
                now: now,
                enabled: enabled,
                quietHours: quietHours,
                quietStartHour: quietStartHour,
                quietEndHour: quietEndHour,
                body: body,
                timezone: timezone,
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
            ]
            ..removeWhere(
              (LocalReminder reminder) =>
                  reminder.taskId != null &&
                  snoozedTasks.contains(reminder.taskId),
            )
            ..sort(
              (LocalReminder a, LocalReminder b) => a.when.compareTo(b.when),
            );

      for (final LocalReminder reminder in planned.take(localReminderLimit)) {
        await _schedule(reminder);
      }
      for (final LocalReminder reminder in _snoozes) {
        await _schedule(reminder);
      }
      await _persistSnoozes();
      await _pruneChannels();
      if (_snoozes.length != snoozeCount) notifyListeners();
    } catch (error) {
      debugPrint('LocalNotificationService.sync failed: $error');
    }
  }

  /// 设置页「测试全屏提醒」：走与真实提醒完全相同的排期路径，
  /// 用户点完回到桌面即可验证解锁 / 其他 App 下是否能拉起页面。
  Future<bool> scheduleTest({
    required String title,
    required String body,
    Duration delay = const Duration(minutes: 1),
  }) async {
    await initialize();
    if (!_ready) return false;
    _loadSnoozes();
    final DateTime when = DateTime.now().add(delay);
    final LocalReminder reminder = LocalReminder(
      id: localReminderId('test:${when.microsecondsSinceEpoch}'),
      when: when,
      title: title,
      body: body,
    );
    // 测试提醒也要跨过退到后台时的 sync（sync 会先撤掉所有排期）。
    // 用没有任务 / 习惯 id 的“稍后提醒”承载，并在开始前清掉旧测试。
    _snoozes.removeWhere(
      (LocalReminder item) => item.taskId == null && item.habitId == null,
    );
    _snoozes.add(reminder);
    await _persistSnoozes();
    notifyListeners();
    try {
      await _schedule(reminder);
      return true;
    } catch (error) {
      debugPrint('LocalNotificationService.scheduleTest failed: $error');
      return false;
    }
  }

  /// 声音不同的提醒必须用不同 channel：Android 建好通道后不能再改声音。
  /// 换声音会留下旧的 `task_alarms-xxx` 通道，下次同步时清掉。
  String _channelId(String prefix) => localReminderChannelId(prefix, _soundUri);

  Future<void> _pruneChannels() async {
    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;
    final Set<String> keep = <String>{_channelId('task_alarms')};
    try {
      final List<AndroidNotificationChannel>? channels = await android
          .getNotificationChannels();
      for (final AndroidNotificationChannel channel
          in channels ?? const <AndroidNotificationChannel>[]) {
        final String id = channel.id;
        final bool generated =
            id.startsWith('task_alarms-') || id.startsWith('task_reminders-');
        if (generated && !keep.contains(id)) {
          await android.deleteNotificationChannel(channelId: id);
        }
      }
    } catch (error) {
      debugPrint('LocalNotificationService._pruneChannels failed: $error');
    }
  }

  /// 从全屏提醒页「稍后」：10 分钟后用一条新的通知再响一次。
  ///
  /// 稍后提醒必须使用独立的通知 id：关闭当前提醒时 `cancel(id)` 会同时撤掉
  /// 同 id 的排期，沿用原 id 会把刚排好的稍后提醒一起取消。
  Future<void> snooze(
    LocalReminder reminder, {
    Duration delay = const Duration(minutes: 10),
  }) async {
    await initialize();
    _loadSnoozes();
    final DateTime when = DateTime.now().add(delay);
    final int originId = reminder.snoozeOf ?? reminder.id;
    final LocalReminder entry = LocalReminder(
      id: localReminderId('snooze:$originId:${when.microsecondsSinceEpoch}'),
      when: when,
      taskId: reminder.taskId,
      habitId: reminder.habitId,
      title: reminder.title,
      body: reminder.body,
      snoozeOf: originId,
    );
    _snoozes.removeWhere(
      (LocalReminder item) => (item.snoozeOf ?? item.id) == originId,
    );
    _snoozes.add(entry);
    await _persistSnoozes();
    notifyListeners();
    if (!_ready) return;
    try {
      await _schedule(entry);
    } catch (error) {
      debugPrint('LocalNotificationService.snooze failed: $error');
    }
  }

  /// 完成 / 关闭提醒：撤掉当前通知以及这条提醒可能存在的稍后提醒。
  Future<void> dismiss(LocalReminder reminder) async {
    await initialize();
    _loadSnoozes();
    final int originId = reminder.snoozeOf ?? reminder.id;
    final List<LocalReminder> snoozes = <LocalReminder>[
      for (final LocalReminder item in _snoozes)
        if ((item.snoozeOf ?? item.id) == originId) item,
    ];
    if (snoozes.isNotEmpty) {
      _snoozes.removeWhere(
        (LocalReminder item) => (item.snoozeOf ?? item.id) == originId,
      );
      await _persistSnoozes();
      notifyListeners();
    }
    if (!_ready) return;
    try {
      await _plugin.cancel(id: reminder.id);
      for (final LocalReminder item in snoozes) {
        if (item.id != reminder.id) await _plugin.cancel(id: item.id);
      }
    } catch (error) {
      debugPrint('LocalNotificationService.dismiss failed: $error');
    }
    await _cancelNativeLaunch(reminder.id);
    for (final LocalReminder item in snoozes) {
      if (item.id != reminder.id) await _cancelNativeLaunch(item.id);
    }
  }

  /// 只撤掉当前这条通知，保留这条提醒的稍后排期（稍后提醒按钮用）。
  Future<void> cancelShown(LocalReminder reminder) async {
    await initialize();
    if (!_ready) return;
    try {
      await _plugin.cancel(id: reminder.id);
    } catch (error) {
      debugPrint('LocalNotificationService.cancelShown failed: $error');
    }
  }

  Future<void> _scheduleNativeLaunch(LocalReminder reminder) async {
    if (!_android) return;
    try {
      await _launchChannel.invokeMethod<void>(
        'scheduleLaunchAlarm',
        <String, Object?>{
          'id': reminder.id,
          'when': reminder.when.millisecondsSinceEpoch,
          'payload': reminder.payload,
        },
      );
    } on MissingPluginException {
      // 测试环境 / 旧安装包里没有原生实现。
    } on PlatformException catch (error) {
      debugPrint('LocalNotificationService.schedule launch failed: $error');
    }
  }

  Future<void> _cancelNativeLaunch(int id) async {
    if (!_android) return;
    try {
      await _launchChannel.invokeMethod<void>(
        'cancelLaunchAlarm',
        <String, Object?>{'id': id},
      );
    } on MissingPluginException {
      // 同上。
    } on PlatformException catch (error) {
      debugPrint('LocalNotificationService.cancel launch failed: $error');
    }
  }

  Future<void> _cancelAllNativeLaunches() async {
    if (!_android) return;
    try {
      await _launchChannel.invokeMethod<void>('cancelAllLaunchAlarms');
    } on MissingPluginException {
      // 同上。
    } on PlatformException catch (error) {
      debugPrint('LocalNotificationService.cancel launches failed: $error');
    }
  }

  Future<void> _schedule(LocalReminder reminder) async {
    final AndroidScheduleMode mode = _exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    // 原生闹钟负责“解锁 / 其他 App”时拉起页面；通知晚 3 秒作为兜底。
    await _scheduleNativeLaunch(reminder);
    // 提醒一律走全屏通道：用户只要给了全屏 / 自启动 / 无限制电源等权限，
    // 到点就直接亮屏弹出提醒页；系统不允许时 Android 会自动降级成
    // heads-up 通知，不需要 App 再排一条普通通知。
    final bool silent = reminderSoundIsSilent(_soundUri);
    final ReminderTone? tone = silent ? null : ReminderTone.fromKey(_soundUri);
    final AndroidNotificationSound? sound = tone == null
        ? null
        : RawResourceAndroidNotificationSound(tone.rawResource);
    final AndroidNotificationDetails android = AndroidNotificationDetails(
      _channelId('task_alarms'),
      'Task alarms',
      channelDescription: 'Full-screen reminders for scheduled tasks',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: true,
      visibility: NotificationVisibility.public,
      playSound: !silent,
      sound: sound,
      autoCancel: true,
    );
    try {
      final DateTime notifyAt = _android
          ? reminder.when.add(_notificationFallbackDelay)
          : reminder.when;
      await _plugin.zonedSchedule(
        id: reminder.id,
        scheduledDate: tz.TZDateTime.from(notifyAt, tz.local),
        title: reminder.title,
        body: reminder.body,
        payload: reminder.payload,
        notificationDetails: NotificationDetails(
          android: android,
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentSound: !silent,
          ),
          // macOS 走同一条 Darwin 通道：桌面端提醒同样要点得出来。
          macOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentSound: !silent,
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
