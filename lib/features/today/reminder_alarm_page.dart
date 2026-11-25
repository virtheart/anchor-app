import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/alarm_ringtone.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/local_notifications.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';

/// 全屏提醒的数据：全部来自本地通知的 payload，冷启动也能直接渲染。
class ReminderAlarm {
  const ReminderAlarm({
    required this.notificationId,
    required this.title,
    required this.body,
    required this.when,
    this.taskId,
    this.habitId,
    this.taskDate,
  });

  final int notificationId;
  final String title;
  final String body;
  final DateTime when;
  final String? taskId;
  final String? habitId;
  final DateTime? taskDate;

  LocalReminder toLocalReminder() => LocalReminder(
    id: notificationId,
    when: when,
    taskId: taskId,
    habitId: habitId,
    taskDate: taskDate,
    title: title,
    body: body,
  );

  static ReminderAlarm? fromPayload(String? payload, int fallbackId) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(payload);
      if (decoded is! Map) return null;
      final Object? title = decoded['title'];
      if (title is! String || title.trim().isEmpty) return null;
      final Object? rawId = decoded['id'];
      final Object? rawWhen = decoded['when'];
      final DateTime? when = rawWhen is String
          ? DateTime.tryParse(rawWhen)?.toLocal()
          : null;
      return ReminderAlarm(
        notificationId: rawId is int ? rawId : fallbackId,
        title: title,
        body: decoded['body'] is String ? decoded['body'] as String : '',
        when: when ?? DateTime.now(),
        taskId: decoded['task'] is String ? decoded['task'] as String : null,
        habitId: decoded['habit'] is String ? decoded['habit'] as String : null,
        taskDate: parseApiDate(decoded['task_date'] as String?),
      );
    } on FormatException {
      return null;
    }
  }
}

/// 到点后的全屏提醒页：深色、只保留「完成 / 稍后 / 关闭」三个动作，
/// 与来电界面同样的信息密度，避免用户在半睡状态下做复杂选择。
class ReminderAlarmPage extends StatefulWidget {
  const ReminderAlarmPage({
    super.key,
    required this.reminder,
    required this.notifications,
    this.soundUri = '',
  });

  final ReminderAlarm reminder;
  final LocalNotificationService notifications;
  final String soundUri;

  @override
  State<ReminderAlarmPage> createState() => _ReminderAlarmPageState();
}

class _ReminderAlarmPageState extends State<ReminderAlarmPage>
    with WidgetsBindingObserver {
  static const Color _background = Color(0xFF0A0B0D);

  bool _busy = false;

  /// 已经由按钮走完关闭流程；PopScope 随后还会收到一次 didPop，
  /// 不能再 dismiss 一遍，否则稍后提醒刚排好就会被撤掉。
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(AlarmRingtone.start(soundUri: widget.soundUri));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(AlarmRingtone.stop());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        unawaited(AlarmRingtone.stop());
      case AppLifecycleState.resumed:
        if (!_closed) unawaited(AlarmRingtone.start(soundUri: widget.soundUri));
      case AppLifecycleState.inactive:
        break;
    }
  }

  Future<void> _close({bool completed = false, bool snoozed = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    unawaited(AlarmRingtone.stop());
    // 稍后提醒已经排进系统，这里只撤掉当前这条通知；用 dismiss 会连同
    // 10 分钟后的排期一起取消。
    final LocalReminder reminder = widget.reminder.toLocalReminder();
    if (snoozed) {
      await widget.notifications.cancelShown(reminder);
    } else {
      await widget.notifications.dismiss(reminder);
    }
    if (!mounted) return;
    _closed = true;
    final AppStrings s = AppStrings.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    if (completed || snoozed) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              completed ? s.reminderAlarmCompleted : s.reminderAlarmSnoozed,
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  /// 系统返回键已经关掉页面，这里只撤掉通知，不能再 pop 一次。
  Future<void> _dismissOnly() =>
      widget.notifications.dismiss(widget.reminder.toLocalReminder());

  Future<void> _complete() async {
    final String? taskId = widget.reminder.taskId;
    if (taskId == null) return _close(completed: true);
    final TaskStore? store = TaskStoreScope.maybeOf(context);
    // TaskStore 只在登录后存在；找不到任务时仍然允许关闭提醒。
    if (store == null || store.taskById(taskId) == null) {
      return _close(completed: true);
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await store.setDone(taskId, true, on: widget.reminder.taskDate);
    } on Exception {
      if (!mounted) return;
      setState(() => _busy = false);
      final AppStrings s = AppStrings.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.networkErrorTitle),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    await _close(completed: true);
  }

  Future<void> _snooze() async {
    if (_busy) return;
    setState(() => _busy = true);
    await widget.notifications.snooze(widget.reminder.toLocalReminder());
    if (!mounted) return;
    setState(() => _busy = false);
    await _close(snoozed: true);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final ReminderAlarm reminder = widget.reminder;
    final String time = TimeOfDay.fromDateTime(reminder.when).format(context);
    final bool isHabit = reminder.habitId != null;

    return Theme(
      data: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppBrand.yellow.s400,
          brightness: Brightness.dark,
        ),
      ),
      child: Scaffold(
        backgroundColor: _background,
        body: PopScope(
          onPopInvokedWithResult: (bool didPop, Object? _) {
            if (didPop && !_closed) unawaited(_dismissOnly());
          },
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppBrand.yellow.s400,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        s.reminderAlarmLabel,
                        style: const TextStyle(
                          color: AppOverlay.white60,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        time,
                        style: const TextStyle(
                          color: AppOverlay.white80,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(flex: 2),
                  Center(
                    child: Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: AppBrand.yellow.s400.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.notifications_active_outlined,
                        color: AppBrand.yellow.s400,
                        size: 38,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    s.reminderAlarmDue,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppOverlay.white60,
                      fontSize: 14,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    reminder.title,
                    textAlign: TextAlign.center,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      height: 1.22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (reminder.body.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 12),
                    Text(
                      isHabit ? s.reminderAlarmHabitBody : reminder.body,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppOverlay.white60,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const Spacer(flex: 3),
                  if (!isHabit)
                    FilledButton(
                      onPressed: _busy ? null : _complete,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppBrand.yellow.s400,
                        foregroundColor: Colors.black,
                        disabledBackgroundColor: AppOverlay.white20,
                        minimumSize: const Size.fromHeight(56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: Text(s.reminderAlarmDone),
                    ),
                  if (!isHabit) const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _busy ? null : _snooze,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: AppOverlay.white20),
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: Text(s.reminderAlarmSnooze),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: _busy ? null : _close,
                    style: TextButton.styleFrom(
                      foregroundColor: AppOverlay.white60,
                      minimumSize: const Size.fromHeight(48),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    child: Text(s.reminderAlarmClose),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
