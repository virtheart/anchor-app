import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_store.dart';

/// D · Inbox & Projects 的数据层。
///
/// 全部用本地内存 + 示例数据（与 B · Today 一致的做法），因为项目还没有后端；
/// 但交互是真的：勾选、删除、改期、新建项目、triage 决策都会改这里的列表并
/// 通知界面重建。等接后端时只替换 [InboxStore] 的方法体，页面不用动。
///
/// 文案一律存 key（`titleKey` / `dueKey` / `sourceKey`…），显示时由
/// `AppStrings` 现场解析 —— 切语言时页面重建，State 里的完成态与 triage
/// 进度都不会丢。

enum InboxPriority { p1, p2, p3, p4 }

extension InboxPriorityX on InboxPriority {
  String get label => switch (this) {
    InboxPriority.p1 => 'P1',
    InboxPriority.p2 => 'P2',
    InboxPriority.p3 => 'P3',
    InboxPriority.p4 => 'P4',
  };

  /// P4 是「无优先级」，不参与 D01 的实心强调。
  bool get strong => this == InboxPriority.p1;

  int get rank => switch (this) {
    InboxPriority.p1 => 1,
    InboxPriority.p2 => 2,
    InboxPriority.p3 => 3,
    InboxPriority.p4 => 4,
  };
}

/// D01 的两个时间分组。
enum InboxBucket { thisWeek, someday }

/// 项目内的分组（D04 的 `Brief 3` / `Assets 5`；D05 把它显示成卡片上的标签）。
enum InboxSection { brief, assets, comms, web, design }

extension InboxSectionX on InboxSection {
  String get label => switch (this) {
    InboxSection.brief => 'Brief',
    InboxSection.assets => 'Assets',
    InboxSection.comms => 'Comms',
    InboxSection.web => 'Web',
    InboxSection.design => 'Design',
  };
}

/// 项目色：D06 的 8 个色点，色值取语义色 accent/*（深色下自动提亮）。
enum InboxProjectColor { red, orange, green, teal, blue, indigo, purple, pink }

extension InboxProjectColorX on InboxProjectColor {
  Color colorOf(AppSemanticColors c) => switch (this) {
    InboxProjectColor.red => c.accentRed,
    InboxProjectColor.orange => c.accentOrange,
    InboxProjectColor.green => c.accentGreen,
    InboxProjectColor.teal => c.accentSky,
    InboxProjectColor.blue => c.accentSky,
    InboxProjectColor.indigo => c.accentPurple,
    InboxProjectColor.purple => c.accentPurple,
    InboxProjectColor.pink => c.accentPink,
  };
}

/// 项目图标：D06 可选 7 个，D03 列表统一用井号。
enum InboxProjectIcon {
  home,
  briefcase,
  rocket,
  heart,
  book,
  plane,
  gift,
  hash,
}

extension InboxProjectIconX on InboxProjectIcon {
  IconData get data => switch (this) {
    InboxProjectIcon.home => Icons.home_outlined,
    InboxProjectIcon.briefcase => Icons.work_outline,
    InboxProjectIcon.rocket => Icons.rocket_launch_outlined,
    InboxProjectIcon.heart => Icons.favorite_border,
    InboxProjectIcon.book => Icons.menu_book_outlined,
    InboxProjectIcon.plane => Icons.flight_outlined,
    InboxProjectIcon.gift => Icons.card_giftcard,
    InboxProjectIcon.hash => Icons.tag,
  };
}

enum InboxProjectView { list, board, timeline }

/// 项目：`done/total` 是显式字段而不是从任务列表算出来的。
///
/// 设计稿 D03 的五个项目各有独立进度（8/14、15/22…），而项目详情页只展示
/// 其中几条示例任务；如果按任务列表算，数字会对不上稿子。
class InboxProject {
  const InboxProject({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.done,
    required this.total,
    this.dueKey,
    this.members = 3,
    this.defaultView = InboxProjectView.list,
    this.shareWith,
    this.shared = false,
    this.myRole = 'owner',
    this.pendingInvites = 0,
  });

  final String id;
  final String name;
  final InboxProjectIcon icon;
  final InboxProjectColor color;
  final int done;
  final int total;

  /// `nov21` 之类；null = 还没排期。
  final String? dueKey;
  final int members;
  final InboxProjectView defaultView;

  /// `Just me` / `Team` 之类的分享范围，D06 里可选。
  final String? shareWith;

  /// 服务端返回的共享标记（多人、或有待接受的邀请）。
  final bool shared;

  /// owner / editor / viewer；多人项目里决定能否编辑任务与邀请成员。
  final String myRole;
  final int pendingInvites;

  bool get canEdit => myRole != 'viewer';

  double get progress => total == 0 ? 0 : done / total;

  /// 共享项目 = 通过邀请加入、有多名成员的项目；只有自己的项目 members 为 1。
  /// 新建时选了「共享给 Team」的项目也先按共享算，成员还没真正加入。
  bool get isShared => shared || members > 1 || shareWith != null;

  InboxProject copyWith({
    int? done,
    int? total,
    InboxProjectView? defaultView,
    String? shareWith,
  }) => InboxProject(
    id: id,
    name: name,
    icon: icon,
    color: color,
    done: done ?? this.done,
    total: total ?? this.total,
    dueKey: dueKey,
    members: members,
    defaultView: defaultView ?? this.defaultView,
    shareWith: shareWith ?? this.shareWith,
    shared: shared,
    myRole: myRole,
    pendingInvites: pendingInvites,
  );
}

