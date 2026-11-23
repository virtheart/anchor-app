import 'dart:async';

import 'package:anchor_app/widgets/anchor_sheet.dart';
import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/desktop_layout.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/capture/reminder_limit_guard.dart';
import 'package:anchor_app/features/capture/task_detail_bridge.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/capture/task_detail_page.dart';
import 'package:anchor_app/features/inbox/browse_page.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/inbox/priority_matrix_page.dart';
import 'package:anchor_app/features/inbox/triage_page.dart';
import 'package:anchor_app/features/inbox/widgets/inbox_task_tile.dart';
import 'package:anchor_app/features/search/notifications_page.dart';
import 'package:anchor_app/features/search/search_page.dart';
import 'package:anchor_app/features/today/today_task.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// D01 Inbox：Inbox Tab 的首屏。
///
/// 流程（设计稿没有原型连线，按控件语义推断）：
///   标题右侧搜索 → K01 Search
///   标题右侧更多 → 菜单（Triage / Browse / Priority matrix / Notifications）
///   Triage tip 按钮 → D02 Triage
///   点任务卡      → C07 任务详情
///   勾选圆点      → 直接完成（从列表消失，与 B · Today 的处理一致）
///
/// [store] 可注入：主页面不传（Tab 里自建并常驻），测试里传固定数据。
class InboxPage extends StatefulWidget {
  const InboxPage({super.key, this.store});

  final InboxStore? store;

  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  late final InboxStore _store = widget.store ?? InboxStore();

  /// C07 的详情缓存：在详情里改的完成态 / 子任务都留在这里。
  final TaskDetailStore _details = TaskDetailStore();
  Future<void> _persistQueue = Future<void>.value();

