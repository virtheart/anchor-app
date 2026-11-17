import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:device_calendar_plus/device_calendar_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/task_api.dart';

/// Anchor 写入手机日历的专用日历名；也是识别已有日历的键，别随意改。
const String calendarSyncCalendarName = 'Anchor 待办';

class CalendarSyncRef {
  const CalendarSyncRef({
    required this.id,
    required this.name,
    required this.readOnly,
  });

  final String id;
  final String name;
  final bool readOnly;
}

/// 平台能力的最小抽象：测试里用假实现，真机走 device_calendar_plus。
abstract interface class DeviceCalendarAdapter {
  Future<bool> requestFullAccess();

  Future<List<CalendarSyncRef>> listCalendars();

  Future<String> createCalendar(String name);

  Future<String> createEvent({
    required String calendarId,
    required String title,
    required DateTime start,
    required DateTime end,
    required bool allDay,
    required String description,
  });

  Future<void> updateEvent({
    required String instanceId,
    required String title,
    required DateTime start,
    required DateTime end,
    required bool allDay,
    required String description,
  });

  Future<void> deleteEvent(String instanceId);

  Future<void> openSystemSettings();
}

class PlusCalendarAdapter implements DeviceCalendarAdapter {
  DeviceCalendar get _plugin => DeviceCalendar.instance;

  @override
  Future<bool> requestFullAccess() async {
    final CalendarPermissionStatus status = await _plugin.requestPermissions();
    return status == CalendarPermissionStatus.granted;
  }

  @override
  Future<List<CalendarSyncRef>> listCalendars() async {
    final List<Calendar> calendars = await _plugin.listCalendars();
    return <CalendarSyncRef>[
      for (final Calendar item in calendars)
        CalendarSyncRef(
          id: item.id,
          name: item.name,
          readOnly: item.readOnly,
        ),
    ];
  }

  @override
  Future<String> createCalendar(String name) =>
      _plugin.createCalendar(name: name);

  @override
  Future<String> createEvent({
    required String calendarId,
    required String title,
    required DateTime start,
    required DateTime end,
    required bool allDay,
    required String description,
  }) => _plugin.createEvent(
    calendarId: calendarId,
    title: title,
    startDate: start,
    endDate: end,
    isAllDay: allDay,
    description: description.isEmpty ? null : description,
    availability: EventAvailability.busy,
    reminders: const <Duration>[],
  );

  @override
  Future<void> updateEvent({
    required String instanceId,
    required String title,
    required DateTime start,
    required DateTime end,
    required bool allDay,
    required String description,
  }) => _plugin.updateEvent(
    instanceId: instanceId,
    title: title,
    startDate: start,
    endDate: end,
    isAllDay: allDay,
    description: Patch.set(description),
  );

  @override
  Future<void> deleteEvent(String instanceId) async {
    try {
      await _plugin.deleteEvent(instanceId: instanceId);
    } on DeviceCalendarException catch (error) {
      // 用户可能已在系统日历里手动删掉，视为同步完成。
      if (error.errorCode != DeviceCalendarError.notFound) rethrow;
    }
  }

  @override
  Future<void> openSystemSettings() => _plugin.openAppSettings();
}

class CalendarSyncResult {
  const CalendarSyncResult({
    required this.ok,
    this.permissionDenied = false,
    this.created = 0,
    this.updated = 0,
    this.removed = 0,
    this.error,
  });

  final bool ok;
  final bool permissionDenied;
  final int created;
  final int updated;
  final int removed;
  final String? error;

  int get changed => created + updated + removed;

  static const CalendarSyncResult unsupported = CalendarSyncResult(
    ok: false,
    error: 'unsupported',
  );
}

class _TrackedEvent {
  const _TrackedEvent({required this.instanceId, required this.signature});

  final String instanceId;
  final String signature;

  Map<String, String> toJson() => <String, String>{
    'i': instanceId,
    's': signature,
  };

  static _TrackedEvent? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final Object? id = raw['i'];
    final Object? sig = raw['s'];
    if (id is! String || sig is! String) return null;
    return _TrackedEvent(instanceId: id, signature: sig);
  }
}

class _DesiredEvent {
  const _DesiredEvent({
    required this.title,
    required this.start,
    required this.end,
    required this.allDay,
    required this.description,
    required this.signature,
  });

  final String title;
  final DateTime start;
  final DateTime end;
  final bool allDay;
  final String description;
  final String signature;
}