/// 一条任务。字段按 D01 / D04 / D05 / D07 里真正出现过的元素取。
class InboxTask {
  const InboxTask({
    required this.id,
    required this.titleKey,
    required this.priority,
    required this.bucket,
    this.projectId,
    this.projectName,
    this.projectColor,
    this.dueKey,
    this.scheduledOn,
    this.scheduledTime,
    this.sourceKey,
    this.noteKey,
    this.section,
    this.subtaskProgress,
    this.assigneeKey,
    this.assigneeId,
    this.assigneeName,
    this.done = false,
    this.highlighted = false,
    this.parked = false,
    this.addedAtKey,

    /// D05 看板「进行中」列。设计稿的看板按状态分列，模型里没有真正的
    /// 工作流状态，先用这个布尔值区分 To do / Doing。
    this.doing = false,
  });

  final String id;
  final String titleKey;
  final InboxPriority priority;
  final InboxBucket bucket;
  final String? projectId;
  final String? projectName;
  final String? projectColor;

  /// 真实后端任务带结构化日期；示例数据仍用 [dueKey]。
  final DateTime? scheduledOn;
  final TimeOfDay? scheduledTime;

  /// 具体日期（`today` / `fri` / `nov18`）；与 [sourceKey] 互斥 ——
  /// 有日期用时钟图标，没有日期用收件箱图标 + 相对时间。
  final String? dueKey;
  final String? sourceKey;

  /// D02 triage 卡上的描述（只有进 triage 的几条才有）。
  final String? noteKey;

  final InboxSection? section;
  final String? subtaskProgress;
  final String? assigneeKey;

  /// 真实负责人（共享项目任务）。
  final String? assigneeId;
  final String? assigneeName;
  final bool done;

  /// D04 第一条任务的黄色高亮标记。
  final bool highlighted;

  /// 已明确「以后再说」的搁置标记（后端仍存放在 `triaged_at` 里）。
  /// 只有 D02 的「以后」会写它；它不是「看过」的意思。
  final bool parked;

  /// D02 卡顶部的 `Added today, 8:12 AM`。
  final String? addedAtKey;

  /// D05 看板：true = 在 Doing 列。
  final bool doing;

  /// 是否已排期。真实后端只有 [scheduledOn]，示例数据只有 [dueKey]；
  /// 凡是「有没有日期」的判断都走这里，避免两套数据模型各判各的。
  bool get isScheduled => scheduledOn != null || dueKey != null;

  /// 是否还需要整理：未完成，且三个归宿（日期 / 项目 / 搁置）一个都没有。
  /// 只在状态变化时实时计算，不再依赖「是否点过整理」这种一次性标记。
  bool get needsTriage => !done && !isScheduled && projectId == null && !parked;

  InboxTask copyWith({
    InboxBucket? bucket,
    bool? done,
    bool? parked,
    InboxPriority? priority,
    String? projectId,
    String? projectName,
    String? projectColor,
    String? dueKey,
    String? assigneeKey,
    String? assigneeId,
    String? assigneeName,
    bool clearAssignee = false,

    /// true 时把 [dueKey] 直接写进去（含写成 null），用于「排期后清掉相对时间」。
    bool replaceDue = false,
    bool clearSource = false,
  }) => InboxTask(
    id: id,
    titleKey: titleKey,
    priority: priority ?? this.priority,
    bucket: bucket ?? this.bucket,
    projectId: projectId ?? this.projectId,
    projectName: projectName ?? this.projectName,
    projectColor: projectColor ?? this.projectColor,
    dueKey: replaceDue ? dueKey : (dueKey ?? this.dueKey),
    scheduledOn: scheduledOn,
    scheduledTime: scheduledTime,
    sourceKey: clearSource ? null : sourceKey,
    noteKey: noteKey,
    section: section,
    subtaskProgress: subtaskProgress,
    assigneeKey: clearAssignee ? null : (assigneeKey ?? this.assigneeKey),
    assigneeId: clearAssignee ? null : (assigneeId ?? this.assigneeId),
    assigneeName: clearAssignee ? null : (assigneeName ?? this.assigneeName),
    done: done ?? this.done,
    highlighted: highlighted,
    parked: parked ?? this.parked,
    addedAtKey: addedAtKey,
    doing: doing,
  );
}

/// D07 的四个象限。
enum PriorityQuadrant { doFirst, schedule, delegate, later }

extension PriorityQuadrantX on PriorityQuadrant {
  int get rank => switch (this) {
    PriorityQuadrant.doFirst => 1,
    PriorityQuadrant.schedule => 2,
    PriorityQuadrant.delegate => 3,
    PriorityQuadrant.later => 4,
  };
}

/// Inbox 的全部可变状态。D01 / D02 / D03 / D04 / D05 / D07 共用一个实例，
/// 由 Inbox Tab 持有并向下传，这样从 Browse 进项目、返回时数字是同步的。
class InboxStore extends ChangeNotifier {
  InboxStore({
    List<InboxTask>? tasks,
    List<InboxTask>? projectTasks,
    List<InboxProject>? projects,
    TaskStore? remote,
  }) : _tasks = tasks ?? inboxSampleTasks(),
       _projectItems = projectTasks ?? projectSampleTasks(),
       _projects = projects ?? inboxSampleProjects() {
    if (remote != null) attach(remote);
  }

  TaskStore? _remote;
  bool _disposed = false;

  bool get attached => _remote != null;

  /// 接入真实任务仓后，所有读操作都改为从 [TaskStore] 派生；未接入时继续用
  /// 页面内示例数据，保持设计稿预览与既有测试可独立运行。
  void attach(TaskStore store) {
    if (identical(_remote, store)) return;
    _remote?.removeListener(_onRemoteChanged);
    _remote = store;
    store.addListener(_onRemoteChanged);
  }