  void _openSearch() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => SearchPage(store: _store)),
  );

  void _openNotifications() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => const NotificationsCenterPage()),
  );

  void _openBrowse() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => BrowsePage(store: _store)),
  );

  void _openPriority() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => PriorityMatrixPage(store: _store)),
  );

  Future<void> _openTriage() async {
    if (!_store.hasTriage) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => TriagePage(store: _store)),
    );
  }

  /// 点任务卡进 C07。真实任务仓里取出完整字段；本地示例数据没有后端任务，
  /// 用 [InboxTask] 现拼一份详情，预览时点卡片也有反馈。
  Future<void> _openTask(InboxTask task) async {
    final TaskStore? tasks = TaskStoreScope.maybeOf(context);
    final TaskData? data = tasks?.taskById(task.id);
    await TaskDetailPage.push(
      context,
      task: data == null ? _todayTask(task) : todayTaskFromData(data),
      store: _details,
      initialDetail: data == null
          ? _detail(task)
          : detailFromData(data, fallbackTime: task.scheduledTime),
      onChanged: data == null
          ? null
          : (TaskDetail detail) => _queueDetailSave(data.id, detail),
      onSkip: tasks == null || data == null || data.seriesId == null
          ? null
          : () => _skipOccurrence(tasks, data.id),
    );
  }

  /// 示例数据没有后端字段：按 InboxTask 的标题 / 日期 / 优先级拼一张 Today 卡。
  static TodayTask _todayTask(InboxTask task) => TodayTask(
    id: task.id,
    titleKey: task.titleKey,
    group: TodayGroup.later,
    project: TodayProject.inbox,
    projectName: task.projectName,
    projectColor: task.projectColor,
    time: task.scheduledTime,
    priority: TodayPriority.values[task.priority.index],
    done: task.done,
    highlighted: task.highlighted,
    metaKind: task.subtaskProgress == null ? null : TodayMetaKind.subtasks,
    metaValue: task.subtaskProgress,
  );

  static TaskDetail _detail(InboxTask task) => TaskDetail(
    id: task.id,
    titleKey: task.titleKey,
    descriptionKey: task.noteKey ?? '',
    date: task.scheduledOn,
    time: task.scheduledTime,
    priority: TaskPriority.values[task.priority.index],
    done: task.done,
    isHighlighted: task.highlighted,
  );

  void _queueDetailSave(String taskId, TaskDetail detail) {
    final TaskStore? tasks = TaskStoreScope.maybeOf(context);
    if (tasks == null) return;
    final Map<String, dynamic> patch = detailPatch(
      detail,
      fallbackDate: tasks.today,
      strings: AppStrings.of(context),
    );
    _persistQueue = _persistQueue
        .then((_) async {
          await tasks.updateTask(taskId, patch);
        })
        .catchError((Object error) async {
          if (!mounted) return;
          if (error is ApiException &&
              await handleReminderLimitError(context, error)) {
            unawaited(tasks.load(force: true));
            return;
          }
          if (mounted) _showSyncError();
        });
  }

  Future<void> _skipOccurrence(TaskStore tasks, String id) async {
    try {
      await tasks.setSkipped(id);
    } catch (_) {
      if (mounted) _showSyncError();
    }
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

  Future<void> _openMenu() async {
    final AppStrings s = AppStrings.of(context);
    final _InboxMenuAction? action =
        await AnchorSheet.showAdaptive<_InboxMenuAction>(
          context: context,
          backgroundColor: AppSemanticColors.of(context).bgSurface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.xxl),
            ),
          ),
          builder: (BuildContext ctx) =>
              _InboxMenuSheet(strings: s, showTriage: _store.hasTriage),
        );
    if (!mounted || action == null) return;
    switch (action) {
      case _InboxMenuAction.browse:
        _openBrowse();
      case _InboxMenuAction.triage:
        await _openTriage();
      case _InboxMenuAction.priority:
        _openPriority();
      case _InboxMenuAction.notifications:
        _openNotifications();
      case _InboxMenuAction.search:
        _openSearch();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double top = systemTop > 0 ? systemTop + 8 : 70;
    // 桌面没有悬浮的底部胶囊，不需要给它留位。
    final double bottom = useDesktopLayout(context)
        ? 24
        : AppTabBarMetrics.height +
              AppTabBarMetrics.bottomInset +
              AppSplashMetrics.homeIndicatorHeight +
              16;

    if (useDesktopLayout(context)) {
      // 桌面：「本周」与「以后再说」并排成两栏，各自滚动。
      return AnimatedBuilder(
        animation: _store,
        builder: (BuildContext context, Widget? _) => ColoredBox(
          color: c.bgCanvas,
          child: Padding(
            padding: EdgeInsets.fromLTRB(32, top, 32, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _TitleRow(
                  count: _store.pendingCount,
                  strings: s,
                  onSearch: _openSearch,
                  onMenu: _openMenu,
                ),
                if (_store.hasTriage) ...<Widget>[
                  const SizedBox(height: 16),
                  _TriageTip(
                    count: _store.triageCount,
                    strings: s,
                    onTriage: () => _openTriage(),
                  ),
                ],
                const SizedBox(height: 20),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _column(s, s.inboxThisWeek, InboxBucket.thisWeek, bottom),
                      const SizedBox(width: 32),
                      _column(s, s.inboxSomeday, InboxBucket.someday, bottom),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _store,
      builder: (BuildContext context, Widget? _) => ColoredBox(
        color: c.bgCanvas,
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, top, 20, bottom),
          children: <Widget>[
            _TitleRow(
              count: _store.pendingCount,
              strings: s,
              onSearch: _openSearch,
              onMenu: _openMenu,
            ),
            if (_store.hasTriage) ...<Widget>[
              const SizedBox(height: 16),
              _TriageTip(
                count: _store.triageCount,
                strings: s,
                onTriage: () => _openTriage(),
              ),
            ],
            const SizedBox(height: 16),
            AnchorSectionLabel(s.inboxThisWeek),
            const SizedBox(height: 16),
            ..._cards(_store.bucketTasks(InboxBucket.thisWeek), s),
            const SizedBox(height: 16),
            AnchorSectionLabel(s.inboxSomeday),
            const SizedBox(height: 16),
            ..._cards(_store.bucketTasks(InboxBucket.someday), s),
          ],
        ),
      ),
    );
  }

  Widget _column(
    AppStrings s,
    String label,
    InboxBucket bucket,
    double bottom,
  ) {
    return Expanded(
      child: ListView(
        padding: EdgeInsets.only(bottom: bottom),
        children: <Widget>[
          AnchorSectionLabel(label),
          const SizedBox(height: 16),
          ..._cards(_store.bucketTasks(bucket), s),
        ],
      ),
    );
  }

  List<Widget> _cards(List<InboxTask> tasks, AppStrings s) => <Widget>[
    for (int i = 0; i < tasks.length; i++) ...<Widget>[
      InboxTaskTile(
        key: ValueKey<String>(tasks[i].id),
        task: tasks[i],
        strings: s,
        onToggle: () => _store.toggleDone(tasks[i].id),
        onTap: () => _openTask(tasks[i]),
      ),
      if (i < tasks.length - 1) const SizedBox(height: 8),
    ],
  ];
}

class _TitleRow extends StatelessWidget {
  const _TitleRow({
    required this.count,
    required this.strings,
    required this.onSearch,
    required this.onMenu,
  });

  final int count;
  final AppStrings strings;
  final VoidCallback onSearch;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return SizedBox(
      height: 40,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Text(
            strings.inboxTitle,
            style: AppTextStyles.headingH1.copyWith(color: c.textPrimary),
          ),
          const SizedBox(width: 10),
          Container(
            constraints: const BoxConstraints(minWidth: 28),
            height: 20,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius: BorderRadius.circular(AppRadius.full),
              border: Border.all(color: c.borderSubtle),
            ),
            child: Text(
              '$count',
              style: AppTextStyles.numberXSmall.copyWith(
                color: c.textSecondary,
              ),
            ),
          ),
          const Spacer(),
          AnchorRoundIconButton(
            key: const Key('inbox_search'),
            icon: Icons.search,
            label: strings.inboxMenuSearch,
            onTap: onSearch,
          ),
          const SizedBox(width: 8),
          AnchorRoundIconButton(
            key: const Key('inbox_menu'),
            icon: Icons.more_horiz,
            label: strings.inboxMenuTitle,
            onTap: onMenu,
          ),
        ],
      ),
    );
  }
}

