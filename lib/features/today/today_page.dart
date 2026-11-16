import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/assistant/assistant_data.dart';
import 'package:anchor_app/features/assistant/assistant_home_page.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/capture/task_detail_page.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/profile/profile_page.dart';
import 'package:anchor_app/features/search/notifications_page.dart';
import 'package:anchor_app/features/today/today_data.dart';
import 'package:anchor_app/features/today/today_task.dart';
import 'package:anchor_app/features/today/widgets/day_ribbon.dart';
import 'package:anchor_app/features/today/widgets/swipeable_task_card.dart';
import 'package:anchor_app/features/today/widgets/today_empty_state.dart';
import 'package:anchor_app/features/today/widgets/today_header.dart';
import 'package:anchor_app/features/today/widgets/today_section_header.dart';
import 'package:anchor_app/features/today/widgets/today_title_row.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';

/// B · Today：只保留 B01 单视图（node 2009:178）。
///
/// 产品决策：不做 B02 List view，因此没有 Plan | List 切换、没有 Morning /
/// Afternoon 分组、没有 `Just show my list`；B02 独有的筛选 / 更多菜单也不补。
/// 页面 = 头部 + Today/进度 + Day Ribbon + Top 3 + Later today，向下滚动。
///
/// B04 的滑动手势平移到这里的任务卡；B06 是「列表为空」时的空态，
/// 与星期无关。B05 逾期重排 sheet、B07 全完成、B08 晚间回顾是后续流程页，
/// 不在这个页面的 build 里。
///
/// [initialTasks] 只用于测试 / 预览：null = 设计稿示例数据，空列表 = B06 空态。
class TodayPage extends StatefulWidget {
  const TodayPage({
    super.key,
    this.initialTasks,
    this.banner,
    this.onAvatar,
    this.inboxStore,
    this.calendarStore,
  });

  final List<TodayTask>? initialTasks;

  /// M01 Offline 预览用：插在 Header 与 Today 标题之间的状态横幅。
  /// 正常页面不传，设计稿 B01 本身没有这一条。
  final Widget? banner;

  /// 点击头像进入 L01 Profile；不传就用默认路由，方便主页面与预览共用。
  final VoidCallback? onAvatar;

  /// H05 的 Brain dump 写入 Inbox 时复用主页面持有的同一份数据。
  final InboxStore? inboxStore;

  /// L01 的项目 / 规划入口复用主页面持有的 store，跳转后数据保持一致。
  final CalendarStore? calendarStore;

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  late List<TodayTask> _tasks;
  int _sequence = 0;

  /// C07–C09 的详情缓存：从 Today 打开后改的完成态 / 子任务都留在这里。
  final TaskDetailStore _details = TaskDetailStore();

  TaskStore? _store;
  Future<void> _persistQueue = Future<void>.value();

  @override
  void initState() {
    super.initState();
    _tasks = widget.initialTasks ?? todaySampleTasks();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _store = TaskStoreScope.maybeOf(context);
    if (_store != null && !_store!.loaded) unawaited(_store!.load());
  }

  Future<void> _openDetail(TodayTask task) async {
    final TaskStore? store = _store;
    final TaskData? data = store?.taskById(task.id);
    await TaskDetailPage.push(
      context,
      task: task,
      store: _details,
      initialDetail: data == null ? null : _detailFromData(data, task),
      onChanged: data == null
          ? null
          : (TaskDetail detail) => _queueDetailSave(data.id, detail),
      onSkip: data == null || data.seriesId == null
          ? null
          : () => _skipOccurrence(data.id),
    );
    if (!mounted || store != null || !_details.hasDetails(task.id)) return;
    final bool done = _details.detailFor(task).done;
    setState(() {
      _tasks = <TodayTask>[
        for (final TodayTask t in _tasks)
          if (t.id == task.id) t.copyWith(done: done) else t,
      ];
    });
  }

