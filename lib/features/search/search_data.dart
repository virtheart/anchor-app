import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/notification_api.dart';

/// K · Search & Notifications 的数据层。
///
/// 搜索不另建索引：直接查 [InboxStore] 的任务与项目。这样结果与 D 分区的
/// 数据永远一致（在 Inbox 删了任务，搜索立刻搜不到），也避免维护第二份假数据。
/// 真实产品里这里会换成全文索引。

/// 最近搜索（K01 `Recent` 三行）。
///
/// 仅供测试注入初始历史；真实运行时由 AppSettings 持久化。
class SearchRecent {
  const SearchRecent(this.text, {this.isProject = false});

  final String text;

  /// `#Studio` 这类项目检索带井号，显示时保持原样。
  final bool isProject;
}

/// 搜索结果：按分类分组，条数用于 K02 的 chip 文案（`Tasks 4`）。
///
/// 评论还没有数据模型，先不出现在搜索里；等任务评论接入后再加回分类。
class SearchResults {
  const SearchResults({required this.tasks, required this.projects});

  final List<String> tasks;
  final List<String> projects;

  int get total => tasks.length + projects.length;
  bool get isEmpty => total == 0;
}

/// 通知种类决定图标与筛选归属（Reminders / Assigned / Projects）。
enum NotificationKind {
  mention,
  assignment,
  brief,
  reminder,
  habit,
  project,
  streak,
  membership,
  announcement,
  moderation,
}

enum NotificationFilter { all, reminders, mentions, assigned, projects }

class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    this.titleKey,
    this.bodyKey,
    this.title,
    this.body,
    this.timeLabel,
    this.createdAt,
    required this.group,
    this.unread = false,
    this.taskId,
    this.habitId,
    this.projectId,
    this.serverKind,
  });

  final String id;
  final NotificationKind kind;

  /// 设计稿示例数据的本地化 key；真实通知直接用服务端文案。
  final String? titleKey;
  final String? bodyKey;
  final String? title;
  final String? body;

  /// 示例数据里已经是最终展示形态的 `9:12 AM` / `Yesterday`。
  final String? timeLabel;

  /// 真实通知的创建时间，用于按 `Today / Earlier` 分组和显示时间。
  final DateTime? createdAt;

  /// 分组的 key：`today` / `earlier`。
  final String group;
  final bool unread;

  /// 点通知跳到哪条任务 / 习惯（项目通知只标记已读）。
  final String? taskId;
  final String? habitId;
  final String? projectId;

  /// 服务端原始类型；简报与晚间回顾都归一成 [NotificationKind.brief]，
  /// 点按时靠它区分要打开哪个页面。
  final String? serverKind;

  String displayTitle(AppStrings s) => title?.isNotEmpty == true
      ? title!
      : (titleKey == null ? '' : s.notificationTitle(titleKey!));

  String displayBody(AppStrings s) => body?.isNotEmpty == true
      ? body!
      : (bodyKey == null ? '' : s.notificationBody(bodyKey!));

  String displayTime(AppStrings s) {
    final String? label = timeLabel;
    if (label != null) return s.notificationTime(label);
    final DateTime? moment = createdAt;
    return moment == null ? '' : s.notificationMoment(moment);
  }

  AppNotification copyWith({bool? unread}) => AppNotification(
    id: id,
    kind: kind,
    titleKey: titleKey,
    bodyKey: bodyKey,
    title: title,
    body: body,
    timeLabel: timeLabel,
    createdAt: createdAt,
    group: group,
    unread: unread ?? this.unread,
    taskId: taskId,
    habitId: habitId,
    projectId: projectId,
    serverKind: serverKind,
  );

  factory AppNotification.fromServer(NotificationData data, DateTime now) {
    final DateTime created = data.createdAt.toLocal();
    final bool isToday =
        created.year == now.year &&
        created.month == now.month &&
        created.day == now.day;
    // 服务端提醒标题是固定中文，按 App 当前语言在本地重译；正文是任务 / 习惯名。
    final String? titleKey = switch (data.kind) {
      'task_reminder' => 'task_reminder_title',
      'habit_reminder' => 'habit_reminder_title',
      'membership' => 'membership_granted_title',
      _ => null,
    };
    return AppNotification(
      id: data.id,
      kind: switch (data.kind) {
        'mention' || 'comment_added' => NotificationKind.mention,
        'task_assigned' || 'assignment' => NotificationKind.assignment,
        'brief' ||
        'morning_brief' ||
        'evening_review' => NotificationKind.brief,
        'habit_reminder' => NotificationKind.habit,
        'project_invitation' ||
        'invitation_accepted' ||
        'invitation_declined' ||
        'member_removed' => NotificationKind.project,
        'streak' => NotificationKind.streak,
        'membership' => NotificationKind.membership,
        'announcement' => NotificationKind.announcement,
        'content_moderation' => NotificationKind.moderation,
        _ => NotificationKind.reminder,
      },
      titleKey: titleKey,
      title: titleKey == null ? data.title : null,
      body: data.body,
      createdAt: created,
      group: isToday ? 'today' : 'earlier',
      unread: data.unread,
      taskId: data.taskId,
      habitId: data.habitId,
      projectId: data.projectId,
      serverKind: data.kind,
    );
  }
}