/// 单向同步：Anchor 里已排期的未完成任务 → 手机日历的「Anchor 待办」日历。
///
/// 只维护自己写入的事件（task id → instance id 存在本地），不会碰用户在
/// 这个日历里手动加的其他日程。关闭同步时删除已写入的事件。
class CalendarSyncService extends ChangeNotifier {
  CalendarSyncService({
    SharedPreferences? preferences,
    DeviceCalendarAdapter? adapter,
    DateTime Function()? clock,
    this.autoInterval = const Duration(seconds: 30),
    this.platformSupportedOverride,
  }) : _prefs = preferences,
       _adapter = adapter ?? PlusCalendarAdapter(),
       _clock = clock ?? DateTime.now {
    _loadState();
  }

  static const String _calendarKey = 'anchor.calendar.calendar_id';
  static const String _eventsKey = 'anchor.calendar.events.v1';
  static const String _syncKey = 'anchor.calendar.last_sync';
  static const int _windowPastDays = 31;
  static const int _windowFutureDays = 366;

  final SharedPreferences? _prefs;
  final DeviceCalendarAdapter _adapter;
  final DateTime Function() _clock;
  /// 自动同步的最小间隔，测试可调小。
  final Duration autoInterval;
  final bool? platformSupportedOverride;

  final Map<String, _TrackedEvent> _tracked = <String, _TrackedEvent>{};
  String? _calendarId;
  DateTime? _lastSyncedAt;
  DateTime? _lastAttempt;
  bool _busy = false;
  String? _lastError;
  CalendarSyncResult? _lastResult;
  Timer? _retryTimer;
  List<TaskData>? _pendingTasks;
  bool _disabled = false;

  bool get supported =>
      platformSupportedOverride ?? (!kIsWeb && (Platform.isAndroid || Platform.isIOS));
  bool get busy => _busy;
  String? get lastError => _lastError;
  CalendarSyncResult? get lastResult => _lastResult;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get calendarId => _calendarId;
  int get trackedCount => _tracked.length;

  /// 打开同步：请求完整日历权限，创建专用日历并立刻全量对齐。
  Future<CalendarSyncResult> enable(List<TaskData> tasks) async {
    if (!supported) return CalendarSyncResult.unsupported;
    _disabled = false;
    return _run(tasks);
  }

  /// 关闭同步：把 Anchor 写入的日程从手机日历里删掉，再清空映射。
  Future<void> disable() async {
    if (!supported) return;
    // 关闭后不能再让排队中的补跑把事件写回来。
    _disabled = true;
    _retryTimer?.cancel();
    _retryTimer = null;
    _pendingTasks = null;
    final List<String> ids = <String>[
      for (final _TrackedEvent item in _tracked.values) item.instanceId,
    ];
    _tracked.clear();
    _calendarId = null;
    _lastSyncedAt = null;
    _lastError = null;
    _lastResult = null;
    await _saveState();
    notifyListeners();
    for (final String id in ids) {
      try {
        await _adapter.deleteEvent(id);
      } catch (error) {
        debugPrint('删除日历事件失败（$id）：$error');
      }
    }
  }

  Future<void> openSystemSettings() async {
    if (!supported) return;
    await _adapter.openSystemSettings();
  }

  /// 任务变化 / 回到前台时调用；30 秒内重复触发会推迟到窗口结束后补跑，
  /// force 用于手动同步并立即执行。
  Future<CalendarSyncResult> sync(
    List<TaskData> tasks, {
    bool force = false,
  }) async {
    if (!supported) return CalendarSyncResult.unsupported;
    if (_disabled) return _lastResult ?? const CalendarSyncResult(ok: true);
    if (force) return _run(tasks);
    final DateTime now = _clock();
    final DateTime? lastAttempt = _lastAttempt;
    final bool throttled =
        lastAttempt != null && now.difference(lastAttempt) < autoInterval;
    if (_busy || throttled) {
      // 被节流或上一次还没结束时不能直接丢弃：保存最新快照并排一次补跑，
      // 否则完成/改期落在窗口内时日历会一直停在旧状态。
      _pendingTasks = tasks;
      _scheduleRetry(_busy ? const Duration(seconds: 2) : _retryDelay);
      return _lastResult ?? const CalendarSyncResult(ok: true);
    }
    return _run(tasks);
  }

