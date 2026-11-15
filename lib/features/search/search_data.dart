import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';

/// K · Search & Notifications 的数据层。
///
/// 搜索不另建索引：直接查 [InboxStore] 的任务与项目，再加一条示例评论。
/// 这样结果与 D 分区的数据永远一致（在 Inbox 删了任务，搜索立刻搜不到），
/// 也避免维护第二份假数据。真实产品里这里会换成全文索引。

/// 最近搜索（K01 `Recent` 三行）。
class SearchRecent {
  const SearchRecent(this.text, {this.isProject = false});

  final String text;

  /// `#Studio` 这类项目检索带井号，显示时保持原样。
  final bool isProject;
}

/// 示例历史按当前语言给默认词：中文界面下点「报销单」能命中中文任务标题。
List<SearchRecent> searchRecentSample(AppStrings s) => <SearchRecent>[
  SearchRecent(s.searchRecentExpense),
  SearchRecent('#${s.inboxProjectName('Studio')}', isProject: true),
  SearchRecent(s.searchRecentPerson),
];

/// K02 的评论结果（评论还没有数据模型，先按设计稿写一条示例）。
class SearchComment {
  const SearchComment({
    required this.authorKey,
    required this.taskTitleKey,
    required this.bodyKey,
  });

  final String authorKey;
  final String taskTitleKey;
  final String bodyKey;
}

const SearchComment searchCommentSample = SearchComment(
  authorKey: 'jonah',
  taskTitleKey: 'draft_q4_brief',
  bodyKey: 'comment_goals_doc',
);

/// 搜索结果：按分类分组，条数用于 K02 的 chip 文案（`Tasks 4`）。
class SearchResults {
  const SearchResults({
    required this.tasks,
    required this.projects,
    required this.comments,
  });

  final List<String> tasks;
  final List<String> projects;
  final List<SearchComment> comments;

  int get total => tasks.length + projects.length + comments.length;
  bool get isEmpty => total == 0;
}

/// 通知种类决定图标与筛选归属（Mentions / Assigned）。
enum NotificationKind { mention, assignment, brief, reminder, streak }

enum NotificationFilter { all, mentions, assigned }

class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.titleKey,
    required this.bodyKey,
    required this.timeLabel,
    required this.group,
    this.unread = false,
    this.taskId,
  });

  final String id;
  final NotificationKind kind;
  final String titleKey;
  final String bodyKey;

  /// `9:12 AM` / `Yesterday`：设计稿里时间戳已经是最终展示形态，
  /// 不参与语言切换（英文缩写中英文都用）。
  final String timeLabel;

  /// 分组的 key：`today` / `earlier`。
  final String group;
  final bool unread;

  /// 点通知跳到哪条任务（暂只用于高亮，未接跳转时忽略）。
  final String? taskId;

  AppNotification copyWith({bool? unread}) => AppNotification(
    id: id,
    kind: kind,
    titleKey: titleKey,
    bodyKey: bodyKey,
    timeLabel: timeLabel,
    group: group,
    unread: unread ?? this.unread,
    taskId: taskId,
  );
}

class NotificationsStore extends ChangeNotifier {
  NotificationsStore({List<AppNotification>? items})
    : _items = items ?? notificationsSample();

  List<AppNotification> _items;
  NotificationFilter _filter = NotificationFilter.all;

  List<AppNotification> get items => List<AppNotification>.unmodifiable(_items);
  NotificationFilter get filter => _filter;

  int get unreadCount => _items.where((AppNotification n) => n.unread).length;

  int countOf(NotificationFilter filter) => switch (filter) {
    NotificationFilter.all => _items.length,
    NotificationFilter.mentions =>
      _items
          .where((AppNotification n) => n.kind == NotificationKind.mention)
          .length,
    NotificationFilter.assigned =>
      _items
          .where((AppNotification n) => n.kind == NotificationKind.assignment)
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
        NotificationFilter.mentions => n.kind == NotificationKind.mention,
        NotificationFilter.assigned => n.kind == NotificationKind.assignment,
      };

  void setFilter(NotificationFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  void markRead(String id) {
    if (!_items.any((AppNotification n) => n.id == id && n.unread)) return;
    _items = <AppNotification>[
      for (final AppNotification n in _items)
        if (n.id == id) n.copyWith(unread: false) else n,
    ];
    notifyListeners();
  }

  void markAllRead() {
    if (unreadCount == 0) return;
    _items = <AppNotification>[
      for (final AppNotification n in _items) n.copyWith(unread: false),
    ];
    notifyListeners();
  }

  /// K04 空状态预览用：清空后界面应自动落到 `Nothing new`。
  void clear() {
    if (_items.isEmpty) return;
    _items = <AppNotification>[];
    notifyListeners();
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