/// 通知中心的数据源。
///
/// 不注入 API 时（设计稿单页测试）继续用示例数据；主 App 注入
/// [NotificationApi] + [NotificationSocketClient]：REST 回放历史、
/// WebSocket 推送新通知，断线自动重连。
class NotificationsStore extends ChangeNotifier {
  NotificationsStore({
    NotificationApi? api,
    NotificationSocketClient? socket,
    List<AppNotification>? items,
    DateTime Function()? clock,
    this.onAccount,
    this.onIncoming,
    this.onReady,
  }) : _api = api,
       _socket = socket,
       _clock = clock ?? DateTime.now,
       _items =
           items ??
           (api == null && socket == null
               ? notificationsSample()
               : const <AppNotification>[]);

  /// 账号快照（`type=account`）：会员开通、账号被停用这类后台动作。
  ///
  /// 数据层不自己改会员状态——会员归 [MembershipStore]，登录态归
  /// [AuthRepository]，这里只把消息交出去，避免两个地方各存一份。
  final void Function(Map<String, dynamic> payload)? onAccount;

  /// 前台收到新通知：通知中心是被动入口，必须再给一次可见的反馈。
  final void Function(AppNotification item)? onIncoming;

  /// 每次握手成功（含断线重连）：用来补齐离线期间错过的状态。
  final VoidCallback? onReady;

  static const int _maxItems = 200;

  final NotificationApi? _api;
  final NotificationSocketClient? _socket;
  final DateTime Function() _clock;

  List<AppNotification> _items;
  NotificationFilter _filter = NotificationFilter.all;
  int _serverUnread = 0;
  bool _loading = false;
  String? _error;

  bool get isRemote => _api != null || _socket != null;
  bool get loading => _loading;
  String? get error => _error;

  List<AppNotification> get items => List<AppNotification>.unmodifiable(_items);
  NotificationFilter get filter => _filter;

  int get unreadCount => isRemote
      ? _serverUnread
      : _items.where((AppNotification n) => n.unread).length;

  int countOf(NotificationFilter filter) => switch (filter) {
    NotificationFilter.all => _items.length,
    NotificationFilter.reminders =>
      _items
          .where(
            (AppNotification n) =>
                n.kind == NotificationKind.reminder ||
                n.kind == NotificationKind.habit,
          )
          .length,
    NotificationFilter.mentions =>
      _items
          .where((AppNotification n) => n.kind == NotificationKind.mention)
          .length,
    NotificationFilter.assigned =>
      _items
          .where((AppNotification n) => n.kind == NotificationKind.assignment)
          .length,
    NotificationFilter.projects =>
      _items
          .where((AppNotification n) => n.kind == NotificationKind.project)
          .length,
  };

  List<AppNotification> get visible => <AppNotification>[
    for (final AppNotification n in _items)
      if (_matches(n, _filter)) n,
  ];

  List<AppNotification> inGroup(String group) => <AppNotification>[
    for (final AppNotification n in visible)
      if (n.group == group) n,
  ];