  Duration get _retryDelay {
    final DateTime? lastAttempt = _lastAttempt;
    if (lastAttempt == null) return Duration.zero;
    final Duration elapsed = _clock().difference(lastAttempt);
    return elapsed >= autoInterval
        ? Duration.zero
        : autoInterval - elapsed + const Duration(milliseconds: 200);
  }

  void _scheduleRetry(Duration delay) {
    _retryTimer?.cancel();
    _retryTimer = Timer(delay, _flushPending);
  }

  Future<void> _flushPending() async {
    final List<TaskData>? tasks = _pendingTasks;
    if (tasks == null) return;
    _pendingTasks = null;
    if (_busy) {
      _pendingTasks = tasks;
      _scheduleRetry(const Duration(seconds: 2));
      return;
    }
    final Duration delay = _retryDelay;
    if (delay > Duration.zero) {
      _pendingTasks = tasks;
      _scheduleRetry(delay);
      return;
    }
    await _run(tasks);
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  Future<CalendarSyncResult> _run(List<TaskData> tasks) async {
    if (_busy || _disabled) {
      return _lastResult ?? const CalendarSyncResult(ok: true);
    }
    _busy = true;
    _lastAttempt = _clock();
    _lastError = null;
    notifyListeners();
    try {
      final bool granted = await _adapter.requestFullAccess();
      if (!granted) {
        final CalendarSyncResult result = const CalendarSyncResult(
          ok: false,
          permissionDenied: true,
          error: 'permission_denied',
        );
        _lastError = result.error;
        _lastResult = result;
        return result;
      }

      final String calendarId = await _ensureCalendar();
      final Map<String, _DesiredEvent> desired = _desiredEvents(tasks);
      int created = 0;
      int updated = 0;
      int removed = 0;

      for (final MapEntry<String, _DesiredEvent> entry in desired.entries) {
        final String taskId = entry.key;
        final _DesiredEvent event = entry.value;
        final _TrackedEvent? tracked = _tracked[taskId];
        if (tracked == null) {
          try {
            final String instanceId = await _adapter.createEvent(
              calendarId: calendarId,
              title: event.title,
              start: event.start,
              end: event.end,
              allDay: event.allDay,
              description: event.description,
            );
            _tracked[taskId] = _TrackedEvent(
              instanceId: instanceId,
              signature: event.signature,
            );
            created++;
          } catch (error) {
            debugPrint('写入日历事件失败（$taskId）：$error');
          }
        } else if (tracked.signature != event.signature) {
          try {
            await _adapter.updateEvent(
              instanceId: tracked.instanceId,
              title: event.title,
              start: event.start,
              end: event.end,
              allDay: event.allDay,
              description: event.description,
            );
            _tracked[taskId] = _TrackedEvent(
              instanceId: tracked.instanceId,
              signature: event.signature,
            );
            updated++;
          } catch (error) {
            debugPrint('更新日历事件失败（$taskId）：$error');
          }
        }
      }

      final List<String> stale = <String>[
        for (final String taskId in _tracked.keys)
          if (!desired.containsKey(taskId)) taskId,
      ];
      for (final String taskId in stale) {
        final _TrackedEvent? tracked = _tracked.remove(taskId);
        if (tracked == null) continue;
        try {
          await _adapter.deleteEvent(tracked.instanceId);
          removed++;
        } catch (error) {
          debugPrint('删除日历事件失败（$taskId）：$error');
        }
      }

      _lastSyncedAt = _clock();
      final CalendarSyncResult result = CalendarSyncResult(
        ok: true,
        created: created,
        updated: updated,
        removed: removed,
      );
      _lastResult = result;
      await _saveState();
      return result;
    } catch (error) {
      debugPrint('日历同步失败：$error');
      _lastError = 'sync_failed';
      final CalendarSyncResult result = const CalendarSyncResult(
        ok: false,
        error: 'sync_failed',
      );
      _lastResult = result;
      return result;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<String> _ensureCalendar() async {
    final String? stored = _calendarId;
    if (stored != null) {
      try {
        final List<CalendarSyncRef> calendars = await _adapter.listCalendars();
        if (calendars.any((CalendarSyncRef item) => item.id == stored)) {
          return stored;
        }
        // 用户删了专用日历，旧事件也随之消失，映射一并作废。
        _tracked.clear();
      } catch (error) {
        // 读不到列表但已有 id 时先按原 id 写入，真失效会在写入时暴露。
        debugPrint('读取日历列表失败：$error');
        return stored;
      }
    }
    final List<CalendarSyncRef> calendars = await _adapter.listCalendars();
    for (final CalendarSyncRef item in calendars) {
      if (item.name == calendarSyncCalendarName && !item.readOnly) {
        _calendarId = item.id;
        await _saveState();
        return item.id;
      }
    }
    final String id = await _adapter.createCalendar(calendarSyncCalendarName);
    _calendarId = id;
    await _saveState();
    return id;
  }

  Map<String, _DesiredEvent> _desiredEvents(List<TaskData> tasks) {
    final DateTime today = _dateOnly(_clock());
    final DateTime earliest = today.subtract(const Duration(days: _windowPastDays));
    final DateTime latest = today.add(const Duration(days: _windowFutureDays));
    final Map<String, _DesiredEvent> result = <String, _DesiredEvent>{};
    for (final TaskData task in tasks) {
      if (task.done || task.skipped) continue;
      final DateTime? day = task.scheduledOn;
      if (day == null) continue;
      final DateTime date = _dateOnly(day);
      if (date.isBefore(earliest) || date.isAfter(latest)) continue;
      result[task.id] = _eventFor(task, date);
    }
    return result;
  }

  _DesiredEvent _eventFor(TaskData task, DateTime date) {
    final TimeOfDay? time = task.scheduledAt;
    final bool allDay = time == null;
    final DateTime start = allDay
        ? date
        : DateTime(date.year, date.month, date.day, time.hour, time.minute);
    final int minutes = task.durationMinutes ?? 30;
    final DateTime end = allDay
        ? date.add(const Duration(days: 1))
        : start.add(Duration(minutes: minutes <= 0 ? 30 : minutes));

    final StringBuffer description = StringBuffer();
    if (task.description.trim().isNotEmpty) {
      description.write(task.description.trim());
    }
    if (task.projectName != null && task.projectName!.trim().isNotEmpty) {
      if (description.isNotEmpty) description.write('\n');
      description.write(task.projectName!.trim());
    }

    final String signature = <Object?>[
      task.title,
      start.toIso8601String(),
      end.toIso8601String(),
      allDay,
      description.toString(),
    ].join('|');

    return _DesiredEvent(
      title: task.title,
      start: start,
      end: end,
      allDay: allDay,
      description: description.toString(),
      signature: signature,
    );
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  void _loadState() {
    final SharedPreferences? p = _prefs;
    if (p == null) return;
    _calendarId = p.getString(_calendarKey);
    final String? raw = p.getString(_eventsKey);
    if (raw == null) return;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      for (final MapEntry<Object?, Object?> entry in decoded.entries) {
        final Object? key = entry.key;
        if (key is! String) continue;
        final _TrackedEvent? tracked = _TrackedEvent.fromJson(entry.value);
        if (tracked != null) _tracked[key] = tracked;
      }
    } on FormatException {
      // 损坏的映射按空处理，下次同步会重新创建事件。
    }
    final String? lastSync = p.getString(_syncKey);
    _lastSyncedAt = lastSync == null ? null : DateTime.tryParse(lastSync);
  }

  Future<void> _saveState() async {
    final SharedPreferences? p = _prefs;
    if (p == null) return;
    final String? calendarId = _calendarId;
    if (calendarId == null) {
      await p.remove(_calendarKey);
    } else {
      await p.setString(_calendarKey, calendarId);
    }
    await p.setString(
      _eventsKey,
      jsonEncode(<String, Map<String, String>>{
        for (final MapEntry<String, _TrackedEvent> entry in _tracked.entries)
          entry.key: entry.value.toJson(),
      }),
    );
    final DateTime? lastSync = _lastSyncedAt;
    if (lastSync == null) {
      await p.remove(_syncKey);
    } else {
      await p.setString(_syncKey, lastSync.toIso8601String());
    }
  }
}

/// 把同步服务提供给设置页（MaterialApp 之外，所有路由都能拿到）。
class CalendarSyncScope extends InheritedWidget {
  const CalendarSyncScope({
    super.key,
    required this.service,
    required super.child,
  });

  final CalendarSyncService service;

  static CalendarSyncService? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CalendarSyncScope>()?.service;

  @override
  bool updateShouldNotify(CalendarSyncScope oldWidget) =>
      oldWidget.service != service;
}