  void detach() {
    _remote?.removeListener(_onRemoteChanged);
    _remote = null;
  }

  void _onRemoteChanged() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    detach();
    super.dispose();
  }

  List<InboxTask> get _sourceTasks {
    final TaskStore? remote = _remote;
    if (remote == null) return _tasks;
    return remote.tasks.map(_fromTask).toList(growable: false);
  }

  /// Inbox 自己的任务（D01 / D02 / D07 用）。
  List<InboxTask> _tasks;

  /// 项目内的任务（D04 / D05 用）。与 [_tasks] 分开存：设计稿里 Inbox 的
  /// 任务可以「归属」某项目（显示项目色点），但项目详情页列的是另一组任务，
  /// 两者混在一个列表里会让 D01 的徽标数字算错。
  List<InboxTask> _projectItems;

  List<InboxProject> _projects;

  List<InboxTask> get tasks => List<InboxTask>.unmodifiable(_sourceTasks);

  List<InboxTask> get projectItems {
    final TaskStore? remote = _remote;
    if (remote == null) return List<InboxTask>.unmodifiable(_projectItems);
    final Map<String, InboxTask> merged = <String, InboxTask>{};
    for (final TaskData task in remote.tasks) {
      if (task.projectId != null) {
        merged[task.id] = _fromTask(task);
      }
    }
    for (final ProjectData project in remote.projects) {
      for (final TaskData task in remote.projectTasks(project.id)) {
        merged[task.id] = _fromTask(task);
      }
    }
    return List<InboxTask>.unmodifiable(merged.values);
  }

  List<InboxProject> get projects {
    final TaskStore? remote = _remote;
    if (remote == null) return List<InboxProject>.unmodifiable(_projects);
    return List<InboxProject>.unmodifiable(remote.projects.map(_fromProject));
  }

  /// L01 的 Shared projects：多人项目或仍有待接受邀请的项目。
  List<InboxProject> get sharedProjects {
    if (_remote != null) {
      return List<InboxProject>.unmodifiable(
        projects.where((InboxProject p) => p.isShared),
      );
    }
    return List<InboxProject>.unmodifiable(
      _projects.where((InboxProject p) => p.isShared),
    );
  }

  /// 拉取项目内全部成员的任务（M8 起项目页对成员可见）。
  Future<void> loadProjectTasks(String projectId, {bool force = false}) async {
    await _remote?.loadProjectTasks(projectId, force: force);
  }

  /// 接受邀请后重新对齐项目与任务；未接后端时只刷新本地视图。
  Future<void> refresh() async {
    final TaskStore? remote = _remote;
    if (remote != null) {
      await remote.refreshAll();
      return;
    }
    notifyListeners();
  }

  /// D07 优先级矩阵看「所有还开着的任务」，Inbox 与项目一起算。
  List<InboxTask> get allOpenTasks {
    if (_remote != null) {
      final Map<String, InboxTask> merged = <String, InboxTask>{};
      for (final InboxTask t in _sourceTasks) {
        if (!t.done) merged[t.id] = t;
      }
      for (final InboxTask t in projectItems) {
        if (!t.done) merged[t.id] = t;
      }
      return List<InboxTask>.unmodifiable(merged.values);
    }
    return <InboxTask>[
      for (final InboxTask t in <InboxTask>[..._tasks, ..._projectItems])
        if (!t.done) t,
    ];
  }

  /// D01 标题右侧的徽标：未完成条数。
  int get pendingCount => _sourceTasks.where((InboxTask t) => !t.done).length;

  /// Triage tip 的条数、D02 的 `3 of 6` 分母都来自这里。
  /// 只有「没有日期、没有项目、也没搁置」的未完任务才需要整理。
  int get triageCount =>
      _sourceTasks.where((InboxTask t) => t.needsTriage).length;

  bool get hasTriage => triageCount > 0;

  List<InboxTask> bucketTasks(InboxBucket bucket) => <InboxTask>[
    for (final InboxTask t in _sourceTasks)
      if (t.bucket == bucket && !t.done) t,
  ];

  /// Triage 队列：还没有归宿的未完任务；P1 排前面，同优先级保持录入顺序。
  List<InboxTask> get triageQueue {
    final List<InboxTask> queue = <InboxTask>[
      for (final InboxTask t in _sourceTasks)
        if (t.needsTriage) t,
    ];
    // Dart 的 List.sort 不保证稳定：同优先级按录入顺序兜底，避免每次刷新乱跳。
    final Map<String, int> order = <String, int>{
      for (int i = 0; i < queue.length; i++) queue[i].id: i,
    };
    queue.sort((InboxTask a, InboxTask b) {
      final int byPriority = a.priority.rank.compareTo(b.priority.rank);
      return byPriority != 0
          ? byPriority
          : order[a.id]!.compareTo(order[b.id]!);
    });
    return queue;
  }

  List<InboxTask> projectTasks(String projectId) {
    final TaskStore? remote = _remote;
    if (remote != null) {
      final Map<String, InboxTask> merged = <String, InboxTask>{};
      for (final TaskData task in remote.projectTasks(projectId)) {
        merged[task.id] = _fromTask(task);
      }
      // 项目页还没拉到全员任务时，至少把当前用户已归到该项目的任务显示出来。
      for (final TaskData task in remote.tasks) {
        if (task.projectId == projectId) merged[task.id] = _fromTask(task);
      }
      return List<InboxTask>.unmodifiable(merged.values);
    }
    return <InboxTask>[
      for (final InboxTask t in projectItems)
        if (t.projectId == projectId) t,
    ];
  }

  /// 项目内按 section 分组（D04 的折叠分组 / D05 的看板列）。
  /// 未分组的真实任务不硬塞进「Brief」：返回空，由项目页单列一组。
  Map<InboxSection, List<InboxTask>> tasksBySection(String projectId) {
    final Map<InboxSection, List<InboxTask>> grouped =
        <InboxSection, List<InboxTask>>{};
    for (final InboxTask t in projectTasks(projectId)) {
      final InboxSection? section = t.section;
      if (section == null) continue;
      grouped.putIfAbsent(section, () => <InboxTask>[]).add(t);
    }
    return grouped;
  }

  InboxProject? projectById(String id) {
    for (final InboxProject p in projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// D03 顶部四张统计卡：接入真实任务后按当前未完成任务实时计算。
  InboxBrowseStats get browseStats {
    final TaskStore? remote = _remote;
    if (remote == null) return const InboxBrowseStats();
    final DateTime today = remote.today;
    final DateTime upcomingStart = today.add(const Duration(days: 1));
    final DateTime upcomingEnd = today.add(const Duration(days: 7));
    int todayCount = 0;
    int upcoming = 0;
    int priorityOne = 0;
    int assigned = 0;
    for (final TaskData task in remote.tasks) {
      if (task.doneOn(today)) continue;
      if (task.isScheduledOn(today)) todayCount += 1;
      final DateTime? day = task.scheduledOn;
      if (day != null &&
          !day.isBefore(upcomingStart) &&
          !day.isAfter(upcomingEnd)) {
        upcoming += 1;
      }
      if (task.priority == 1) priorityOne += 1;
      if (remote.userId != null && task.assigneeId == remote.userId) {
        assigned += 1;
      }
    }
    return InboxBrowseStats(
      today: todayCount,
      upcoming: upcoming,
      priorityOne: priorityOne,
      assigned: assigned,
    );
  }

  /// D07 四象限的成员。设计稿没有「紧急/重要」字段，用优先级 + 是否排期推导，
  /// 规则集中在这里，避免四个象限各算各的。
  List<InboxTask> quadrantTasks(PriorityQuadrant q) => <InboxTask>[
    for (final InboxTask t in allOpenTasks)
      if (quadrantOf(t) == q) t,
  ];

  static PriorityQuadrant quadrantOf(InboxTask t) => switch (t.priority) {
    InboxPriority.p1 => PriorityQuadrant.doFirst,
    InboxPriority.p2 =>
      t.isScheduled ? PriorityQuadrant.schedule : PriorityQuadrant.delegate,
    InboxPriority.p3 || InboxPriority.p4 => PriorityQuadrant.later,
  };

  Future<void> toggleDone(String id) async {
    final TaskStore? remote = _remote;
    if (remote != null) {
      final TaskData? task = remote.taskById(id);
      if (task == null) return;
      await remote.setDone(id, !task.doneOn(remote.today), on: remote.today);
      return;
    }
    _tasks = <InboxTask>[
      for (final InboxTask t in _tasks)
        if (t.id == id) t.copyWith(done: !t.done) else t,
    ];
    notifyListeners();
  }

  Future<void> deleteTask(String id) async {
    final TaskStore? remote = _remote;
    if (remote != null) {
      await remote.deleteTask(id);
      return;
    }
    _tasks = <InboxTask>[
      for (final InboxTask t in _tasks)
        if (t.id != id) t,
    ];
    notifyListeners();
  }

  /// C01 记录卡提交：把识别出来的标题 / 日期 / 优先级 / 项目落成一条 Inbox 任务。
  ///
  /// 标题与日期直接用**用户输入的原文**：它们不在
  /// [AppStrings.inboxTaskTitle] / [AppStrings.inboxDue] 的映射表里，查不到时
  /// 原样返回，所以「key 即文案」这条路是通的 —— 用户写什么就显示什么，
  /// 不该被翻译。带日期的进「本周」，不带的进「以后」；没有日期也没有
  /// 项目的新任务会自然出现在 D01 的整理提示里。
  Future<InboxTask> addCaptured({
    required String title,
    String? dueLabel,
    InboxPriority priority = InboxPriority.p3,
    String? projectId,
    DateTime? scheduledOn,
    TimeOfDay? scheduledTime,
    DateTime? endOn,
    String? dailyReminderTime,
    String repeatKind = 'never',
    List<int> repeatWeekdays = const <int>[],
    String repeatEnd = 'never',
    DateTime? repeatEndOn,
    int? repeatCount,
    int? durationMinutes,
    String reminder = 'none',
    bool inferDateFromTime = true,
  }) async {
    final TaskStore? remote = _remote;
    if (remote != null) {
      // 自然语言只写时间时按最近的未来时刻补日期；手动选择「不设日期」不补。
      DateTime? effectiveOn = scheduledOn;
      TimeOfDay? effectiveTime = scheduledTime;
      if (scheduledTime != null && effectiveOn == null && inferDateFromTime) {
        final DateTime now = remote.now;
        final bool passed =
            now.hour > scheduledTime.hour ||
            (now.hour == scheduledTime.hour &&
                now.minute >= scheduledTime.minute);
        final DateTime today = remote.today;
        effectiveOn = passed
            ? DateTime(today.year, today.month, today.day + 1)
            : today;
      }

      DateTime? effectiveEnd = endOn;
      String? effectiveDailyReminder = dailyReminderTime;
      String effectiveRepeatKind = repeatKind;
      List<int> effectiveWeekdays = repeatWeekdays;
      String effectiveRepeatEnd = repeatEnd;
      DateTime? effectiveRepeatEndOn = repeatEndOn;
      int? effectiveRepeatCount = repeatCount;
      String effectiveReminder = reminder;

      if (effectiveOn == null) {
        effectiveTime = null;
        effectiveEnd = null;
        effectiveDailyReminder = null;
        effectiveRepeatKind = 'never';
        effectiveWeekdays = const <int>[];
        effectiveRepeatEnd = 'never';
        effectiveRepeatEndOn = null;
        effectiveRepeatCount = null;
        effectiveReminder = 'none';
      } else if (effectiveRepeatKind != 'never') {
        effectiveEnd = null;
        effectiveDailyReminder = null;
      } else {
        effectiveWeekdays = const <int>[];
        effectiveRepeatEnd = 'never';
        effectiveRepeatEndOn = null;
        effectiveRepeatCount = null;
        if (effectiveEnd != null && !effectiveEnd.isAfter(effectiveOn)) {
          effectiveEnd = null;
        }
      }

      final TaskData created = await remote.createTask(
        title: title,
        priority: priority.rank,
        projectId: projectId,
        scheduledOn: effectiveOn,
        scheduledTime: effectiveTime == null
            ? null
            : formatApiTime(effectiveTime),
        durationMinutes: durationMinutes,
        reminder: effectiveReminder,
        endOn: effectiveEnd,
        dailyReminderTime: effectiveDailyReminder,
        repeatKind: effectiveRepeatKind,
        repeatWeekdays: effectiveWeekdays,
        repeatEnd: effectiveRepeatEnd,
        repeatEndOn: effectiveRepeatEndOn,
        repeatCount: effectiveRepeatCount,
      );
      return _fromTask(created);
    }
    final InboxTask task = InboxTask(
      id: 'c${DateTime.now().microsecondsSinceEpoch}',
      titleKey: title,
      priority: priority,
      bucket: dueLabel == null ? InboxBucket.someday : InboxBucket.thisWeek,
      projectId: projectId,
      dueKey: dueLabel,
      sourceKey: dueLabel == null ? 'addedToday' : null,
    );
    if (projectId == null) {
      _tasks = <InboxTask>[task, ..._tasks];
    } else {
      _projectItems = <InboxTask>[task, ..._projectItems];
    }
    notifyListeners();
    return task;
  }

  /// Triage 的六个动作最终只落到三种归宿：某一天、Someday（搁置）、删除。
  ///
  /// 是否还会出现在整理队列里完全由状态决定：定了日期、归了项目、或点了
  /// 「以后」，三者任一即可离开；反过来，清掉日期 / 项目也会自动回来。
  Future<void> schedule(String id, InboxBucket bucket, {String? dueKey}) async {
    final bool parked = dueKey == null;
    final TaskStore? remote = _remote;
    if (remote != null) {
      final DateTime? date = _dateForDueKey(dueKey);
      await remote.updateTask(id, <String, dynamic>{
        'scheduled_on': date == null ? null : formatApiDate(date),
        'scheduled_time': null,
        'triaged': parked,
      });
      return;
    }
    _tasks = <InboxTask>[
      for (final InboxTask t in _tasks)
        if (t.id == id)
          t.copyWith(
            bucket: bucket,
            parked: parked,
            dueKey: dueKey,
            replaceDue: true,
            clearSource: dueKey != null,
          )
        else
          t,
    ];
    notifyListeners();
  }

  /// Triage「选日期」：按用户选择的任意日期排期（可选带时间）。
  ///
  /// 与 [schedule] 的 `Today / Tomorrow` 不同，这里不依赖 `dueKey` 映射，
  /// 直接把日期写进后端；本地预览把日期折成 `Nov 21` 这类 key 供列表展示。
  Future<void> scheduleOn(String id, DateTime date, {TimeOfDay? time}) async {
    final TaskStore? remote = _remote;
    if (remote != null) {
      final Map<String, dynamic> patch = <String, dynamic>{
        'scheduled_on': formatApiDate(date),
        // 有了日期就有一个归宿，顺带把之前的搁置标记清掉。
        'triaged': false,
      };
      // 只选了日期时不覆盖已有时间：改期不该顺手清掉提醒。
      if (time != null) patch['scheduled_time'] = formatApiTime(time);
      await remote.updateTask(id, patch);
      return;
    }
    _tasks = <InboxTask>[
      for (final InboxTask t in _tasks)
        if (t.id == id)
          t.copyWith(
            bucket: InboxBucket.thisWeek,
            parked: false,
            dueKey: _projectDueKey(date),
            replaceDue: true,
            clearSource: true,
          )
        else
          t,
    ];
    notifyListeners();
  }

  Future<void> assignToProject(String id, String projectId) async {
    final TaskStore? remote = _remote;
    if (remote != null) {
      await remote.updateTask(id, <String, dynamic>{
        'project_id': projectId,
        // 项目本身就是归宿，原来的搁置标记不再需要。
        'triaged': false,
      });
      return;
    }
    _tasks = <InboxTask>[
      for (final InboxTask t in _tasks)
        if (t.id == id) t.copyWith(projectId: projectId, parked: false) else t,
    ];
    notifyListeners();
  }

  /// D06 新建项目：返回值让调用方直接 push 项目页。
  Future<InboxProject> createProject({
    required String name,
    required InboxProjectColor color,
    required InboxProjectIcon icon,
    required InboxProjectView view,
    String? shareWith,
  }) async {
    final TaskStore? remote = _remote;
    if (remote != null) {
      final ProjectData created = await remote.createProject(
        name: name,
        icon: icon.name,
        color: color.name,
        defaultView: view.name,
      );
      return _fromProject(created);
    }
    final InboxProject project = InboxProject(
      id: 'p${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      icon: icon,
      color: color,
      done: 0,
      total: 0,
      defaultView: view,
      // 共享给 Team 的项目先占上团队人数，L01 的共享项目列表才不会漏。
      members: shareWith == null ? 1 : 3,
      shareWith: shareWith,
    );
    _projects = <InboxProject>[..._projects, project];
    notifyListeners();
    return project;
  }

  /// D03 编辑态删项目：连同它的任务一起移除（项目没了，任务无处归属）。
  Future<void> deleteProject(String projectId) async {
    final TaskStore? remote = _remote;
    if (remote != null) {
      await remote.deleteProject(projectId);
      return;
    }
    _projects = <InboxProject>[
      for (final InboxProject p in _projects)
        if (p.id != projectId) p,
    ];
    _projectItems = <InboxTask>[
      for (final InboxTask t in _projectItems)
        if (t.projectId != projectId) t,
    ];
    _tasks = <InboxTask>[
      for (final InboxTask t in _tasks)
        if (t.projectId != projectId) t,
    ];
    notifyListeners();
  }

  /// 项目页勾任务时同步推进度数字，D03 列表里的 `8/14` 会跟着变。
  Future<void> toggleProjectTaskDone(String taskId) async {
    final TaskStore? remote = _remote;
    if (remote != null) {
      final TaskData? task = remote.taskById(taskId);
      if (task == null) return;
      await remote.setDone(
        taskId,
        !task.doneOn(remote.today),
        on: remote.today,
      );
      return;
    }
    final InboxTask? task = _projectTaskById(taskId);
    if (task == null) return;
    final bool nextDone = !task.done;
    _projectItems = <InboxTask>[
      for (final InboxTask t in _projectItems)
        if (t.id == taskId) t.copyWith(done: nextDone) else t,
    ];
    if (task.projectId != null) {
      _projects = <InboxProject>[
        for (final InboxProject p in _projects)
          if (p.id == task.projectId)
            p.copyWith(done: (p.done + (nextDone ? 1 : -1)).clamp(0, p.total))
          else
            p,
      ];
    }
    notifyListeners();
  }

  InboxTask? _projectTaskById(String id) {
    for (final InboxTask t in _projectItems) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// J03 Assign：把任务负责人改成指定成员。
  Future<void> assignTask(String taskId, String? memberId) async {
    final TaskStore? remote = _remote;
    if (remote != null) {
      await remote.updateTask(taskId, <String, dynamic>{
        'assignee_user_id': memberId,
      });
      return;
    }
    _projectItems = <InboxTask>[
      for (final InboxTask t in _projectItems)
        if (t.id == taskId)
          t.copyWith(assigneeKey: memberId, clearAssignee: memberId == null)
        else
          t,
    ];
    _tasks = <InboxTask>[
      for (final InboxTask t in _tasks)
        if (t.id == taskId)
          t.copyWith(assigneeKey: memberId, clearAssignee: memberId == null)
        else
          t,
    ];
    notifyListeners();
  }

  /// D07 勾选：两组任务都可能被勾，哪组命中就改哪组。
  /// D07 拖动任务到别的象限：按目标象限重写优先级，并按需补 / 去掉日期。
  ///
  /// 「安排」必须有日期（没有就给本周五），「委派」要表示「不急」所以清掉日期，
  /// 其余两格只改优先级、保留原有日期。
  Future<void> moveToQuadrant(String id, PriorityQuadrant quadrant) async {
    final InboxPriority priority = switch (quadrant) {
      PriorityQuadrant.doFirst => InboxPriority.p1,
      PriorityQuadrant.schedule ||
      PriorityQuadrant.delegate => InboxPriority.p2,
      PriorityQuadrant.later => InboxPriority.p3,
    };
    final TaskStore? remote = _remote;
    if (remote != null) {
      final TaskData? task = remote.taskById(id);
      if (task == null) return;
      final Map<String, dynamic> patch = <String, dynamic>{
        'priority': priority.rank,
      };
      if (quadrant == PriorityQuadrant.schedule && task.scheduledOn == null) {
        patch['scheduled_on'] = formatApiDate(
          _upcomingWeekday(DateTime.friday),
        );
      } else if (quadrant == PriorityQuadrant.delegate) {
        patch['scheduled_on'] = null;
        patch['scheduled_time'] = null;
      }
      await remote.updateTask(id, patch);
      return;
    }
    _tasks = <InboxTask>[
      for (final InboxTask t in _tasks)
        if (t.id == id) _withQuadrant(t, quadrant, priority) else t,
    ];
    _projectItems = <InboxTask>[
      for (final InboxTask t in _projectItems)
        if (t.id == id) _withQuadrant(t, quadrant, priority) else t,
    ];
    notifyListeners();
  }

  static InboxTask _withQuadrant(
    InboxTask task,
    PriorityQuadrant quadrant,
    InboxPriority priority,
  ) {
    final String? due = switch (quadrant) {
      PriorityQuadrant.schedule => task.dueKey ?? 'fri',
      PriorityQuadrant.delegate => null,
      _ => task.dueKey,
    };
    return task.copyWith(priority: priority, dueKey: due, replaceDue: true);
  }

  Future<void> toggleAnyTaskDone(String id) async {
    final TaskStore? remote = _remote;
    if (remote != null) {
      final TaskData? task = remote.taskById(id);
      if (task == null) return;
      await remote.setDone(id, !task.doneOn(remote.today), on: remote.today);
      return;
    }
    for (final InboxTask t in _projectItems) {
      if (t.id == id) {
        await toggleProjectTaskDone(id);
        return;
      }
    }
    await toggleDone(id);
  }

  /// AI 助手写回：移动日期 / 改优先级 / 完成 / 追加子任务。
  ///
  /// 子任务 patch 必须带上已有子任务的 id，否则后端会把它们当成新条目重复插入。
  Future<void> rescheduleTask(String id, DateTime? date, {String? time}) async {
    final TaskStore? remote = _remote;
    if (remote == null) return;
    final Map<String, dynamic> patch = <String, dynamic>{
      'scheduled_on': date == null ? null : formatApiDate(date),
    };
    if (time != null) patch['scheduled_time'] = time;
    await remote.updateTask(id, patch);
  }

  Future<void> setTaskPriority(String id, int priority) async {
    final TaskStore? remote = _remote;
    if (remote == null) return;
    await remote.updateTask(id, <String, dynamic>{'priority': priority});
  }

  Future<void> setTaskDone(String id, bool done) async {
    final TaskStore? remote = _remote;
    if (remote == null) return;
    await remote.setDone(id, done);
  }

  Future<void> appendSubtasks(String taskId, List<String> titles) async {
    final TaskStore? remote = _remote;
    if (remote == null || titles.isEmpty) return;
    final TaskData? task = remote.taskById(taskId);
    if (task == null) return;
    await remote.updateTask(taskId, <String, dynamic>{
      'subtasks': <Map<String, dynamic>>[
        for (final SubtaskData subtask in task.subtasks) subtask.toPatch(),
        for (final String title in titles)
          <String, dynamic>{'title': title, 'done': false},
      ],
    });
  }

  bool hasTask(String id) => _remote?.taskById(id) != null;

  InboxTask _fromTask(TaskData task) => InboxTask(
    id: task.id,
    titleKey: task.title,
    priority: switch (task.priority) {
      1 => InboxPriority.p1,
      2 => InboxPriority.p2,
      3 => InboxPriority.p3,
      _ => InboxPriority.p4,
    },
    bucket: task.scheduledOn == null
        ? InboxBucket.someday
        : InboxBucket.thisWeek,
    projectId: task.projectId,
    projectName: task.projectName,
    projectColor: task.projectColor,
    scheduledOn: task.scheduledOn,
    scheduledTime: task.scheduledAt,
    noteKey: task.description.isEmpty ? null : task.description,
    section: _sectionFor(task.sectionName),
    subtaskProgress: task.subtasks.isEmpty
        ? null
        : '${task.subtaskDoneCount}/${task.subtasks.length}',
    assigneeId: task.assigneeId,
    assigneeName: task.assigneeName,
    done: task.doneOn(_remote?.today ?? DateTime.now()),
    highlighted: task.isHighlighted,
    parked: task.triaged,
  );

  InboxProject _fromProject(ProjectData project) => InboxProject(
    id: project.id,
    name: project.name,
    icon: _projectIcon(project.icon),
    color: _projectColor(project.color),
    done: project.doneCount,
    total: project.taskCount,
    dueKey: _projectDueKey(project.dueOn),
    members: project.memberCount,
    defaultView: _projectView(project.defaultView),
    shared: project.shared,
    myRole: project.myRole,
    pendingInvites: project.pendingInviteCount,
  );

  static InboxSection? _sectionFor(String? name) {
    if (name == null) return null;
    for (final InboxSection section in InboxSection.values) {
      if (section.label == name) return section;
    }
    return null;
  }

  static InboxProjectIcon _projectIcon(String name) {
    for (final InboxProjectIcon icon in InboxProjectIcon.values) {
      if (icon.name == name) return icon;
    }
    return InboxProjectIcon.hash;
  }

  static InboxProjectColor _projectColor(String name) {
    for (final InboxProjectColor color in InboxProjectColor.values) {
      if (color.name == name) return color;
    }
    return InboxProjectColor.blue;
  }

  static InboxProjectView _projectView(String name) {
    for (final InboxProjectView view in InboxProjectView.values) {
      if (view.name == name) return view;
    }
    return InboxProjectView.list;
  }

  static String? _projectDueKey(DateTime? due) {
    if (due == null) return null;
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[due.month - 1]} ${due.day}';
  }

  static DateTime? _dateForDueKey(String? key) {
    if (key == null) return null;
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    switch (key) {
      case 'today':
        return today;
      case 'tomorrow':
        return today.add(const Duration(days: 1));
      case 'fri':
        return _upcomingWeekday(DateTime.friday);
    }
    final RegExpMatch? match = RegExp(r'^nov(\d{1,2})$').firstMatch(key);
    if (match != null) {
      final int? day = int.tryParse(match.group(1)!);
      if (day != null) return DateTime(now.year, 11, day);
    }
    return null;
  }

  static DateTime _upcomingWeekday(int weekday) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final int days = (weekday - today.weekday + 7) % 7;
    return today.add(Duration(days: days));
  }
}

