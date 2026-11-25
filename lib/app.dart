import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/alipay_pay.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/billing_api.dart';
import 'package:anchor_app/core/billing_scope.dart';
import 'package:anchor_app/core/calendar_sync.dart';
import 'package:anchor_app/core/connectivity_monitor.dart';
import 'package:anchor_app/core/connectivity_scope.dart';
import 'package:anchor_app/core/focus_api.dart';
import 'package:anchor_app/core/focus_store.dart';
import 'package:anchor_app/core/habit_api.dart';
import 'package:anchor_app/core/insights_api.dart';
import 'package:anchor_app/core/insights_store.dart';
import 'package:anchor_app/core/local_notifications.dart';
import 'package:anchor_app/core/local_reminder_scope.dart';
import 'package:anchor_app/core/membership_api.dart';
import 'package:anchor_app/core/membership_store.dart';
import 'package:anchor_app/core/notification_api.dart';
import 'package:anchor_app/core/notification_scope.dart';
import 'package:anchor_app/core/push_api.dart';
import 'package:anchor_app/core/push_service.dart';
import 'package:anchor_app/core/search_api.dart';
import 'package:anchor_app/core/sharing_api.dart';
import 'package:anchor_app/core/sharing_scope.dart';
import 'package:anchor_app/core/sharing_store.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_offline.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/habits/habit_scope.dart';
import 'package:anchor_app/features/habits/habits_data.dart';
import 'package:anchor_app/features/search/notifications_page.dart';
import 'package:anchor_app/features/search/search_data.dart';
import 'package:anchor_app/features/search/widgets/in_app_banner.dart';
import 'package:anchor_app/features/splash/splash_page.dart';
import 'package:anchor_app/features/today/reminder_alarm_page.dart';

class AnchorTodoApp extends StatefulWidget {
  const AnchorTodoApp({super.key, required this.auth, required this.settings});

  final AuthRepository auth;

  /// L03 Appearance 的 Light / Dark / Auto 会改这里；用 ListenableBuilder
  /// 让 MaterialApp 的 themeMode 跟着刷新，页面内部再按 Theme.brightness 取色。
  final AppSettings settings;

  @override
  State<AnchorTodoApp> createState() => _AnchorTodoAppState();
}

