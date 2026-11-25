import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/desktop_layout.dart';
import 'package:anchor_app/core/assistant_api.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/connectivity_monitor.dart';
import 'package:anchor_app/core/connectivity_scope.dart';
import 'package:anchor_app/core/focus_api.dart';
import 'package:anchor_app/core/focus_store.dart';
import 'package:anchor_app/core/notification_scope.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/assistant/assistant_data.dart';
import 'package:anchor_app/features/assistant/assistant_home_page.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';
import 'package:anchor_app/features/capture/task_detail_bridge.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/capture/reminder_limit_guard.dart';
import 'package:anchor_app/features/capture/task_detail_page.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/profile/profile_page.dart';
import 'package:anchor_app/features/search/notifications_page.dart';
import 'package:anchor_app/features/today/all_done_page.dart';
import 'package:anchor_app/features/today/background_guide.dart';
import 'package:anchor_app/features/today/evening_review_page.dart';
import 'package:anchor_app/features/today/morning_brief_page.dart';
import 'package:anchor_app/features/today/overdue_reschedule_sheet.dart';
import 'package:anchor_app/features/today/today_data.dart';
import 'package:anchor_app/features/today/today_scenarios.dart';
import 'package:anchor_app/features/today/today_scenario_launcher.dart';
import 'package:anchor_app/features/today/today_task.dart';
import 'package:anchor_app/features/today/top3_sheet.dart';
import 'package:anchor_app/features/today/top3_suggestions.dart';
import 'package:anchor_app/features/today/widgets/day_ribbon.dart';
import 'package:anchor_app/features/today/widgets/day_ribbon_data.dart';
import 'package:anchor_app/features/today/widgets/focus_checkup_card.dart';
import 'package:anchor_app/features/today/widgets/offline_banner.dart';
import 'package:anchor_app/features/today/widgets/swipeable_task_card.dart';
import 'package:anchor_app/features/today/widgets/today_empty_state.dart';
import 'package:anchor_app/features/today/widgets/today_header.dart';
import 'package:anchor_app/features/today/widgets/today_skeleton.dart';
import 'package:anchor_app/features/today/widgets/today_section_header.dart';
import 'package:anchor_app/features/today/widgets/today_title_row.dart';
import 'package:anchor_app/features/today/widgets/top3_empty_card.dart';
import 'package:anchor_app/features/today/widgets/upcoming_section.dart';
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
    this.onAvatar,
    this.inboxStore,
    this.calendarStore,
    this.assistantApi,
  });

  final List<TodayTask>? initialTasks;

  /// 点击头像进入 L01 Profile；不传就用默认路由，方便主页面与预览共用。
  final VoidCallback? onAvatar;

  /// H05 的 Brain dump 写入 Inbox 时复用主页面持有的同一份数据。
  final InboxStore? inboxStore;

  /// L01 的项目 / 规划入口复用主页面持有的 store，跳转后数据保持一致。
  final CalendarStore? calendarStore;

  /// H02 的 AI 计划接口；测试注入，真机从 AuthScope 构造。
  final AssistantApi? assistantApi;

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> with WidgetsBindingObserver {
  late List<TodayTask> _tasks;
  int _sequence = 0;

  /// C07–C09 的详情缓存：从 Today 打开后改的完成态 / 子任务都留在这里。
  final TaskDetailStore _details = TaskDetailStore();

  TaskStore? _store;
  FocusStore? _focus;
  Future<void> _persistQueue = Future<void>.value();

  /// 页面当前显示的「今天」，用来判断前台驻留时是否跨过了 0 点。
  DateTime? _lastDay;

  /// 前台跨午夜的检查定时器；退到后台就取消，避免后台空转。
  Timer? _midnightTimer;

  @override
  void initState() {
    super.initState();
    _tasks = widget.initialTasks ?? todaySampleTasks();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnightCheck();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _store = TaskStoreScope.maybeOf(context);
    _lastDay ??= _store?.today;
    if (_store != null && !_store!.loaded) unawaited(_store!.load());
    _focus = FocusStoreScope.maybeOf(context);
    unawaited(_focus?.ensureLoaded());
    // store 绑定之后按它的时钟重排一次，测试注入的假时钟也能走到这里。
    _scheduleMidnightCheck();
    TodayScenarioLauncher.register(
      morningBrief: _launchMorningBrief,
      eveningReview: _launchEveningReview,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnightTimer?.cancel();
    _midnightTimer = null;
    TodayScenarioLauncher.unregister();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        // 后台期间系统可能已经过了 0 点：先对齐日期，再重新排下一次检查。
        _syncDay();
        _scheduleMidnightCheck();
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _midnightTimer?.cancel();
        _midnightTimer = null;
    }
  }

  /// 只在下一天真的到来时才刷新：已经在同一天就什么都不做，避免重复拉取。
  void _syncDay() {
    if (!mounted) return;
    final TaskStore? store = _store;
    if (store == null) {
      // 设计稿示例数据没有真实日期，重建一次让页面上的「今天」对齐。
      setState(() {});
      return;
    }
    store.refreshToday();
    final DateTime day = store.today;
    final DateTime? previous = _lastDay;
    _lastDay = day;
    if (previous == null || isSameDay(previous, day)) return;
    setState(() {});
    if (store.loaded) unawaited(store.load(force: true));
  }

  void _scheduleMidnightCheck() {
    _midnightTimer?.cancel();
    final TaskStore? store = _store;
    final DateTime wall = DateTime.now();
    // 档案时区下的下一天 0 点；没有档案时区时按设备本地计算。
    final Duration untilNextDay =
        store?.untilNextDay ??
        DateTime(wall.year, wall.month, wall.day + 1).difference(wall);
    _midnightTimer = Timer(
      // 多留 1 秒避开临界时刻的时钟误差。
      untilNextDay + const Duration(seconds: 1),
      () {
        _syncDay();
        _scheduleMidnightCheck();
      },
    );
  }

  List<TodayTask> _liveTodayTasks() {
    final TaskStore? store = _store;
    if (store == null) return _tasks;
    return store.todayTasks.map(_todayTaskFromData).toList(growable: false);
  }

  Future<bool> _launchMorningBrief() async {
    if (!mounted) return false;
    final List<TodayTask> tasks = _liveTodayTasks();
    if (!tasks.any((TodayTask task) => !task.done)) return false;
    await _openMorningBrief(
      _morningBriefData(context, AppStrings.of(context), tasks),
    );
    return true;
  }

  Future<bool> _launchEveningReview() async {
    if (!mounted) return false;
    await _openEveningReview(
      _eveningReviewData(context, AppStrings.of(context)),
    );
    return true;
  }

  Future<void> _openDetail(TodayTask task) async {
    final TaskStore? store = _store;
    final TaskData? data = store?.taskById(task.id);
    await TaskDetailPage.push(
      context,
      task: task,
      store: _details,
      initialDetail: data == null
          ? null
          : detailFromData(data, fallbackTime: task.time),
      focusReason: store?.aiReasonFor(task.id),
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
        .catchError((Object error) async {
          if (!mounted) return;
          if (error is ApiException &&
              await handleReminderLimitError(context, error)) {
            final TaskStore? store = _store;
            if (store != null) unawaited(store.load(force: true));
            return;
          }
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppStrings.of(context).networkErrorTitle),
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
    await store.updateTask(
      taskId,
      detailPatch(
        detail,
        fallbackDate: store.today,
        strings: AppStrings.of(context),
      ),
    );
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
        await store.setDone(id, !task.doneOn(store.today));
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
        content: Text(AppStrings.of(context).networkErrorTitle),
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

  /// B01 的 Ask → H01 Ask Anchor。接受计划时按 H03 的块改原任务时间；
  /// 服务端已保证定好时间的任务不会在计划里被挪动。
  /// 其余效果（拆子任务 / 写 Inbox / 移动任务）由对应页面自己落数据，
  /// 这里只负责用一条 SnackBar 告诉用户发生了什么。
  Future<void> _openAssistant(AppStrings s) async {
    final DateTime day = _store?.today ?? DateTime.now();
    final AssistantOutcome? outcome = await AssistantHomePage.show(
      context,
      strings: s,
      day: day,
      inboxStore: widget.inboxStore,
      assistantApi: widget.assistantApi,
    );
    if (!mounted || outcome == null) return;

    if (outcome.effect == AssistantEffect.planAccepted) {
      await _applyPlan(outcome, day);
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

  /// H03 的时间线已有 task_id 的块只改时间，不能重复建任务；
  /// 没有 store 的测试 / 预览才把标题追加到本地列表。
  Future<void> _applyPlan(AssistantOutcome outcome, DateTime day) async {
    final List<AssistantPlanBlockData> blocks = <AssistantPlanBlockData>[
      for (final AssistantPlanBlockData block
          in outcome.plan?.blocks ?? const <AssistantPlanBlockData>[])
        if (block.kind != 'break') block,
    ];
    if (blocks.isEmpty) return;

    final TaskStore? store = _store;
    if (store == null) {
      setState(() {
        _tasks = <TodayTask>[
          ..._tasks,
          for (final AssistantPlanBlockData block in blocks)
            TodayTask(
              id: 'plan${_sequence++}',
              titleKey: block.title,
              group: TodayGroup.later,
              project: TodayProject.q4Launch,
              time: _parseClock(block.start),
            ),
        ];
      });
      return;
    }

    try {
      for (final AssistantPlanBlockData block in blocks) {
        final String? taskId = block.taskId;
        if (taskId != null) {
          await store.updateTask(taskId, <String, dynamic>{
            'scheduled_on': formatApiDate(day),
            'scheduled_time': block.start,
            'duration_minutes': block.durationMinutes,
          });
          continue;
        }
        await store.createTask(
          title: block.title,
          scheduledOn: day,
          scheduledTime: block.start,
          durationMinutes: block.durationMinutes,
        );
      }
    } catch (_) {
      _showSyncError();
    }
  }

  TimeOfDay? _parseClock(String value) {
    final List<String> parts = value.split(':');
    if (parts.length != 2) return null;
    final int? hour = int.tryParse(parts[0]);
    final int? minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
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

  TodayTask _todayTaskFromData(TaskData data) => todayTaskFromData(
    data,
    group: data.todayGroup == 'top3' ? TodayGroup.top3 : TodayGroup.later,
  );

  void _openData(TaskData data) => _openDetail(todayTaskFromData(data));

  Future<void> _toggleData(TaskData data) async {
    final TaskStore? store = _store;
    if (store == null) return;
    try {
      await store.setDone(data.id, !data.doneOn(store.today), on: store.today);
    } catch (_) {
      _showSyncError();
    }
  }

  List<Top3Suggestion> _top3Recommendations() {
    final TaskStore? store = _store;
    if (store == null) return const <Top3Suggestion>[];
    final List<Top3Suggestion> picks = buildTop3Suggestions(
      tasks: store.tasks,
      today: store.today,
    );
    // 空态只推荐今天 / 逾期，未来任务已经在 Upcoming 里，避免重复露出。
    return picks
        .where((Top3Suggestion item) => item.tier != Top3Tier.advance)
        .toList(growable: false);
  }

  Future<void> _openTop3Editor(AppStrings s) async {
    final TaskStore? store = _store;
    if (store == null) return;
    final bool? saved = await TopThreeSheet.show(
      context,
      strings: s,
      store: store,
      day: store.today,
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.topThreeSaved)));
    }
  }

  Future<void> _adoptTop3Suggestions(AppStrings s) async {
    final TaskStore? store = _store;
    if (store == null) return;
    final List<Top3Suggestion> picks = _top3Recommendations();
    if (picks.isEmpty) return;
    try {
      await store.setTop3(
        store.today,
        picks
            .map((Top3Suggestion item) => item.task.id)
            .toList(growable: false),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.topThreeSaved)));
    } catch (_) {
      _showSyncError();
    }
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

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static List<TaskData> _sortedByTime(Iterable<TaskData> tasks) {
    final List<TaskData> list = tasks.toList();
    list.sort((TaskData a, TaskData b) {
      final int byTime = (a.scheduledTime ?? '99:99').compareTo(
        b.scheduledTime ?? '99:99',
      );
      return byTime != 0 ? byTime : a.position.compareTo(b.position);
    });
    return list;
  }

  String _timeLabel(BuildContext context, DateTime at) =>
      MaterialLocalizations.of(context)
          .formatTimeOfDay(TimeOfDay.fromDateTime(at));

  /// 计划在今天之前、仍未完成、且没有进入今天 Top 3 的任务。
  List<OverdueTaskItem> _overdueItems() {
    final TaskStore? store = _store;
    if (store == null) return const <OverdueTaskItem>[];
    final Set<String> top3Ids = <String>{
      for (final TaskData task in store.top3For(store.today)) task.id,
    };
    final List<OverdueTaskItem> items = <OverdueTaskItem>[];
    for (final TaskData task in store.tasks) {
      final DateTime? scheduled = task.scheduledOn;
      if (task.isRecurring ||
          task.doneOn(store.today) ||
          scheduled == null ||
          top3Ids.contains(task.id)) {
        continue;
      }
      final DateTime day = _dateOnly(scheduled);
      if (!day.isBefore(store.today)) continue;
      items.add(
        OverdueTaskItem(
          id: task.id,
          title: task.title,
          daysLate: store.today.difference(day).inDays,
          projectName: task.projectName,
          minutes: task.durationMinutes ?? 30,
        ),
      );
    }
    items.sort(
      (OverdueTaskItem a, OverdueTaskItem b) =>
          b.daysLate.compareTo(a.daysLate),
    );
    return items;
  }

  MorningBriefData _morningBriefData(
    BuildContext context,
    AppStrings s,
    List<TodayTask> todayTasks,
  ) {
    final TaskStore? store = _store;
    final DateTime now = store?.now ?? DateTime.now();
    final DateTime today = store?.today ?? _dateOnly(now);
    final FocusSummaryData? summary = _focus?.summary;
    final List<TodayTask> open = <TodayTask>[
      for (final TodayTask task in todayTasks)
        if (!task.done) task,
    ];
    final TodayTask startTask = store == null
        ? open.first
        : _todayTaskFromData(
            _sortedByTime(store.todayTasks).firstWhere((TaskData t) => !t.done),
          );
    final int overdue = _overdueItems().length;
    return MorningBriefData(
      dateTimeLabel:
          '${s.insightsDayLabel(now, today)} · ${_timeLabel(context, now)}',
      headline: s.briefHeadlineFor(
        todayTasks.length,
        overdue,
        summary?.focusMinutesToday ?? 0,
      ),
      startTask: startTask,
      overdueCount: overdue,
      remainingCount: open.length,
      focusStreak: summary?.dayStreak ?? 0,
    );
  }

  AllDoneData _allDoneData(BuildContext context, AppStrings s) {
    final TaskStore? store = _store;
    final FocusSummaryData? summary = _focus?.summary;
    final List<TodayTask> todayTasks = store == null
        ? _tasks
        : store.todayTasks.map(_todayTaskFromData).toList(growable: false);
    final List<TodayTask> done = <TodayTask>[
      for (final TodayTask task in todayTasks)
        if (task.done) task,
    ];
    final List<TodayTask> top = store == null
        ? <TodayTask>[
            for (final TodayTask task in todayTasks)
              if (task.group == TodayGroup.top3) task,
          ]
        : <TodayTask>[
            for (final TaskData task in store.top3For(store.today))
              _todayTaskFromData(task),
          ];
    int tomorrowCount = 0;
    String? tomorrowFirst;
    if (store != null) {
      final DateTime tomorrow = store.today.add(const Duration(days: 1));
      final List<TaskData> upcoming = _sortedByTime(
        store.tasks.where(
          (TaskData task) =>
              !task.doneOn(tomorrow) && task.isScheduledOn(tomorrow),
        ),
      );
      tomorrowCount = upcoming.length;
      tomorrowFirst = upcoming.isEmpty ? null : upcoming.first.title;
    }
    return AllDoneData(
      completedTitles: <String>[
        for (final TodayTask task in done) s.taskTitle(task.titleKey),
      ],
      total: todayTasks.length,
      focusMinutes: summary?.focusMinutesToday ?? 0,
      topThreeDone: top.where((TodayTask t) => t.done).length,
      topThreeTotal: top.length,
      streak: summary?.dayStreak ?? 0,
      tomorrowCount: tomorrowCount,
      tomorrowFirst: tomorrowFirst,
    );
  }

  static String _metaFor(TaskData task, AppStrings s) {
    final List<String> parts = <String>[
      if (task.scheduledTime != null) task.scheduledTime!,
      if (task.durationMinutes != null) s.minutes(task.durationMinutes!),
      if (task.projectName != null) task.projectName!,
    ];
    return parts.isEmpty ? s.briefToday : parts.join(' · ');
  }

  EveningReviewData _eveningReviewData(BuildContext context, AppStrings s) {
    final TaskStore? store = _store;
    final FocusSummaryData? summary = _focus?.summary;
    final DateTime now = store?.now ?? DateTime.now();
    final String timeLabel = _timeLabel(context, now);

    if (store == null) {
      final List<TodayTask> open = <TodayTask>[
        for (final TodayTask task in _tasks)
          if (!task.done) task,
      ];
      final List<TodayTask> done = <TodayTask>[
        for (final TodayTask task in _tasks)
          if (task.done) task,
      ];
      final List<TodayTask> top = <TodayTask>[
        for (final TodayTask task in _tasks)
          if (task.group == TodayGroup.top3) task,
      ];
      return EveningReviewData(
        timeLabel: timeLabel,
        wins: <String>[
          for (final TodayTask task in done) s.taskTitle(task.titleKey),
        ],
        doneCount: done.length,
        carry: <CarryTaskItem>[
          for (final TodayTask task in open)
            CarryTaskItem(
              id: task.id,
              title: s.taskTitle(task.titleKey),
              detail: s.projectName(task.project.key),
            ),
        ],
        leftCount: open.length,
        tomorrow: <TomorrowPickItem>[
          for (final TodayTask task in open)
            TomorrowPickItem(
              id: task.id,
              title: s.taskTitle(task.titleKey),
              detail: s.projectName(task.project.key),
            ),
        ],
        focusMinutes: summary?.focusMinutesToday ?? 0,
        topThreeDone: done
            .where((TodayTask t) => t.group == TodayGroup.top3)
            .length,
        topThreeTotal: top.length,
        streak: summary?.dayStreak ?? 0,
      );
    }

    final List<TaskData> todayTasks = store.todayTasks;
    final List<TaskData> done = <TaskData>[
      for (final TaskData task in todayTasks)
        if (task.done) task,
    ];
    final List<TaskData> open = _sortedByTime(
      todayTasks.where((TaskData task) => !task.done),
    );
    final DateTime tomorrowDate = store.today.add(const Duration(days: 1));
    final Set<String> openIds = <String>{
      for (final TaskData task in open) task.id,
    };
    final List<TaskData> candidates = <TaskData>[
      ...open,
      for (final TaskData task in _sortedByTime(
        store.tasks.where(
          (TaskData t) => !t.done && t.isScheduledOn(tomorrowDate),
        ),
      ))
        if (!openIds.contains(task.id)) task,
    ];
    final List<TaskData> top = store.top3For(store.today);
    return EveningReviewData(
      timeLabel: timeLabel,
      wins: <String>[for (final TaskData task in done) task.title],
      doneCount: done.length,
      carry: <CarryTaskItem>[
        for (final TaskData task in open)
          CarryTaskItem(
            id: task.id,
            title: task.title,
            detail: _metaFor(task, s),
          ),
      ],
      leftCount: open.length,
      tomorrow: <TomorrowPickItem>[
        for (final TaskData task in candidates)
          TomorrowPickItem(
            id: task.id,
            title: task.title,
            detail: _metaFor(task, s),
          ),
      ],
      focusMinutes: summary?.focusMinutesToday ?? 0,
      topThreeDone: top.where((TaskData t) => t.done).length,
      topThreeTotal: top.length,
      streak: summary?.dayStreak ?? 0,
    );
  }

  Future<void> _openMorningBrief(MorningBriefData data) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (BuildContext route) => MorningBriefPage(
            data: data,
            onStart: () {
              Navigator.of(route).pop();
              unawaited(_openDetail(data.startTask));
            },
          ),
        ),
      );

  Future<void> _openAllDone(AllDoneData data) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (BuildContext route) => AllDonePage(
            data: data,
            onStartReview: () {
              Navigator.of(route).pop();
              unawaited(
                _openEveningReview(
                  _eveningReviewData(context, AppStrings.of(context)),
                ),
              );
            },
            onPlanTomorrow: () {
              Navigator.of(route).pop();
              unawaited(
                _openEveningReview(
                  _eveningReviewData(context, AppStrings.of(context)),
                  initialStep: 1,
                ),
              );
            },
          ),
        ),
      );

  Future<void> _openEveningReview(
    EveningReviewData data, {
    int initialStep = 0,
  }) async {
    final EveningReviewResult? result = await Navigator.of(context)
        .push<EveningReviewResult>(
          MaterialPageRoute<EveningReviewResult>(
            builder: (_) =>
                EveningReviewPage(data: data, initialStep: initialStep),
          ),
        );
    if (!mounted || result == null) return;
    final TaskStore? store = _store;
    if (store == null) return;
    final DateTime tomorrow = store.today.add(const Duration(days: 1));
    try {
      for (final String id in result.carryTaskIds) {
        await store.updateTask(id, <String, dynamic>{
          'scheduled_on': formatApiDate(tomorrow),
        });
      }
      if (result.topThreeTaskIds.isNotEmpty) {
        // 晚间回顾选的是「明天的 Top 3」，直接写入当天成员，不再写优先级。
        await store.setTop3(tomorrow, result.topThreeTaskIds);
      }
    } catch (_) {
      _showSyncError();
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.of(context).eveningSaved),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openOverdueReschedule(List<OverdueTaskItem> items) async {
    final AppStrings s = AppStrings.of(context);
    final DateTime? target = await OverdueRescheduleSheet.show(
      context,
      strings: s,
      tasks: items,
    );
    if (!mounted || target == null) return;
    final TaskStore? store = _store;
    if (store != null) {
      try {
        for (final OverdueTaskItem item in items) {
          await store.updateTask(item.id, <String, dynamic>{
            'scheduled_on': formatApiDate(target),
          });
        }
      } catch (_) {
        _showSyncError();
        return;
      }
    }
    if (!mounted) return;
    final String label = MaterialLocalizations.of(context)
        .formatMediumDate(target);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.overdueMoved(items.length, label)),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// 横幅上的「重试」：主动再探测一次网络，成功会走恢复流程补拉数据。
  Future<void> _retryConnection() async {
    final ConnectivityMonitor monitor = ConnectivityScope.of(context);
    await monitor.recheck();
    if (!mounted) return;
    final TaskStore? store = _store;
    if (store != null) unawaited(store.load(force: true));
  }

  List<Widget> _cards(
    List<TodayTask> tasks,
    AppStrings s, {
    Map<String, String> notes = const <String, String>{},
  }) => <Widget>[
    for (int i = 0; i < tasks.length; i++) ...<Widget>[
      SwipeableTaskCard(
        key: ValueKey<String>(tasks[i].id),
        task: tasks[i],
        strings: s,
        note: notes[tasks[i].id],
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
    final bool offline = ConnectivityScope.offlineOf(context);
    final List<TodayTask> tasks = store == null
        ? _tasks
        : store.todayTasks.map(_todayTaskFromData).toList(growable: false);

    // 设计稿状态栏 62；真机用真实安全区，测试 / 无安全区环境按设计稿留 70。
    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double top = systemTop > 0 ? systemTop + 8 : 70;

    // 底部胶囊（64）+ 留白（6）+ Home Indicator（34）之外再留 16 呼吸。
    // 桌面没有悬浮的底部胶囊，不需要给它留位。
    final double bottom = useDesktopLayout(context)
        ? 24
        : AppTabBarMetrics.height +
              AppTabBarMetrics.bottomInset +
              AppSplashMetrics.homeIndicatorHeight +
              16;

    if (store != null && store.loading && !store.loaded && tasks.isEmpty) {
      // 首次拉数据：铺骨架屏而不是转圈，数据回来时版面不跳。
      return TodaySkeleton(top: top, bottom: bottom);
    }

    final AuthRepository? auth = AuthScope.maybeOf(context);
    // AI 入口只对内测分组开放；普通用户完全不显示 Ask。
    final bool showAsk = auth?.user?.isBeta ?? false;
    final int unreadNotifications =
        NotificationsScope.maybeOf(context)?.unreadCount ?? 0;
    final DateTime now = store?.now ?? DateTime.now();
    final String dateLabel = MaterialLocalizations.of(context)
        .formatFullDate(now);
    final String greetingLabel = auth == null
        ? s.greetingByHour(now.hour)
        : s.todayGreetingFor(auth.displayName, now.hour);

    // 「你的一天」跟随引导里填的工作时间；真实任务 + 今日专注会话驱动色块。
    final DayRibbonData ribbon = buildDayRibbon(
      now: now,
      tasks: store?.tasks ?? const <TaskData>[],
      focusSessions: _focus?.todaySessions ?? const <FocusSessionData>[],
      workStart:
          parseClockTime(auth?.profile?.workStart) ??
          const TimeOfDay(hour: 9, minute: 0),
      workEnd:
          parseClockTime(auth?.profile?.workEnd) ??
          const TimeOfDay(hour: 18, minute: 0),
    );

    // L03 的 Show completed tasks 是真的过滤：关掉后已完成任务卡不再出现，
    // 但进度环仍按完整任务池统计，B06 空态的触发条件也仍是「任务池为空」。
    final bool showCompleted = AppSettingsScope.of(context).showCompletedTasks;
    final List<TodayTask> visible = showCompleted
        ? tasks
        : <TodayTask>[
            for (final TodayTask t in tasks)
              if (!t.done) t,
          ];
    final DateTime todayDate = store?.today ?? _dateOnly(now);
    final List<TaskData> top3Data =
        store?.top3For(todayDate) ?? const <TaskData>[];
    final Set<String> top3Ids = <String>{
      for (final TaskData task in top3Data) task.id,
    };
    final List<TodayTask> top3 = store == null
        ? <TodayTask>[
            for (final TodayTask t in visible)
              if (t.group == TodayGroup.top3) t,
          ]
        : <TodayTask>[
            for (final TaskData data in top3Data)
              if (showCompleted || !data.done) _todayTaskFromData(data),
          ];
    final Map<String, String> top3Notes = <String, String>{
      for (final TaskData data in top3Data)
        if (!data.doneOn(todayDate))
          if (data.isRecurring &&
              data.missedOn != null &&
              _dateOnly(data.missedOn!).isBefore(todayDate))
            data.id: s.top3MissedBadge(
              todayDate
                  .difference(_dateOnly(data.missedOn!))
                  .inDays
                  .clamp(1, 366),
            )
          // AI 注解只解释「为什么是它」；没有注解或注解未就绪时回退到规则理由。
          else if ((store?.aiReasonFor(data.id) ?? '').isNotEmpty)
            data.id: store!.aiReasonFor(data.id)!
          else if (!data.isRecurring &&
              (data.endOn ?? data.scheduledOn) != null &&
              _dateOnly((data.endOn ?? data.scheduledOn)!).isBefore(todayDate))
            data.id: s.top3OverdueBadge(
              todayDate
                  .difference(_dateOnly((data.endOn ?? data.scheduledOn)!))
                  .inDays,
            ),
    };
    final List<TodayTask> later = store == null
        ? <TodayTask>[
            for (final TodayTask t in visible)
              if (t.group == TodayGroup.later) t,
          ]
        : <TodayTask>[
            for (final TodayTask t in visible)
              if (t.group == TodayGroup.later && !top3Ids.contains(t.id)) t,
          ];
    final int done = tasks.where((TodayTask t) => t.done).length;
    final int remaining = <TodayTask>[
      for (final TodayTask t in tasks)
        if (t.group == TodayGroup.later && !t.done) t,
    ].length;

    // 场景入口：逾期优先；全部完成 / 晚间（18:00 后）/ 早间（12:00 前）三选一。
    final List<OverdueTaskItem> overdueItems = _overdueItems();
    final bool top3AllDone = top3Data.every((TaskData task) => task.done);
    final bool allDone =
        tasks.isNotEmpty && done == tasks.length && top3AllDone;
    final List<TodayTask> openTasks = <TodayTask>[
      for (final TodayTask t in tasks)
        if (!t.done) t,
    ];
    final List<Widget> scenarioEntries = <Widget>[
      if (overdueItems.isNotEmpty)
        _TodayEntryCard(
          key: const Key('today_overdue_entry'),
          icon: Icons.error_outline,
          title: s.todayOverdueEntry,
          subtitle: s.todayOverdueSubtitle,
          accent: c.textDanger,
          accentBackground: c.bgDangerSubtle,
          onTap: () => unawaited(_openOverdueReschedule(overdueItems)),
        ),
      if (allDone)
        _TodayEntryCard(
          key: const Key('today_all_done_entry'),
          icon: Icons.check_circle_outline,
          title: s.todayAllDoneEntry,
          subtitle: s.todayAllDoneSubtitle,
          onTap: () => unawaited(_openAllDone(_allDoneData(context, s))),
        )
      else if (openTasks.isNotEmpty && now.hour >= 18)
        _TodayEntryCard(
          key: const Key('today_evening_entry'),
          icon: Icons.nightlight_round,
          title: s.todayEveningEntry,
          subtitle: s.todayEveningSubtitle,
          onTap: () =>
              unawaited(_openEveningReview(_eveningReviewData(context, s))),
        )
      else if (openTasks.isNotEmpty && now.hour < 12)
        _TodayEntryCard(
          key: const Key('today_brief_entry'),
          icon: Icons.wb_sunny_outlined,
          title: s.todayBriefEntry,
          subtitle: s.briefEntrySubtitle(overdueItems.length, openTasks.length),
          subtitleHighlight: overdueItems.isEmpty
              ? null
              : s.briefEntryOverdue(overdueItems.length),
          subtitleHighlightColor: overdueItems.isEmpty ? null : c.textDanger,
          onTap: () => unawaited(
            _openMorningBrief(_morningBriefData(context, s, tasks)),
          ),
        ),
    ];

    // 桌面宽窗口：左栏是任务清单（主角），右栏是「你的一天」与场景入口，
    // 不再把手机的单列竖排拉到 1000 多像素宽。
    if (useDesktopLayout(context) && tasks.isNotEmpty) {
      return ColoredBox(
        color: c.bgCanvas,
        child: Padding(
          padding: EdgeInsets.fromLTRB(32, top, 32, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TodayHeader(
                strings: s,
                date: dateLabel,
                greeting: greetingLabel,
                showNotificationDot: unreadNotifications > 0,
                onAvatar: () => _openProfile(context),
                avatarUrl: auth?.user?.avatarUrl,
                onAsk: showAsk ? () => _openAssistant(s) : null,
                onNotifications: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const NotificationsCenterPage(),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (offline) ...<Widget>[
                OfflineBanner(onRetry: _retryConnection),
                const SizedBox(height: 16),
              ],
              TodayTitleRow(strings: s, done: done, total: tasks.length),
              const SizedBox(height: 20),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.only(bottom: bottom),
                        children: <Widget>[
                          TopThreeHeader(
                            strings: s,
                            onEdit: () => unawaited(_openTop3Editor(s)),
                          ),
                          const SizedBox(height: 16),
                          FocusCheckupCard(
                            strings: s,
                            flags: store?.focusFlags ?? const <String>[],
                          ),
                          if (store != null && top3.isEmpty)
                            Top3EmptyCard(
                              strings: s,
                              suggestions: _top3Recommendations(),
                              onAdopt: () =>
                                  unawaited(_adoptTop3Suggestions(s)),
                              onPick: () => unawaited(_openTop3Editor(s)),
                            )
                          else
                            ..._cards(top3, s, notes: top3Notes),
                          const SizedBox(height: 24),
                          LaterHeader(strings: s, remaining: remaining),
                          const SizedBox(height: 16),
                          ..._cards(later, s),
                          if (store != null &&
                              store.upcomingTasks.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 24),
                            UpcomingSection(
                              tasks: store.upcomingTasks,
                              strings: s,
                              onOpen: _openData,
                              onToggle: _toggleData,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 32),
                    SizedBox(
                      width: 360,
                      child: ListView(
                        padding: EdgeInsets.only(bottom: bottom),
                        children: <Widget>[
                          DayRibbon(strings: s, data: ribbon),
                          const BackgroundGuideCard(),
                          if (scenarioEntries.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 16),
                            for (
                              int i = 0;
                              i < scenarioEntries.length;
                              i++
                            ) ...<Widget>[
                              if (i > 0) const SizedBox(height: 8),
                              scenarioEntries[i],
                            ],
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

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
          // 空态时头部由 TodayEmptyState 自己画，横幅就放到最前面。
          if (offline && tasks.isEmpty) ...<Widget>[
            OfflineBanner(onRetry: _retryConnection),
            const SizedBox(height: 16),
          ],
          if (tasks.isEmpty)
            TodayEmptyState(
              strings: s,
              date: dateLabel,
              greeting: greetingLabel,
              onAdd: _add,
              onAvatar: () => _openProfile(context),
              avatarUrl: auth?.user?.avatarUrl,
              showNotificationDot: unreadNotifications > 0,
              onNotifications: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsCenterPage(),
                ),
              ),
            )
          else ...<Widget>[
            TodayHeader(
              strings: s,
              date: dateLabel,
              greeting: greetingLabel,
              showNotificationDot: unreadNotifications > 0,
              onAvatar: () => _openProfile(context),
              avatarUrl: auth?.user?.avatarUrl,
              onAsk: showAsk ? () => _openAssistant(s) : null,
              onNotifications: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsCenterPage(),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (offline) ...<Widget>[
              OfflineBanner(onRetry: _retryConnection),
              const SizedBox(height: 16),
            ],
            TodayTitleRow(strings: s, done: done, total: tasks.length),
            const SizedBox(height: 16),
            DayRibbon(strings: s, data: ribbon),
            const BackgroundGuideCard(),
            if (scenarioEntries.isNotEmpty) ...<Widget>[
              const SizedBox(height: 16),
              for (int i = 0; i < scenarioEntries.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: 8),
                scenarioEntries[i],
              ],
            ],
            const SizedBox(height: 16),
            TopThreeHeader(
              strings: s,
              onEdit: () => unawaited(_openTop3Editor(s)),
            ),
            const SizedBox(height: 16),
            FocusCheckupCard(
              strings: s,
              flags: store?.focusFlags ?? const <String>[],
            ),
            if (store != null && top3.isEmpty)
              Top3EmptyCard(
                strings: s,
                suggestions: _top3Recommendations(),
                onAdopt: () => unawaited(_adoptTop3Suggestions(s)),
                onPick: () => unawaited(_openTop3Editor(s)),
              )
            else
              ..._cards(top3, s, notes: top3Notes),
            const SizedBox(height: 16),
            LaterHeader(strings: s, remaining: remaining),
            const SizedBox(height: 16),
            ..._cards(later, s),
            if (store != null && store.upcomingTasks.isNotEmpty) ...<Widget>[
              const SizedBox(height: 24),
              UpcomingSection(
                tasks: store.upcomingTasks,
                strings: s,
                onOpen: _openData,
                onToggle: _toggleData,
              ),
            ],
            const SizedBox(height: 16),
            SwipeHint(strings: s),
          ],
        ],
      ),
    );
  }
}

/// Today 顶部的场景入口卡（早间简报 / 逾期 / 全部完成 / 晚间回顾）。
class _TodayEntryCard extends StatelessWidget {
  const _TodayEntryCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.accent,
    this.accentBackground,
    this.subtitleHighlight,
    this.subtitleHighlightColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// 强调色（当前用于「超时未处理」入口），不传则保持中性样式。
  final Color? accent;
  final Color? accentBackground;

  /// 副标题里需要单独强调的前缀（如「未处理 1 项」），必须与 [subtitle] 开头一致。
  final String? subtitleHighlight;
  final Color? subtitleHighlightColor;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Color foreground = accent ?? c.textPrimary;
    return Material(
      color: c.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: accent == null
                  ? c.borderSubtle
                  : accent!.withValues(alpha: 0.4),
              width: accent == null ? 1 : 1.2,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accentBackground ?? c.bgCanvas,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 20, color: foreground),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMediumMedium.copyWith(
                        color: foreground,
                      ),
                    ),
                    _subtitle(c),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 20, color: foreground),
            ],
          ),
        ),
      ),
    );
  }

  Widget _subtitle(AppSemanticColors c) {
    final TextStyle base = AppTextStyles.bodySmallRegular.copyWith(
      color: c.textSecondary,
    );
    final String? highlight = subtitleHighlight;
    final Color? highlightColor = subtitleHighlightColor;
    if (highlight == null ||
        highlight.isEmpty ||
        highlightColor == null ||
        !subtitle.startsWith(highlight)) {
      return Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: base,
      );
    }
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          TextSpan(
            text: highlight,
            style: base.copyWith(
              color: highlightColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(text: subtitle.substring(highlight.length), style: base),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