/// D03 顶部四张统计卡。接入真实任务后由 [InboxStore.browseStats] 实时计算；
/// 未接入（设计稿预览 / 单页测试）时沿用稿件数字 Today 9 / Upcoming 23 /
/// Priority 1 4 / Assigned to me 6。
class InboxBrowseStats {
  const InboxBrowseStats({
    this.today = 9,
    this.upcoming = 23,
    this.priorityOne = 4,
    this.assigned = 6,
  });

  final int today;
  final int upcoming;
  final int priorityOne;
  final int assigned;
}

/// 设计稿 D03 的五个项目（进度数字逐项来自稿件）。
List<InboxProject> inboxSampleProjects() => const <InboxProject>[
  InboxProject(
    id: 'q4',
    name: 'Q4 Launch',
    icon: InboxProjectIcon.rocket,
    color: InboxProjectColor.blue,
    done: 8,
    total: 14,
    dueKey: 'nov21',
    members: 3,
  ),
  InboxProject(
    id: 'studio',
    name: 'Studio',
    icon: InboxProjectIcon.hash,
    color: InboxProjectColor.purple,
    done: 15,
    total: 22,
  ),
  // 下面三个是只有自己的项目：L01 的「Shared projects 2」只数 Q4 Launch
  // 与 Studio 这类多人项目，个人项目不进共享列表。
  InboxProject(
    id: 'personal',
    name: 'Personal',
    icon: InboxProjectIcon.hash,
    color: InboxProjectColor.green,
    done: 4,
    total: 11,
    members: 1,
  ),
  InboxProject(
    id: 'home',
    name: 'Home',
    icon: InboxProjectIcon.home,
    color: InboxProjectColor.orange,
    done: 6,
    total: 9,
    members: 1,
  ),
  InboxProject(
    id: 'health',
    name: 'Health',
    icon: InboxProjectIcon.heart,
    color: InboxProjectColor.red,
    done: 2,
    total: 6,
    members: 1,
  ),
];