class _TriageTip extends StatelessWidget {
  const _TriageTip({
    required this.count,
    required this.strings,
    required this.onTriage,
  });

  final int count;
  final AppStrings strings;
  final VoidCallback onTriage;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.bolt_outlined, size: 20, color: c.textPrimary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.triageTip(count),
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  strings.triageTipBody,
                  maxLines: 2,
                  style: AppTextStyles.captionRegular.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: strings.triageAction,
            child: GestureDetector(
              key: const Key('inbox_triage_button'),
              onTap: onTriage,
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: c.bgPrimary,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      strings.triageAction,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: c.textOnPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.keyboard_double_arrow_right,
                      size: 16,
                      color: c.textOnPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _InboxMenuAction { browse, triage, priority, notifications, search }

/// D01 的「更多」菜单（设计稿只画了按钮，没有展开态）。
/// 用系统 bottom sheet + 与 L 分区一致的行样式，避免再造一套弹窗。
class _InboxMenuSheet extends StatelessWidget {
  const _InboxMenuSheet({required this.strings, required this.showTriage});

  final AppStrings strings;
  final bool showTriage;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<(_InboxMenuAction, IconData, String)>
    items = <(_InboxMenuAction, IconData, String)>[
      if (showTriage)
        (_InboxMenuAction.triage, Icons.bolt_outlined, strings.inboxMenuTriage),
      (_InboxMenuAction.browse, Icons.folder_outlined, strings.inboxMenuBrowse),
      (
        _InboxMenuAction.priority,
        Icons.grid_on_outlined,
        strings.inboxMenuPriority,
      ),
      (
        _InboxMenuAction.notifications,
        Icons.notifications_none,
        strings.inboxMenuNotifications,
      ),
      (_InboxMenuAction.search, Icons.search, strings.inboxMenuSearch),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 36,
                height: 5,
                decoration: BoxDecoration(
                  color: c.borderStrong,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              strings.inboxMenuTitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: 8),
            for (final (_InboxMenuAction action, IconData icon, String label)
                in items)
              Semantics(
                button: true,
                label: label,
                child: GestureDetector(
                  key: Key('inbox_menu_${action.name}'),
                  onTap: () => Navigator.of(context).pop(action),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: c.borderSubtle)),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(icon, size: 20, color: c.textPrimary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            label,
                            style: AppTextStyles.bodyLargeRegular.copyWith(
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          size: 20,
                          color: c.textTertiary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