  static bool _matches(AppNotification n, NotificationFilter filter) =>
      switch (filter) {
        NotificationFilter.all => true,
        NotificationFilter.reminders =>
          n.kind == NotificationKind.reminder ||
              n.kind == NotificationKind.habit,
        NotificationFilter.mentions => n.kind == NotificationKind.mention,
        NotificationFilter.assigned => n.kind == NotificationKind.assignment,
        NotificationFilter.projects => n.kind == NotificationKind.project,
      };

  void setFilter(NotificationFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  Future<void> load() async {
    final NotificationApi? api = _api;
    if (api == null) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final NotificationFeed feed = await api.list();
      final DateTime now = _clock();
      _items = feed.items
          .map((NotificationData item) => AppNotification.fromServer(item, now))
          .toList(growable: false);
      _serverUnread = feed.unreadCount;
    } on ApiException catch (error) {
      _error = error.detail ?? '通知加载失败';
    } catch (error) {
      debugPrint('NotificationsStore.load failed: $error');
      _error = '通知加载失败';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void markRead(String id) {
    final int index = _items.indexWhere(
      (AppNotification n) => n.id == id && n.unread,
    );
    if (index < 0) return;
    _items = <AppNotification>[
      for (final AppNotification n in _items)
        if (n.id == id) n.copyWith(unread: false) else n,
    ];
    if (isRemote) _serverUnread = _serverUnread > 0 ? _serverUnread - 1 : 0;
    notifyListeners();
    final NotificationApi? api = _api;
    if (api != null) {
      unawaited(
        api.markRead(id).catchError((Object error) {
          debugPrint('markRead failed: $error');
        }),
      );
    }
  }

  void markAllRead() {
    if (unreadCount == 0) return;
    _items = <AppNotification>[
      for (final AppNotification n in _items) n.copyWith(unread: false),
    ];
    _serverUnread = 0;
    notifyListeners();
    final NotificationApi? api = _api;
    if (api != null) {
      unawaited(
        api.markAllRead().catchError((Object error) {
          debugPrint('markAllRead failed: $error');
        }),
      );
    }
  }

  /// K04 空状态预览用：清空后界面应自动落到 `Nothing new`。
  void clear() {
    if (_items.isEmpty && unreadCount == 0) return;
    _items = <AppNotification>[];
    _serverUnread = 0;
    notifyListeners();
    final NotificationApi? api = _api;
    if (api != null) {
      unawaited(
        api.clear().catchError((Object error) {
          debugPrint('clear notifications failed: $error');
        }),
      );
    }
  }

  // ── 实时通道 ──────────────────────────────────────────────────────────────

  bool _detached = true;
  bool _connecting = false;
  int _generation = 0;
  int _reconnectAttempt = 0;
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;

  /// 登录完成后调用：拉一次历史并建立 WebSocket。
  void attach() {
    if (!isRemote) return;
    _detached = false;
    _generation += 1;
    _reconnectAttempt = 0;
    unawaited(load());
    unawaited(_openSocket(_generation));
  }

  /// 退出登录 / 切换账号：断线并清掉上一个账号的通知。
  void detach() {
    if (_detached && _items.isEmpty && unreadCount == 0) return;
    _detached = true;
    _generation += 1;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    unawaited(_closeSocket());
    _items = <AppNotification>[];
    _serverUnread = 0;
    _loading = false;
    _error = null;
    notifyListeners();
  }

  Future<void> _closeSocket() async {
    final StreamSubscription<dynamic>? subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
    final WebSocketChannel? channel = _channel;
    _channel = null;
    await channel?.sink.close();
  }

  Future<void> _openSocket(int generation) async {
    final NotificationSocketClient? socket = _socket;
    if (socket == null ||
        _detached ||
        generation != _generation ||
        _connecting) {
      return;
    }
    _connecting = true;
    try {
      final WebSocketChannel channel = await socket.connect();
      if (_detached || generation != _generation) {
        await channel.sink.close();
        return;
      }
      _channel = channel;
      _reconnectAttempt = 0;
      _subscription = channel.stream.listen(
        (dynamic raw) => _onSocketMessage(raw, generation),
        onDone: () => _onSocketClosed(generation),
        onError: (Object error) => _onSocketClosed(generation),
        cancelOnError: true,
      );
    } catch (error) {
      debugPrint('notification socket connect failed: $error');
      _scheduleReconnect(generation);
    } finally {
      _connecting = false;
    }
  }

  void _onSocketClosed(int generation) {
    if (_detached || generation != _generation) return;
    final int? closeCode = _channel?.closeCode;
    unawaited(_closeSocket());
    final NotificationSocketClient? socket = _socket;
    if (closeCode == 4401 && socket != null) {
      unawaited(
        socket.refreshAccessToken().whenComplete(() {
          _scheduleReconnect(generation, immediate: true);
        }),
      );
      return;
    }
    _scheduleReconnect(generation);
  }

  void _scheduleReconnect(int generation, {bool immediate = false}) {
    if (_detached || generation != _generation) return;
    final int seconds = immediate
        ? 1
        : (1 << _reconnectAttempt.clamp(0, 4)).clamp(2, 30);
    _reconnectAttempt += 1;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(
      Duration(seconds: seconds),
      () => unawaited(_openSocket(generation)),
    );
  }

  /// 网络刚恢复：不再等退避计时器，直接换一条新连接。
  ///
  /// 断网期间旧通道可能已经半死（服务端一直没收到 close），重新握手最稳妥；
  /// 连上后服务端会先回 `ready`，上层据此补拉离线期间错过的状态。
  void reconnectNow() {
    if (_detached || _socket == null) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _reconnectAttempt = 0;
    _generation += 1;
    final int generation = _generation;
    unawaited(_closeSocket().then((_) => _openSocket(generation)));
  }

  void _onSocketMessage(dynamic raw, int generation) {
    if (_detached || generation != _generation) return;
    final dynamic decoded = raw is String ? jsonDecode(raw) : raw;
    if (decoded is! Map<String, dynamic>) return;
    handleSocketMessage(decoded);
  }

  /// 处理一条实时消息；单独抽出来是为了让测试不依赖真的 WebSocket。
  void handleSocketMessage(Map<String, dynamic> decoded) {
    final String type = decoded['type'] as String? ?? '';
    switch (type) {
      case 'ready':
        _serverUnread = (decoded['unread_count'] as num?)?.toInt() ?? 0;
        notifyListeners();
        onReady?.call();
      case 'unread':
        _serverUnread = (decoded['unread_count'] as num?)?.toInt() ?? 0;
        notifyListeners();
      case 'account':
        onAccount?.call(decoded);
      case 'notification':
        final dynamic payload = decoded['notification'];
        if (payload is! Map<String, dynamic>) return;
        final NotificationData data = NotificationData.fromJson(payload);
        if (_items.any((AppNotification n) => n.id == data.id)) return;
        final AppNotification item = AppNotification.fromServer(data, _clock());
        _items = <AppNotification>[
          item,
          ..._items,
        ].take(_maxItems).toList(growable: false);
        notifyListeners();
        onIncoming?.call(item);
    }
  }

  @override
  void dispose() {
    _detached = true;
    _generation += 1;
    _reconnectTimer?.cancel();
    unawaited(_closeSocket());
    super.dispose();
  }
}

/// K03 的 5 条通知（文案与时间逐项来自设计稿）。
List<AppNotification> notificationsSample() => const <AppNotification>[
  AppNotification(
    id: 'n1',
    kind: NotificationKind.mention,
    titleKey: 'mention_title',
    bodyKey: 'mention_body',
    timeLabel: '9:12 AM',
    group: 'today',
    unread: true,
  ),
  AppNotification(
    id: 'n2',
    kind: NotificationKind.assignment,
    titleKey: 'assign_title',
    bodyKey: 'assign_body',
    timeLabel: '8:40 AM',
    group: 'today',
    unread: true,
  ),
  AppNotification(
    id: 'n3',
    kind: NotificationKind.brief,
    titleKey: 'brief_title',
    bodyKey: 'brief_body',
    timeLabel: '7:45 AM',
    group: 'today',
  ),
  AppNotification(
    id: 'n4',
    kind: NotificationKind.reminder,
    titleKey: 'reminder_title',
    bodyKey: 'reminder_body',
    timeLabel: 'Yesterday',
    group: 'earlier',
  ),
  AppNotification(
    id: 'n5',
    kind: NotificationKind.streak,
    titleKey: 'streak_title',
    bodyKey: 'streak_body',
    timeLabel: 'Yesterday',
    group: 'earlier',
  ),
];