class _AnchorTodoAppState extends State<AnchorTodoApp>
    with WidgetsBindingObserver {
  late TaskStore _tasks;
  late NotificationsStore _notifications;
  late InsightsStore _insights;
  late HabitsStore _habits;
  late FocusStore _focus;
  late SharingStore _sharing;
  late MembershipStore _membership;
  late BillingApi _billing;
  late AlipayPayer _payer;
  late SearchApi _search;
  late AppPushService _push;
  late CalendarSyncService _calendarSync;
  Timer? _calendarSyncTimer;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final LocalNotificationService _localNotifications =
      LocalNotificationService(
        prefs: widget.settings.prefs,
        onReminderTap: _handleReminderTap,
      );
  String? _notificationUserId;
  ReminderAlarm? _pendingAlarm;
  bool _alarmOpen = false;
  int? _lastAlarmId;
  DateTime? _lastAlarmAt;
  Timer? _foregroundReminderTimer;
  final Set<String> _handledForegroundReminders = <String>{};
  bool _inForeground = true;
  late final InAppBannerHost _banner = InAppBannerHost(
    overlay: () => _navigatorKey.currentState?.overlay,
  );

  /// 首次握手紧跟在登录后的全量加载之后，不必再补一次；重连才需要。
  bool _socketReadyOnce = false;

  /// 全局网络状态：首页的断网横幅和「恢复后立刻重连」都听它。
  late final ConnectivityMonitor _connectivity = ConnectivityMonitor();
  int _connectivitySeen = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tasks = _createTaskStore(widget.auth);
    _notifications = _createNotifications(widget.auth);
    _insights = InsightsStore(api: DioInsightsApi(widget.auth));
    _habits = HabitsStore(api: DioHabitApi(widget.auth));
    _focus = FocusStore(api: DioFocusApi(widget.auth));
    _sharing = SharingStore(api: DioSharingApi(widget.auth));
    _membership = MembershipStore(api: DioMembershipApi(widget.auth));
    _billing = DioBillingApi(widget.auth);
    _payer = TobiasAlipayPayer(
      sandbox: const bool.fromEnvironment('ALIPAY_SANDBOX'),
    );
    _search = DioSearchApi(widget.auth);
    _push = AppPushService(
      DioPushApi(widget.auth),
      onNotificationTap: _openNotifications,
    );
    _calendarSync = CalendarSyncService(preferences: widget.settings.prefs);
    _tasks.addListener(_scheduleCalendarSync);
    _tasks.addListener(_refreshForegroundReminders);
    widget.auth.addListener(_syncSession);
    _syncSession();
    _connectivity.addListener(_handleConnectivity);
    unawaited(_connectivity.start());
    // 冷启动时撤销上一次后台留下的待发提醒：用户已经在前台，提醒改由
    // WebSocket 推送，系统通知不应该再弹一次。
    unawaited(_localNotifications.cancelAll());
  }

  TaskStore _createTaskStore(AuthRepository auth) => TaskStore(
    DioTaskApi(auth),
    cache: TaskCache(prefs: widget.settings.prefs),
    outbox: TaskOutbox(prefs: widget.settings.prefs),
  );

  NotificationsStore _createNotifications(AuthRepository auth) =>
      NotificationsStore(
        api: DioNotificationApi(auth),
        socket: NotificationSocketClient(
          tokens: auth,
          refreshToken: auth.refreshAccessToken,
        ),
        onAccount: _handleAccountPush,
        onIncoming: _showNotificationBanner,
        onReady: _handleSocketReady,
      );

  /// 服务端推来的账号快照：会员状态、账号是否被停用都在这里落地。
  void _handleAccountPush(Map<String, dynamic> payload) {
    final dynamic user = payload['user'];
    if (user is Map<String, dynamic>) {
      widget.auth.applyRemoteUser(user);
      // 后台停用账号会同时吊销会话，这里先主动登出，别等下一个请求 401。
      if (user['status'] is String && user['status'] != 'active') {
        unawaited(widget.auth.signOut());
        return;
      }
    }
    final dynamic membership = payload['membership'];
    if (membership is Map<String, dynamic>) {
      _membership.applyRemote(membership);
    }
  }

  void _handleSocketReady() {
    if (!_socketReadyOnce) {
      _socketReadyOnce = true;
      return;
    }
    // 断线期间错过的会员开通 / 资料变更，靠这一次补齐。
    unawaited(_membership.refresh());
    unawaited(widget.auth.refreshMe());
  }

  /// 网络回来：立刻重连实时通道，并把离线期间的改动补发、数据补拉。
  ///
  /// 不做「等退避计时器到点」那套——用户刚恢复网络就想看到最新的会员状态和
  /// 通知，多等 30 秒体验很差。
  void _handleConnectivity() {
    if (_connectivity.offline) return;
    if (_connectivity.restoreCount == _connectivitySeen) return;
    _connectivitySeen = _connectivity.restoreCount;
    _restoreAfterReconnect();
  }

  void _restoreAfterReconnect() {
    if (mounted) {
      final AppStrings strings = _strings();
      _banner.show(
        title: strings.backOnline,
        body: strings.backOnlineBody,
        onTap: _openNotifications,
      );
    }
    if (_notificationUserId == null) return;
    _notifications.reconnectNow();
    _notifications.load();
    unawaited(_membership.refresh());
    unawaited(widget.auth.refreshMe());
    unawaited(_habits.refresh());
    unawaited(_focus.refresh());
    _tasks.refreshToday();
    unawaited(_tasks.load(force: true));
    unawaited(_tasks.flushOutbox());
  }

  /// 前台收到新通知时顶部弹一条，点它进通知中心。
  void _showNotificationBanner(AppNotification item) {
    if (!_inForeground) return;
    // 任务 / 习惯提醒在前台由全屏唤醒页负责，不再叠一条横幅；
    // 其余（公告、简报、提到、Pro 开通）都值得当场提示一次。
    final String? kind = item.serverKind;
    if (kind == 'task_reminder' || kind == 'habit_reminder') return;
    final AppStrings strings = _strings();
    _banner.show(
      title: item.displayTitle(strings),
      body: item.displayBody(strings),
      onTap: _openNotifications,
    );
  }

  @override
  void didUpdateWidget(covariant AnchorTodoApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.auth != widget.auth) {
      oldWidget.auth.removeListener(_syncSession);
      _tasks.removeListener(_scheduleCalendarSync);
      _tasks.removeListener(_refreshForegroundReminders);
      _tasks.dispose();
      _notifications.dispose();
      _insights.dispose();
      _habits.dispose();
      _focus.dispose();
      _sharing.dispose();
      _membership.dispose();
      _tasks = _createTaskStore(widget.auth);
      _tasks.addListener(_scheduleCalendarSync);
      _tasks.addListener(_refreshForegroundReminders);
      _notifications = _createNotifications(widget.auth);
      _insights = InsightsStore(api: DioInsightsApi(widget.auth));
      _habits = HabitsStore(api: DioHabitApi(widget.auth));
      _focus = FocusStore(api: DioFocusApi(widget.auth));
      _sharing = SharingStore(api: DioSharingApi(widget.auth));
      _membership = MembershipStore(api: DioMembershipApi(widget.auth));
      _billing = DioBillingApi(widget.auth);
      _payer = TobiasAlipayPayer(
        sandbox: const bool.fromEnvironment('ALIPAY_SANDBOX'),
      );
      _search = DioSearchApi(widget.auth);
      _push = AppPushService(
        DioPushApi(widget.auth),
        onNotificationTap: _openNotifications,
      );
      _notificationUserId = null;
      widget.auth.addListener(_syncSession);
      _syncSession();
    }
  }

  void _syncSession() {
    // 档案时区是判断「今天」的权威；缺档案时区时 TaskStore 回退设备本地。
    _tasks.setTimeZone(widget.auth.profile?.timezone);
    _tasks.bindUser(widget.auth.user?.id);
    final bool ready =
        widget.auth.state == AuthSessionState.ready && widget.auth.user != null;
    final String? userId = ready ? widget.auth.user!.id : null;
    _insights.bindUser(userId);
    _habits.bindUser(userId);
    _focus.bindUser(userId);
    _sharing.bindUser(userId);
    _membership.bindUser(userId);
    if (userId != null) {
      unawaited(_habits.ensureLoaded());
      unawaited(_focus.ensureLoaded());
      unawaited(_sharing.ensureLoaded());
      unawaited(_membership.ensureLoaded());
    }
    if (userId == _notificationUserId) return;
    _notificationUserId = userId;
    _socketReadyOnce = false;
    _banner.hide();
    unawaited(_push.setSignedIn(userId != null));
    _scheduleCalendarSync();
    if (userId == null) {
      _notifications.detach();
      unawaited(_localNotifications.reset());
    } else {
      _notifications.attach();
      // 服务端关闭了任务提醒时，本地也不要再排系统通知。
      if (widget.auth.profile?.taskRemindersEnabled == false &&
          widget.settings.taskReminders) {
        widget.settings.setTaskReminders(false);
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _inForeground = true;
        _tasks.refreshToday();
        if (_notificationUserId != null) {
          unawaited(_habits.refresh());
          unawaited(_focus.refresh());
          _notifications.load();
          unawaited(_tasks.flushOutbox());
          if (_tasks.offline) unawaited(_tasks.load(force: true));
        }
        unawaited(_localNotifications.cancelAll());
        _scheduleCalendarSync();
        _refreshForegroundReminders();
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _inForeground = false;
        _foregroundReminderTimer?.cancel();
        _foregroundReminderTimer = null;
        unawaited(_scheduleLocalReminders());
    }
  }

  /// App 退到后台 / 被杀死后，系统通知是唯一还能送达的通道。排期数据来自
  /// 服务端已经算好的 remind_at，这里只负责按免打扰和权限开关取舍。
  Future<void> _scheduleLocalReminders() async {
    final bool enabled =
        widget.settings.backgroundReminderConsent &&
        widget.settings.taskReminders &&
        widget.auth.state == AuthSessionState.ready &&
        widget.auth.user != null &&
        widget.auth.profile?.taskRemindersEnabled != false;
    final bool habitsEnabled =
        widget.settings.backgroundReminderConsent &&
        widget.auth.state == AuthSessionState.ready &&
        widget.auth.user != null &&
        widget.auth.profile?.habitRemindersEnabled != false;
    final AppStrings strings = _strings();
    final AppProfile? profile = widget.auth.profile;
    await _localNotifications.sync(
      tasks: _tasks.tasks,
      enabled: enabled,
      quietHours: profile?.quietHoursEnabled ?? widget.settings.quietHours,
      quietStartHour: _quietHour(profile?.quietHoursStart, 22),
      quietEndHour: _quietHour(profile?.quietHoursEnd, 8),
      now: DateTime.now(),
      body: (TaskData _) => strings.notifLocalReminderBody,
      timezone: profile?.timezone,
      habits: <LocalHabit>[
        for (final Habit habit in _habits.habits)
          LocalHabit(
            id: habit.id,
            name: habit.nameKey,
            reminderTime: habit.reminderTime,
            cadence: switch (habit.cadence) {
              HabitCadence.weekdays => 'weekdays',
              HabitCadence.threePerWeek => 'three_per_week',
              HabitCadence.everyDay => 'every_day',
            },
            done: habit.done,
            doneDates: <DateTime>[
              for (final HabitLog log in habit.logs)
                if (log.done) log.date,
            ],
          ),
      ],
      habitRemindersEnabled: habitsEnabled,
      habitBody: strings.notifLocalHabitBody,
      soundUri: widget.settings.reminderSoundUri,
    );
  }

  /// 前台到点也直接进入全屏提醒页，不依赖系统通知或用户点按。
  ///
  /// 退到后台时由系统通知负责；前台时排一个最近到点的 Timer，任务列表或
  /// 稍后提醒变化后重排，避免在应用里等到点却没有任何提示。
  void _refreshForegroundReminders() {
    _foregroundReminderTimer?.cancel();
    _foregroundReminderTimer = null;
    if (!_inForeground || !mounted) return;
    final DateTime now = DateTime.now();
    const Duration grace = Duration(minutes: 2);
    DateTime? next;
    for (final LocalReminder reminder in _foregroundReminderCandidates()) {
      final String key = _foregroundReminderKey(reminder);
      if (_handledForegroundReminders.contains(key)) continue;
      final DateTime when = reminder.when;
      if (!when.isAfter(now)) {
        if (now.difference(when) > grace) {
          _handledForegroundReminders.add(key);
          continue;
        }
        next = now;
        break;
      }
      if (next == null || when.isBefore(next)) next = when;
    }
    if (next == null) return;
    Duration delay = next.difference(now);
    if (delay < const Duration(milliseconds: 200)) {
      delay = const Duration(milliseconds: 200);
    }
    _foregroundReminderTimer = Timer(delay, _fireForegroundReminders);
  }

  void _fireForegroundReminders() {
    _foregroundReminderTimer = null;
    if (!_inForeground || !mounted) return;
    final DateTime now = DateTime.now();
    const Duration grace = Duration(minutes: 2);
    final List<LocalReminder> due = <LocalReminder>[];
    for (final LocalReminder reminder in _foregroundReminderCandidates()) {
      final String key = _foregroundReminderKey(reminder);
      if (_handledForegroundReminders.contains(key)) continue;
      if (reminder.when.isAfter(now.add(const Duration(seconds: 1)))) continue;
      if (now.difference(reminder.when) > grace) {
        _handledForegroundReminders.add(key);
        continue;
      }
      _handledForegroundReminders.add(key);
      due.add(reminder);
    }
    due.sort((LocalReminder a, LocalReminder b) => a.when.compareTo(b.when));
    for (final LocalReminder reminder in due) {
      _handleReminderTap(reminder.payload, reminder.id);
    }
    _refreshForegroundReminders();
  }

  List<LocalReminder> _foregroundReminderCandidates() {
    final List<LocalReminder> candidates = <LocalReminder>[];
    final AppProfile? profile = widget.auth.profile;
    final bool quiet = profile?.quietHoursEnabled ?? widget.settings.quietHours;
    final int quietStart = _quietHour(profile?.quietHoursStart, 22);
    final int quietEnd = _quietHour(profile?.quietHoursEnd, 8);
    final AppStrings strings = _strings();
    final Set<String> activeTaskIds = <String>{};
    for (final TaskData task in _tasks.allTasks) {
      if (task.isRecurring
          ? task.remindAt != null
          : !task.done && !task.skipped) {
        activeTaskIds.add(task.id);
      }
      final bool enabled =
          widget.settings.taskReminders &&
          widget.auth.state == AuthSessionState.ready &&
          widget.auth.user != null &&
          profile?.taskRemindersEnabled != false;
      if (!enabled) continue;

      void add(DateTime at, String key, {DateTime? taskDate}) {
        if (task.isRecurring) {
          if (taskDate == null ||
              task.doneOn(taskDate) ||
              task.skippedOn(taskDate)) {
            return;
          }
        } else if (task.done || task.skipped) {
          return;
        }
        candidates.add(
          LocalReminder(
            id: localReminderId(key),
            when: quiet
                ? quietAdjusted(at, startHour: quietStart, endHour: quietEnd)
                : at,
            taskId: task.id,
            taskDate: taskDate,
            title: task.title,
            body: strings.notifLocalReminderBody,
          ),
        );
      }

      final DateTime? remindAt = task.remindAt;
      if (remindAt == null) continue;
      final DateTime local = remindAt.toLocal();
      final DateTime day = reminderTaskDate(
        remindAt,
        timezone: profile?.timezone,
      );
      add(
        local,
        task.isRecurring ? '${task.id}:$day' : task.id,
        taskDate: task.isRecurring ? day : null,
      );
      // 区间任务沿用整任务完成语义；重复任务按天过滤后续提醒。
      for (final DateTime daily in task.dailyReminds) {
        final DateTime localDaily = daily.toLocal();
        if (task.isRecurring) {
          add(
            localDaily,
            '${task.id}:$localDaily',
            taskDate: reminderTaskDate(daily, timezone: profile?.timezone),
          );
        } else if (!task.done && !task.skipped) {
          add(localDaily, '${task.id}:span:${daily.toIso8601String()}');
        }
      }
    }
    for (final LocalReminder snooze in _localNotifications.snoozes) {
      final String? taskId = snooze.taskId;
      if (taskId != null && !activeTaskIds.contains(taskId)) continue;
      candidates.add(snooze);
    }
    return candidates;
  }

  /// 任务提醒按「任务 + 提醒时刻」去重；稍后提醒一次性的 id 本身就唯一。
  String _foregroundReminderKey(LocalReminder reminder) {
    if (reminder.snoozeOf == null && reminder.taskId != null) {
      return 'task:${reminder.taskId}:${reminder.when.millisecondsSinceEpoch}';
    }
    return 'snooze:${reminder.id}';
  }

  /// 点按通知或全屏唤醒：把 payload 还原成提醒页数据并推到最上层。
  void _handleReminderTap(String payload, int notificationId) {
    final ReminderAlarm? alarm = ReminderAlarm.fromPayload(
      payload,
      notificationId,
    );
    if (alarm == null) return;
    // 冷启动时插件可能同时通过 launch details 与点击回调上报同一条提醒。
    final DateTime now = DateTime.now();
    if (_lastAlarmId == alarm.notificationId &&
        _lastAlarmAt != null &&
        now.difference(_lastAlarmAt!) < const Duration(seconds: 5)) {
      return;
    }
    _lastAlarmId = alarm.notificationId;
    _lastAlarmAt = now;
    _pendingAlarm = alarm;
    unawaited(_openPendingAlarm());
  }

  Future<void> _openPendingAlarm() async {
    // initState 阶段 Navigator 还没挂好；等第一帧，必要时短暂重试。
    for (int attempt = 0; attempt < 50; attempt++) {
      if (!mounted) return;
      final NavigatorState? navigator = _navigatorKey.currentState;
      if (navigator != null) {
        final ReminderAlarm? alarm = _pendingAlarm;
        if (alarm == null || _alarmOpen) return;
        _pendingAlarm = null;
        _alarmOpen = true;
        // 原生闹钟先拉起了页面，撤掉 3 秒后的通知兜底；普通点按也是幂等撤除。
        unawaited(_localNotifications.cancelShown(alarm.toLocalReminder()));
        await navigator.push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (BuildContext context) => ReminderAlarmPage(
              reminder: alarm,
              notifications: _localNotifications,
              soundUri: widget.settings.reminderSoundUri,
            ),
          ),
        );
        _alarmOpen = false;
        // 页面里可能排了「稍后提醒」，关闭后按新的列表重排前台定时器。
        _refreshForegroundReminders();
        if (_pendingAlarm != null) unawaited(_openPendingAlarm());
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }
  }

  /// 生命周期回调在 MaterialApp 之上，拿不到 Localizations，按设置里的语言
  /// 或系统语言自己拼一份文案。
  AppStrings _strings() {
    final String code =
        widget.settings.locale?.languageCode ??
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    return AppStrings(Locale(code == 'zh' ? 'zh' : 'en'));
  }

  /// 任务列表变化（加载、改期、完成）后防抖同步一次；服务内部还有 30 秒
  /// 节流，避免频繁拖动任务时连续调用系统日历。
  void _scheduleCalendarSync() {
    if (!widget.settings.calendarSync) return;
    if (widget.auth.state != AuthSessionState.ready ||
        widget.auth.user == null ||
        !_tasks.loaded) {
      return;
    }
    _calendarSyncTimer?.cancel();
    _calendarSyncTimer = Timer(const Duration(seconds: 2), () {
      unawaited(_calendarSync.sync(_tasks.allTasks));
    });
  }

  void _openNotifications() {
    if (widget.auth.user == null) return;
    _navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const NotificationsCenterPage(),
      ),
    );
  }

  int _quietHour(String? value, int fallback) {
    final String? head = value?.split(':').first;
    final int? parsed = head == null ? null : int.tryParse(head);
    return parsed != null && parsed >= 0 && parsed <= 23 ? parsed : fallback;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.auth.removeListener(_syncSession);
    _calendarSyncTimer?.cancel();
    _foregroundReminderTimer?.cancel();
    _tasks.removeListener(_scheduleCalendarSync);
    _tasks.removeListener(_refreshForegroundReminders);
    _tasks.dispose();
    _notifications.dispose();
    _insights.dispose();
    _habits.dispose();
    _focus.dispose();
    _sharing.dispose();
    _membership.dispose();
    _calendarSync.dispose();
    _localNotifications.dispose();
    _connectivity.removeListener(_handleConnectivity);
    _connectivity.dispose();
    _banner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      auth: widget.auth,
      child: ConnectivityScope(
        monitor: _connectivity,
        child: TaskStoreScope(
          store: _tasks,
          child: NotificationsScope(
            store: _notifications,
            child: InsightsScope(
              store: _insights,
              child: HabitStoreScope(
                store: _habits,
                child: FocusStoreScope(
                  store: _focus,
                  child: SharingScope(
                    store: _sharing,
                    child: MembershipStoreScope(
                      store: _membership,
                      child: BillingScope(
                        api: _billing,
                        payer: _payer,
                        child: SearchApiScope(
                          api: _search,
                          child: AppSettingsScope(
                            settings: widget.settings,
                            child: CalendarSyncScope(
                              service: _calendarSync,
                              child: LocalReminderScope(
                                service: _localNotifications,
                                child: ListenableBuilder(
                                  listenable: widget.settings,
                                  builder: (BuildContext context, Widget? _) =>
                                      MaterialApp(
                                        title: 'HostBox',
                                        debugShowCheckedModeBanner: false,
                                        theme: AppTheme.light,
                                        darkTheme: AppTheme.dark,
                                        themeMode: widget.settings.themeMode,
                                        // L02 的语言：null = 跟随系统；指定时强制该语言。
                                        locale: widget.settings.locale,
                                        // 只支持英文与中文；en 放首位，系统为其他语言时兜底到英文。
                                        supportedLocales: const <Locale>[
                                          Locale('en'),
                                          Locale('zh'),
                                        ],
                                        localizationsDelegates:
                                            const <
                                              LocalizationsDelegate<dynamic>
                                            >[
                                              GlobalMaterialLocalizations
                                                  .delegate,
                                              GlobalWidgetsLocalizations
                                                  .delegate,
                                              GlobalCupertinoLocalizations
                                                  .delegate,
                                            ],
                                        navigatorKey: _navigatorKey,
                                        // macOS 是无边框窗口（fullSizeContentView）：
                                        // 内容会延伸到标题栏下方，必须给交通灯让出顶部空间，
                                        // 否则返回按钮 / 标题会被三个圆点压住。
                                        builder: _borderlessTitleBarInset,
                                        home: SplashPage(auth: widget.auth),
                                      ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// macOS 交通灯占用的高度：无边框窗口下内容顶到窗口边缘，需要预留这条空间。
const double _macosTrafficLightInset = 30;

/// MaterialApp.builder：只给 macOS 补顶部安全区，其他平台原样返回。
///
/// 窗口在 MainFlutterWindow 里设置了 `fullSizeContentView`，Flutter 视图会盖到
/// 标题栏下方；这里把交通灯高度并进 padding / viewPadding，页面里既有的
/// `MediaQuery.viewPaddingOf(context).top` 逻辑就能自动避让。
Widget _borderlessTitleBarInset(BuildContext context, Widget? child) {
  if (child == null) return const SizedBox.shrink();
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.macOS) return child;
  final MediaQueryData mq = MediaQuery.of(context);
  return MediaQuery(
    data: mq.copyWith(
      padding: mq.padding.copyWith(
        top: mq.padding.top + _macosTrafficLightInset,
      ),
      viewPadding: mq.viewPadding.copyWith(
        top: mq.viewPadding.top + _macosTrafficLightInset,
      ),
    ),
    child: child,
  );
}