  void _queueDetailSave(String taskId, TaskDetail detail) {
    _persistQueue = _persistQueue
        .then((_) => _applyDetail(taskId, detail))
        .catchError((Object _) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppStrings.of(context).syncErrorTitle),
              behavior: SnackBarBehavior.floating,
            ),
          );
          final TaskStore? store = _store;
          if (store != null) unawaited(store.load(force: true));
        });
  }

  Future<void> _applyDetail(String taskId, TaskDetail detail) async {
    final TaskStore? store = _store;
    if (store == null || !mounted) return;
    final AppStrings s = AppStrings.of(context);
    final String? date = detail.date == null
        ? null
        : formatApiDate(detail.date!);
    final Map<String, dynamic> patch = <String, dynamic>{
      'scheduled_on': date,
      'scheduled_time': date == null || detail.time == null
          ? null
          : formatApiTime(detail.time!),
      'duration_minutes': detail.durationMinutes,
      'reminder': switch (detail.reminder) {
        ReminderOption.atTime => 'at_time',
        ReminderOption.tenMinutesBefore => 'ten_minutes_before',
        ReminderOption.oneHourBefore => 'one_hour_before',
      },
      'remind_at_place': detail.remindAtPlace,
      'priority': detail.priority.index + 1,
      'labels': detail.labels,
      'repeat_kind': detail.repeat.kind.name,
      'repeat_weekdays': detail.repeat.kind == RepeatKind.custom
          ? (detail.repeat.weekdays.toList()..sort())
          : <int>[],
      'repeat_end': switch (detail.repeat.end) {
        RepeatEnd.onDate => 'on_date',
        RepeatEnd.afterCount => 'after_count',
        RepeatEnd.never => 'never',
      },
      'repeat_end_on': detail.repeat.end == RepeatEnd.onDate
          ? formatApiDate(
              detail.repeat.endOn ??
                  (detail.date ?? store.today).add(const Duration(days: 30)),
            )
          : null,
      'repeat_count': detail.repeat.end == RepeatEnd.afterCount
          ? detail.repeat.count
          : null,
      'done': detail.done,
      'subtasks': <Map<String, dynamic>>[
        for (final TaskSubtask subtask in detail.subtasks)
          <String, dynamic>{
            'id': ?subtask.id,
            'title': s.taskDetailText(subtask.key),
            'done': subtask.done,
          },
      ],
    };
    await store.updateTask(taskId, patch);
  }

  Future<void> _skipOccurrence(String id) async {
    final TaskStore? store = _store;
    if (store == null) return;
    try {
      await store.setSkipped(id);
    } catch (_) {
      _showSyncError();
    }
  }

  Future<void> _toggle(String id) async {
    final TaskStore? store = _store;
    if (store != null) {
      final TaskData? task = store.taskById(id);
      if (task == null) return;
      try {
        await store.setDone(id, !task.done);
      } catch (_) {
        _showSyncError();
      }
      return;
    }
    setState(() {
      _tasks = <TodayTask>[
        for (final TodayTask t in _tasks)
          if (t.id == id) t.copyWith(done: !t.done) else t,
      ];
    });
  }

  Future<void> _delete(String id) async {
    final TaskStore? store = _store;
    if (store != null) {
      try {
        await store.deleteTask(id);
      } catch (_) {
        _showSyncError();
      }
      return;
    }
    setState(() {
      _tasks = <TodayTask>[
        for (final TodayTask t in _tasks)
          if (t.id != id) t,
      ];
    });
  }

  Future<void> _add(String titleKey) async {
    final TaskStore? store = _store;
    if (store != null) {
      try {
        await store.createTask(
          title: AppStrings.of(context).taskTitle(titleKey),
          scheduledOn: store.today,
          isTriaged: true,
        );
      } catch (_) {
        _showSyncError();
      }
      return;
    }
    setState(() {
      _tasks = <TodayTask>[..._tasks, todayNewTask(titleKey, _sequence++)];
    });
  }

  void _showSyncError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.of(context).syncErrorTitle),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// B01 头像 → L01 Profile（设计稿 L 分区的唯一入口）。
  Future<void> _openProfile(BuildContext context) {
    if (widget.onAvatar != null) {
      widget.onAvatar!();
      return Future<void>.value();
    }
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProfilePage(
          inboxStore: widget.inboxStore,
          calendarStore: widget.calendarStore,
        ),
      ),
    );
  }

  /// B01 的 Ask → H01 Ask Docket。接受计划时把 H03 保留的任务追加到 Today；
  /// 其余效果（拆子任务 / 写 Inbox / 移动任务）由对应页面自己落数据，
  /// 这里只负责用一条 SnackBar 告诉用户发生了什么。
  Future<void> _openAssistant(AppStrings s) async {
    final AssistantOutcome? outcome = await AssistantHomePage.show(
      context,
      strings: s,
      inboxStore: widget.inboxStore,
    );
    if (!mounted || outcome == null) return;

    if (outcome.effect == AssistantEffect.planAccepted &&
        outcome.titles.isNotEmpty) {
      final TaskStore? store = _store;
      if (store != null) {
        try {
          for (final String title in outcome.titles) {
            await store.createTask(
              title: title,
              scheduledOn: store.today,
              isTriaged: true,
            );
          }
        } catch (_) {
          _showSyncError();
        }
      } else {
        setState(() {
          _tasks = <TodayTask>[
            ..._tasks,
            for (final String title in outcome.titles)
              TodayTask(
                id: 'plan${_sequence++}',
                titleKey: title,
                group: TodayGroup.later,
                project: TodayProject.q4Launch,
              ),
          ];
        });
      }
    }

    if (!mounted) return;
    final String message = switch (outcome.effect) {
      AssistantEffect.planAccepted => s.assistantPlanAccepted,
      AssistantEffect.subtasksAdded => s.assistantSubtasksAdded(outcome.count),
      AssistantEffect.inboxAdded => s.assistantTasksAdded(outcome.count),
      AssistantEffect.rebalanced => s.assistantMoved(outcome.count),
    };
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// B04：左滑「Tomorrow」= 改期到明天。
  Future<void> _reschedule(String id) async {
    final TaskStore? store = _store;
    if (store != null) {
      final DateTime tomorrow = store.today.add(const Duration(days: 1));
      try {
        await store.updateTask(id, <String, dynamic>{
          'scheduled_on': formatApiDate(tomorrow),
        });
      } catch (_) {
        _showSyncError();
      }
      return;
    }
    setState(() {
      _tasks = <TodayTask>[
        for (final TodayTask t in _tasks)
          if (t.id != id) t,
      ];
    });
  }

  TaskDetail _detailFromData(TaskData data, TodayTask task) => TaskDetail(
    id: data.id,
    titleKey: data.title,
    descriptionKey: data.description,
    date: data.scheduledOn,
    time: data.scheduledAt ?? task.time,
    durationMinutes: data.durationMinutes ?? 60,
    reminder: switch (data.reminder) {
      'at_time' => ReminderOption.atTime,
      'one_hour_before' => ReminderOption.oneHourBefore,
      _ => ReminderOption.tenMinutesBefore,
    },
    remindAtPlace: data.remindAtPlace,
    priority: TaskPriority.values[(data.priority - 1).clamp(0, 3)],
    labels: data.labels,
    subtasks: <TaskSubtask>[
      for (final SubtaskData subtask in data.subtasks)
        TaskSubtask(id: subtask.id, key: subtask.title, done: subtask.done),
    ],
    repeat: RepeatSetting(
      kind: switch (data.repeatKind) {
        'daily' => RepeatKind.daily,
        'weekdays' => RepeatKind.weekdays,
        'weekly' => RepeatKind.weekly,
        'monthly' => RepeatKind.monthly,
        'custom' => RepeatKind.custom,
        _ => RepeatKind.never,
      },
      weekdays: data.repeatWeekdays.isEmpty
          ? const <int>{1, 2, 3, 4, 5}
          : data.repeatWeekdays.toSet(),
      end: switch (data.repeatEnd) {
        'on_date' => RepeatEnd.onDate,
        'after_count' => RepeatEnd.afterCount,
        _ => RepeatEnd.never,
      },
      endOn: data.repeatEndOn,
      count: data.repeatCount ?? 10,
    ),
    done: data.done,
  );

  TodayTask _todayTaskFromData(TaskData data) {
    final int subtaskTotal = data.subtasks.length;
    return TodayTask(
      id: data.id,
      titleKey: data.title,
      group: data.todayGroup == 'top3' ? TodayGroup.top3 : TodayGroup.later,
      project: TodayProject.inbox,
      projectName: data.projectName,
      projectColor: data.projectColor,
      time: data.scheduledAt,
      priority: data.priority == 1 ? TodayPriority.p1 : TodayPriority.p2,
      done: data.done,
      highlighted: data.isHighlighted,
      metaKind: subtaskTotal > 0
          ? TodayMetaKind.subtasks
          : (data.repeatKind == 'never' ? null : TodayMetaKind.repeat),
      metaValue: subtaskTotal > 0
          ? '${data.subtaskDoneCount}/$subtaskTotal'
          : null,
    );
  }

  /// 删除二次确认：沿用 M02 Sync error 的对话框规格，主按钮改用
  /// B04 Delete 已有的 `bg/danger`，不引入新的弹窗风格。
  Future<bool> _confirmDelete(TodayTask task) {
    final AppStrings s = AppStrings.of(context);
    return AnchorDialog.show(
      context,
      title: s.deleteConfirmTitle,
      description: s.deleteConfirmDescription(s.taskTitle(task.titleKey)),
      primaryLabel: s.deleteConfirmPrimary,
      secondaryLabel: s.cancelLabel,
      icon: Icons.delete_outline,
      badgeIcon: Icons.priority_high,
      destructive: true,
    );
  }

  List<Widget> _cards(List<TodayTask> tasks, AppStrings s) => <Widget>[
    for (int i = 0; i < tasks.length; i++) ...<Widget>[
      SwipeableTaskCard(
        key: ValueKey<String>(tasks[i].id),
        task: tasks[i],
        strings: s,
        onToggleDone: () => _toggle(tasks[i].id),
        onReschedule: () => _reschedule(tasks[i].id),
        confirmDelete: () => _confirmDelete(tasks[i]),
        onDelete: () => _delete(tasks[i].id),
        onTap: () => _openDetail(tasks[i]),
      ),
      if (i < tasks.length - 1) const SizedBox(height: 8),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final TaskStore? store = _store;
    final List<TodayTask> tasks = store == null
        ? _tasks
        : store.todayTasks.map(_todayTaskFromData).toList(growable: false);

    if (store != null && store.loading && !store.loaded && tasks.isEmpty) {
      return ColoredBox(
        color: c.bgCanvas,
        child: Center(child: CircularProgressIndicator(color: c.textSecondary)),
      );
    }

    final AuthRepository? auth = AuthScope.maybeOf(context);
    final DateTime now = DateTime.now();
    final String dateLabel = auth == null
        ? s.todayDate
        : MaterialLocalizations.of(context).formatFullDate(now);
    final String greetingLabel = auth == null
        ? s.todayGreeting
        : s.todayGreetingFor(auth.displayName, now.hour);

    // 设计稿状态栏 62；真机用真实安全区，测试 / 无安全区环境按设计稿留 70。
    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double top = systemTop > 0 ? systemTop + 8 : 70;

    // 底部胶囊（64）+ 留白（6）+ Home Indicator（34）之外再留 16 呼吸。
    const double bottom =
        AppTabBarMetrics.height +
        AppTabBarMetrics.bottomInset +
        AppSplashMetrics.homeIndicatorHeight +
        16;

    // L03 的 Show completed tasks 是真的过滤：关掉后已完成任务卡不再出现，
    // 但进度环仍按完整任务池统计，B06 空态的触发条件也仍是「任务池为空」。
    final bool showCompleted = AppSettingsScope.of(context).showCompletedTasks;
    final List<TodayTask> visible = showCompleted
        ? tasks
        : <TodayTask>[
            for (final TodayTask t in tasks)
              if (!t.done) t,
          ];
    final List<TodayTask> top3 = <TodayTask>[
      for (final TodayTask t in visible)
        if (t.group == TodayGroup.top3) t,
    ];
    final List<TodayTask> later = <TodayTask>[
      for (final TodayTask t in visible)
        if (t.group == TodayGroup.later) t,
    ];
    final int done = tasks.where((TodayTask t) => t.done).length;
    final int remaining = <TodayTask>[
      for (final TodayTask t in tasks)
        if (t.group == TodayGroup.later && !t.done) t,
    ].length;

    return ColoredBox(
      color: c.bgCanvas,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenMargin,
          top,
          AppSpacing.screenMargin,
          bottom,
        ),
        children: <Widget>[
          if (tasks.isEmpty)
            TodayEmptyState(
              strings: s,
              onAdd: _add,
              onAvatar: () => _openProfile(context),
            )
          else ...<Widget>[
            TodayHeader(
              strings: s,
              date: dateLabel,
              greeting: greetingLabel,
              onAvatar: () => _openProfile(context),
              onAsk: () => _openAssistant(s),
              onNotifications: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsCenterPage(),
                ),
              ),
            ),
            if (widget.banner != null) ...<Widget>[
              const SizedBox(height: 16),
              widget.banner!,
            ],
            const SizedBox(height: 16),
            TodayTitleRow(strings: s, done: done, total: tasks.length),
            const SizedBox(height: 16),
            DayRibbon(strings: s),
            const SizedBox(height: 16),
            TopThreeHeader(strings: s),
            const SizedBox(height: 16),
            ..._cards(top3, s),
            const SizedBox(height: 16),
            LaterHeader(strings: s, remaining: remaining),
            const SizedBox(height: 16),
            ..._cards(later, s),
            const SizedBox(height: 16),
            SwipeHint(strings: s),
          ],
        ],
      ),
    );
  }
}
