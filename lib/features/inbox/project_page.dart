import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/sharing_api.dart';
import 'package:anchor_app/core/sharing_scope.dart';
import 'package:anchor_app/core/sharing_store.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/features/capture/capture_page.dart';
import 'package:anchor_app/features/capture/capture_parser.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/inbox/widgets/inbox_task_tile.dart';
import 'package:anchor_app/features/sharing/assign_task_sheet.dart';
import 'package:anchor_app/features/sharing/members_page.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// D04 / D05 Project：同一个页面的三种视图（List / Board / Timeline）。
///
/// 设计稿把 List 和 Board 画成两张画框，但它们共享同一套头部（图标、名称、
/// 副标题、成员头像、8/14 进度）与同一个分段控件，所以实现成一个页面切换
/// 视图，避免两份头部各改一半。
///
/// Timeline 设计稿没画，按同样头部补一个按日期分列的版本 —— 保留入口，
/// 不让分段控件里有一个点不动的选项。
class ProjectPage extends StatefulWidget {
  const ProjectPage({
    super.key,
    required this.store,
    required this.projectId,
    this.initialView,
  });

  final InboxStore store;
  final String projectId;
  final InboxProjectView? initialView;

  @override
  State<ProjectPage> createState() => _ProjectPageState();
}

class _ProjectPageState extends State<ProjectPage> {
  late InboxProjectView _view =
      widget.initialView ??
      widget.store.projectById(widget.projectId)?.defaultView ??
      InboxProjectView.list;