/// D01 的 6 条任务（稿件首屏显示 5 条，第 6 条在 SOMEDAY 末尾，滚动可见）。
List<InboxTask> inboxSampleTasks() => const <InboxTask>[
  InboxTask(
    id: 't1',
    titleKey: 'call_landlord',
    priority: InboxPriority.p2,
    bucket: InboxBucket.thisWeek,
    projectId: 'home',
    sourceKey: 'addedToday',
    noteKey: 'sink_note',
    addedAtKey: 'addedToday812',
  ),
  InboxTask(
    id: 't2',
    titleKey: 'book_vet',
    priority: InboxPriority.p3,
    bucket: InboxBucket.thisWeek,
    projectId: 'personal',
    sourceKey: 'addedToday',
  ),
  InboxTask(
    id: 't3',
    titleKey: 'expense_report',
    priority: InboxPriority.p1,
    bucket: InboxBucket.thisWeek,
    projectId: 'studio',
    dueKey: 'fri',
    subtaskProgress: '2/4',
  ),
  InboxTask(
    id: 't4',
    titleKey: 'watercolor',
    priority: InboxPriority.p1,
    bucket: InboxBucket.someday,
    projectId: 'personal',
    sourceKey: 'twoWeeksAgo',
  ),
  InboxTask(
    id: 't5',
    titleKey: 'coffee_filters',
    priority: InboxPriority.p1,
    bucket: InboxBucket.someday,
    projectId: 'home',
    sourceKey: 'addedToday',
  ),
  InboxTask(
    id: 't6',
    titleKey: 'renew_passport',
    priority: InboxPriority.p2,
    bucket: InboxBucket.someday,
    sourceKey: 'twoWeeksAgo',
  ),
];