  final Set<String> _collapsed = <String>{};
  SharingStore? _sharing;
  bool _requested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sharing = SharingScope.maybeOf(context);
    if (_requested) return;
    _requested = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(widget.store.loadProjectTasks(widget.projectId));
      final SharingStore? sharing = _sharing;
      if (sharing != null) unawaited(sharing.loadProject(widget.projectId));
    });
  }

  Future<void> _openMembers() => MembersPage.show(
    context,
    store: widget.store,
    projectId: widget.projectId,
  );

  Future<void> _openAssign(InboxProject project, InboxTask task) async {
    final AppStrings s = AppStrings.of(context);
    if (!project.canEdit) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.sharingViewerReadOnly),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final String? name = await AssignTaskSheet.show(
      context,
      store: widget.store,
      task: task,
      project: project,
    );
    if (name == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.sharingAssignedTo(name)),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _toggleTask(InboxProject project, InboxTask task) {
    if (!project.canEdit) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.of(context).sharingViewerReadOnly),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    widget.store.toggleProjectTaskDone(task.id);
  }

  /// 看板列的加号：复用 C01 记录卡，提交后直接落到当前项目。
  Future<void> _addTask() async {
    final AppStrings s = AppStrings.of(context);
    final CaptureResult? result = await CapturePage.show(
      context,
      projects: widget.store.projects,
    );
    if (result == null || !mounted) return;
    final CaptureDraft draft = result.draft;
    final DateTime? date = draft.date;
    final TimeOfDay? time = draft.time;
    final String? dueLabel = (date == null && time == null) ||
            (result.scheduleWasEdited && date == null)
        ? null
        : <String>[
            if (date != null) s.captureDateChip(date),
            if (time != null) s.time(time),
          ].join(' · ');
    try {
      await widget.store.addCaptured(
        title: draft.title,
        dueLabel: dueLabel,
        priority: switch (draft.priority) {
          1 => InboxPriority.p1,
          2 => InboxPriority.p2,
          3 => InboxPriority.p3,
          _ => InboxPriority.p4,
        },
        projectId: widget.projectId,
        scheduledOn: date,
        scheduledTime: time,
        durationMinutes: result.durationMinutes,
        reminder: result.reminder.apiValue,
        endOn: result.endDate,
        dailyReminderTime: result.dailyReminderTime == null
            ? null
            : formatApiTime(result.dailyReminderTime!),
        repeatKind: result.repeat.kind.name,
        repeatWeekdays: result.repeat.apiWeekdays,
        repeatEnd: result.repeat.apiEnd,
        repeatEndOn: result.repeat.apiEndOn,
        repeatCount: result.repeat.apiCount,
        inferDateFromTime: !result.scheduleWasEdited,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.networkErrorTitle),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable?>[widget.store, _sharing]),
      builder: (BuildContext context, Widget? _) {
        final InboxProject? project = widget.store.projectById(
          widget.projectId,
        );
        if (project == null) {
          return ColoredBox(color: c.bgCanvas);
        }
        final double systemTop = MediaQuery.viewPaddingOf(context).top;
        final double top = systemTop > 0 ? systemTop : 62;
        final double bottom = MediaQuery.viewPaddingOf(context).bottom;

        return Scaffold(
          backgroundColor: c.bgCanvas,
          body: Column(
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(20, top, 20, 0),
                child: AnchorPageTopBar(
                  title: '',
                  onBack: () => Navigator.of(context).maybePop(),
                  trailing: <Widget>[
                    AnchorRoundIconButton(
                      key: const Key('project_members'),
                      icon: Icons.person_add_alt,
                      label: s.projectAddMember,
                      onTap: _openMembers,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _Header(
                  project: project,
                  strings: s,
                  members: _sharing?.membershipFor(widget.projectId)?.members,
                  showFallbackAvatars:
                      !widget.store.attached && project.isShared,
                  onMembersTap: _openMembers,
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _ViewSwitch(
                  value: _view,
                  onChanged: (InboxProjectView v) => setState(() => _view = v),
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: switch (_view) {
                  InboxProjectView.list => _ListView(
                    store: widget.store,
                    projectId: project.id,
                    strings: s,
                    collapsed: _collapsed,
                    onTaskTap: (InboxTask task) => _openAssign(project, task),
                    onToggleTask: (InboxTask task) =>
                        _toggleTask(project, task),
                    onToggleSection: (String key) => setState(() {
                      if (!_collapsed.remove(key)) _collapsed.add(key);
                    }),
                  ),
                  InboxProjectView.board => _BoardView(
                    store: widget.store,
                    projectId: project.id,
                    strings: s,
                    onTaskTap: (InboxTask task) => _openAssign(project, task),
                    onAddTask: _addTask,
                  ),
                  InboxProjectView.timeline => _TimelineView(
                    store: widget.store,
                    projectId: project.id,
                    strings: s,
                    onTaskTap: (InboxTask task) => _openAssign(project, task),
                  ),
                },
              ),
            ],
          ),
          bottomNavigationBar: bottom > 0
              ? SizedBox(height: bottom)
              : const SizedBox(height: 16),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.project,
    required this.strings,
    required this.onMembersTap,
    required this.showFallbackAvatars,
    this.members,
  });

  final InboxProject project;
  final AppStrings strings;
  final List<SharingMemberData>? members;
  final bool showFallbackAvatars;
  final VoidCallback onMembersTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: c.bgSurface,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: c.borderDefault),
              ),
              alignment: Alignment.center,
              child: Icon(
                project.icon.data,
                size: 22,
                color: project.color.colorOf(c),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    strings.inboxProjectName(project.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headingH3.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    project.isShared
                        ? (project.dueKey == null
                              ? strings.projectMemberCount(project.members)
                              : strings.projectMeta(
                                  project.members,
                                  strings.inboxDue(project.dueKey!),
                                ))
                        : strings.projectJustMe,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _AvatarStack(
              members: members,
              fallbackCount: project.members,
              showFallback: showFallbackAvatars,
              onTap: onMembersTap,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: AnchorProgressBar(value: project.progress, height: 6),
            ),
            const SizedBox(width: 10),
            Text(
              '${project.done}/${project.total}',
              style: AppTextStyles.numberXSmall.copyWith(
                color: c.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 成员头像：设计稿是照片，仓库里没有这些人的头像资源，用首字母圆代替，
/// 颜色取 accent 语义色，深色下自动提亮。有真实成员时按真实名单画；
/// 接入真实数据后未加载 / 只有自己的项目不再用 J·M·R 占位。
class _AvatarStack extends StatelessWidget {
  const _AvatarStack({
    required this.members,
    required this.fallbackCount,
    required this.showFallback,
    required this.onTap,
  });

  final List<SharingMemberData>? members;
  final int fallbackCount;
  final bool showFallback;
  final VoidCallback onTap;

  static const List<String> _initials = <String>['J', 'M', 'R'];

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<Color> colors = <Color>[
      c.accentPurple,
      c.accentOrange,
      c.accentSky,
    ];
    final List<String> labels = members != null
        ? <String>[
            for (final SharingMemberData member in members!.take(3))
              member.displayName.isEmpty
                  ? '?'
                  : member.displayName.characters.first.toUpperCase(),
          ]
        : showFallback
        ? _initials.take(fallbackCount.clamp(0, 3)).toList()
        : const <String>[];
    if (labels.isEmpty) return const SizedBox.shrink();
    return GestureDetector(
      key: const Key('project_avatars'),
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (int i = 0; i < labels.length; i++)
            Transform.translate(
              offset: Offset(i == 0 ? 0 : -10.0 * i, 0),
              child: Container(
                width: 34,
                height: 34,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: c.bgSurface,
                  shape: BoxShape.circle,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: colors[i % colors.length].withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    labels[i],
                    style: AppTextStyles.labelSmall.copyWith(
                      color: colors[i % colors.length],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ViewSwitch extends StatelessWidget {
  const _ViewSwitch({required this.value, required this.onChanged});

  final InboxProjectView value;
  final ValueChanged<InboxProjectView> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<(InboxProjectView, IconData, String)> items =
        <(InboxProjectView, IconData, String)>[
          (
            InboxProjectView.list,
            Icons.format_list_bulleted,
            s.projectViewList,
          ),
          (InboxProjectView.board, Icons.grid_view, s.projectViewBoard),
          (
            InboxProjectView.timeline,
            Icons.calendar_today_outlined,
            s.projectViewTimeline,
          ),
        ];

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(color: c.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final (InboxProjectView v, IconData icon, String label)
                in items)
              GestureDetector(
                key: Key('project_view_${v.name}'),
                onTap: () => onChanged(v),
                child: Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    // 设计稿的选中项是「描边胶囊」而不是实心块（D04 的 List）。
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    border: v == value
                        ? Border.all(color: c.textPrimary, width: 1.5)
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        icon,
                        size: 16,
                        color: v == value ? c.textPrimary : c.textTertiary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: v == value ? c.textPrimary : c.textSecondary,
                          fontWeight: v == value
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ListView extends StatelessWidget {
  const _ListView({
    required this.store,
    required this.projectId,
    required this.strings,
    required this.collapsed,
    required this.onTaskTap,
    required this.onToggleTask,
    required this.onToggleSection,
  });

  final InboxStore store;
  final String projectId;
  final AppStrings strings;
  final Set<String> collapsed;
  final ValueChanged<InboxTask> onTaskTap;
  final ValueChanged<InboxTask> onToggleTask;
  final ValueChanged<String> onToggleSection;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Map<InboxSection, List<InboxTask>> grouped = store.tasksBySection(
      projectId,
    );
    final List<InboxTask> ungrouped = <InboxTask>[
      for (final InboxTask t in store.projectTasks(projectId))
        if (t.section == null) t,
    ];
    final List<(String, String, List<InboxTask>)> groups =
        <(String, String, List<InboxTask>)>[
          if (ungrouped.isNotEmpty)
            ('general', strings.projectTasksSection, ungrouped),
          for (final InboxSection section in InboxSection.values)
            if (grouped[section]?.isNotEmpty ?? false)
              (section.name, section.label, grouped[section]!),
        ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: <Widget>[
        for (final (String key, String label, List<InboxTask> tasks)
            in groups) ...<Widget>[
          GestureDetector(
            onTap: () => onToggleSection(key),
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              height: 20,
              child: Row(
                children: <Widget>[
                  Icon(
                    collapsed.contains(key)
                        ? Icons.chevron_right
                        : Icons.keyboard_arrow_down,
                    size: 16,
                    color: c.textTertiary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: AppTextStyles.bodyMediumMedium.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${tasks.length}',
                    style: AppTextStyles.numberXSmall.copyWith(
                      color: c.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (!collapsed.contains(key))
            for (final InboxTask task in tasks)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InboxTaskTile(
                  task: task,
                  strings: strings,
                  onTap: () => onTaskTap(task),
                  onToggle: () => onToggleTask(task),
                ),
              ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

/// D05 看板：按状态分列（To do / Doing），卡片带分组标签与负责人。
class _BoardView extends StatelessWidget {
  const _BoardView({
    required this.store,
    required this.projectId,
    required this.strings,
    required this.onTaskTap,
    required this.onAddTask,
  });

  final InboxStore store;
  final String projectId;
  final AppStrings strings;
  final ValueChanged<InboxTask> onTaskTap;
  final VoidCallback onAddTask;

  @override
  Widget build(BuildContext context) {
    final List<InboxTask> open = <InboxTask>[
      for (final InboxTask t in store.projectTasks(projectId))
        if (!t.done) t,
    ];
    final List<InboxTask> doing = <InboxTask>[
      for (final InboxTask t in open)
        if (t.doing) t,
    ];
    final List<InboxTask> todo = <InboxTask>[
      for (final InboxTask t in open)
        if (!t.doing) t,
    ];

    return ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: <Widget>[
        _BoardColumn(
          title: strings.boardToDo,
          tasks: todo,
          strings: strings,
          onTaskTap: onTaskTap,
          onAddTask: onAddTask,
        ),
        const SizedBox(width: 12),
        _BoardColumn(
          title: strings.boardDoing,
          tasks: doing,
          strings: strings,
          onTaskTap: onTaskTap,
          onAddTask: onAddTask,
        ),
      ],
    );
  }
}

class _BoardColumn extends StatelessWidget {
  const _BoardColumn({
    required this.title,
    required this.tasks,
    required this.strings,
    required this.onTaskTap,
    required this.onAddTask,
  });

  final String title;
  final List<InboxTask> tasks;
  final AppStrings strings;
  final ValueChanged<InboxTask> onTaskTap;
  final VoidCallback onAddTask;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      width: 256,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.borderSubtle),
      ),
      // 看板是横向滚动，每列的高度被视口锁死；卡片多了必须让列自己纵向滚动，
      // 否则 Column 会直接溢出。
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
              child: Row(
                children: <Widget>[
                  Text(
                    title,
                    style: AppTextStyles.bodyMediumMedium.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${tasks.length}',
                    style: AppTextStyles.numberXSmall.copyWith(
                      color: c.textTertiary,
                    ),
                  ),
                  const Spacer(),
                  Semantics(
                    button: true,
                    label: strings.addTaskLabel,
                    child: GestureDetector(
                      key: Key('board_add_${title.hashCode}'),
                      onTap: onAddTask,
                      behavior: HitTestBehavior.opaque,
                      child: Icon(Icons.add, size: 18, color: c.textTertiary),
                    ),
                  ),
                ],
              ),
            ),
            for (final InboxTask task in tasks)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _BoardCard(
                  task: task,
                  strings: strings,
                  onTap: () => onTaskTap(task),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BoardCard extends StatelessWidget {
  const _BoardCard({
    required this.task,
    required this.strings,
    required this.onTap,
  });

  final InboxTask task;
  final AppStrings strings;
  final VoidCallback onTap;

  String? _assigneeLabel() {
    final String? name = task.assigneeName;
    if (name != null && name.isNotEmpty) return name;
    final String? key = task.assigneeKey;
    return key == null ? null : strings.memberName(key);
  }

  String _dueLabel() {
    final DateTime? date = task.scheduledOn;
    if (date != null) {
      final String day = strings.captureDateChip(date);
      final TimeOfDay? time = task.scheduledTime;
      return time == null ? day : '$day · ${strings.time(time)}';
    }
    return task.dueKey == null ? '' : strings.inboxDue(task.dueKey!);
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: c.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (task.section != null) ...<Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: c.bgSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  task.section!.label,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            Text(
              strings.inboxTaskTitle(task.titleKey),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyMediumMedium.copyWith(
                color: c.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: c.textTertiary,
                ),
                const SizedBox(width: 4),
                Text(
                  _dueLabel(),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                const Spacer(),
                if (_assigneeLabel() != null)
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: c.accentPurple.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _assigneeLabel()!.characters.first.toUpperCase(),
                      style: AppTextStyles.captionMicro.copyWith(
                        color: c.accentPurple,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Timeline：设计稿没画，按「日期列 + 卡片」补一个最小可用版本。
class _TimelineView extends StatelessWidget {
  const _TimelineView({
    required this.store,
    required this.projectId,
    required this.strings,
    required this.onTaskTap,
  });

  final InboxStore store;
  final String projectId;
  final AppStrings strings;
  final ValueChanged<InboxTask> onTaskTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<InboxTask> open = <InboxTask>[
      for (final InboxTask t in store.projectTasks(projectId))
        if (!t.done) t,
    ];
    final bool realDates = open.any(
      (InboxTask task) => task.scheduledOn != null,
    );
    final List<(String, List<InboxTask>)> columns;

    if (realDates) {
      final Map<DateTime, List<InboxTask>> byDate =
          <DateTime, List<InboxTask>>{};
      final List<InboxTask> someday = <InboxTask>[];
      for (final InboxTask task in open) {
        final DateTime? date = task.scheduledOn;
        if (date == null) {
          someday.add(task);
          continue;
        }
        final DateTime day = DateTime(date.year, date.month, date.day);
        byDate.putIfAbsent(day, () => <InboxTask>[]).add(task);
      }
      final List<DateTime> days = byDate.keys.toList()..sort();
      for (final DateTime day in days) {
        byDate[day]!.sort(
          (InboxTask a, InboxTask b) => (a.scheduledTime?.hour ?? 0).compareTo(
            b.scheduledTime?.hour ?? 0,
          ),
        );
      }
      columns = <(String, List<InboxTask>)>[
        for (final DateTime day in days)
          (strings.captureDateChip(day), byDate[day]!),
        if (someday.isNotEmpty) (strings.inboxSomeday, someday),
      ];
    } else {
      // 未接入真实日期时保留设计稿里的相对日期顺序。
      const List<String> order = <String>[
        'today',
        'tomorrow',
        'fri',
        'nov10',
        'nov17',
        'nov18',
        'nov19',
        'nov20',
        'nov21',
      ];
      final Map<String, List<InboxTask>> byDate = <String, List<InboxTask>>{};
      for (final InboxTask t in open) {
        final String key = t.dueKey ?? 'someday';
        byDate.putIfAbsent(key, () => <InboxTask>[]).add(t);
      }
      columns = <(String, List<InboxTask>)>[
        for (final String key in order)
          if (byDate.containsKey(key)) (strings.inboxDue(key), byDate[key]!),
        if (byDate.containsKey('someday'))
          (strings.inboxSomeday, byDate['someday']!),
      ];
    }

    return ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: <Widget>[
        for (final (String label, List<InboxTask> tasks) in columns) ...[
          SizedBox(
            width: 220,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  label,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: c.textTertiary,
                  ),
                ),
                const SizedBox(height: 10),
                for (final InboxTask task in tasks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _BoardCard(
                      task: task,
                      strings: strings,
                      onTap: () => onTaskTap(task),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
        ],
      ],
    );
  }
}