/// Q4 Launch 项目里的任务（D04 的 Brief / Assets / Comms 三组，D05 的看板列）。
/// 这组数据只服务项目详情页，项目进度条用的是 [InboxProject.done]/`total`。
List<InboxTask> projectSampleTasks() => const <InboxTask>[
  InboxTask(
    id: 'q4-1',
    titleKey: 'draft_q4_brief',
    priority: InboxPriority.p1,
    bucket: InboxBucket.thisWeek,
    projectId: 'q4',
    section: InboxSection.brief,
    dueKey: 'today',
    subtaskProgress: '2/4',
    assigneeKey: 'riley',
    highlighted: true,
    doing: true,
  ),
  InboxTask(
    id: 'q4-2',
    titleKey: 'legal_review',
    priority: InboxPriority.p2,
    bucket: InboxBucket.thisWeek,
    projectId: 'q4',
    section: InboxSection.brief,
    dueKey: 'nov18',
    assigneeKey: 'jonah',
  ),
  InboxTask(
    id: 'q4-3',
    titleKey: 'hero_image',
    priority: InboxPriority.p3,
    bucket: InboxBucket.thisWeek,
    projectId: 'q4',
    section: InboxSection.assets,
    dueKey: 'nov19',
    assigneeKey: 'maya',
  ),
  InboxTask(
    id: 'q4-4',
    titleKey: 'collect_logos',
    priority: InboxPriority.p3,
    bucket: InboxBucket.thisWeek,
    projectId: 'q4',
    section: InboxSection.assets,
    dueKey: 'nov10',
    done: true,
  ),
  InboxTask(
    id: 'q4-5',
    titleKey: 'press_list',
    priority: InboxPriority.p2,
    bucket: InboxBucket.thisWeek,
    projectId: 'q4',
    section: InboxSection.comms,
    dueKey: 'nov20',
  ),
  InboxTask(
    id: 'q4-6',
    titleKey: 'landing_wireframe',
    priority: InboxPriority.p2,
    bucket: InboxBucket.thisWeek,
    projectId: 'q4',
    section: InboxSection.web,
    dueKey: 'nov17',
    assigneeKey: 'riley',
    doing: true,
  ),
  // 下面两条在 D04 折叠在 `Brief 3` 里（设计稿只画了前两条），
  // 它们同时是 K02 搜索 `brief` 的第 2、3 条结果。
  InboxTask(
    id: 'q4-7',
    titleKey: 'share_brief_legal',
    priority: InboxPriority.p2,
    bucket: InboxBucket.thisWeek,
    projectId: 'studio',
    section: InboxSection.brief,
    dueKey: 'nov18',
  ),
  InboxTask(
    id: 'q4-8',
    titleKey: 'creative_brief',
    priority: InboxPriority.p2,
    bucket: InboxBucket.thisWeek,
    projectId: 'q4',
    section: InboxSection.assets,
    dueKey: 'nov19',
  ),
];
