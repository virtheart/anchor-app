import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/local_notifications.dart';
import 'package:anchor_app/core/local_reminder_scope.dart';
import 'package:anchor_app/features/capture/priority_labels_sheet.dart';
import 'package:anchor_app/features/capture/schedule_sheet.dart';
import 'package:anchor_app/features/capture/task_activity_page.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/capture/task_subtasks_page.dart';
import 'package:anchor_app/features/capture/time_reminder_sheet.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/features/capture/widgets/task_action_bar.dart';
import 'package:anchor_app/features/capture/widgets/task_properties_card.dart';
import 'package:anchor_app/features/capture/widgets/task_subtasks_card.dart';
import 'package:anchor_app/features/focus/focus_flow_page.dart';
import 'package:anchor_app/features/focus/focus_models.dart';
import 'package:anchor_app/features/today/today_task.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// C07 任务详情。
///
/// 详细内容存在 [TaskDetailStore] 里；页面只负责渲染与把抽屉结果写回 store。
/// 返回 Today 后由调用方从 store 同步完成态，所以这里不需要回传结果。
class TaskDetailPage extends StatefulWidget {
  const TaskDetailPage({
    super.key,
    required this.task,
    required this.store,
    this.now,
    this.initialDetail,
    this.onChanged,
    this.onSkip,
  });

  final TodayTask task;
  final TaskDetailStore store;
  final TaskDetail? initialDetail;

  /// 真实任务仓接入时，每次保存都把完整详情回写为 PATCH。
  final ValueChanged<TaskDetail>? onChanged;

  /// 重复任务「跳过本次」：由调用方写入后端并刷新下一次 occurrence。
  final Future<void> Function()? onSkip;

  /// 测试注入「今天」。
  final DateTime? now;

  static const Key moreKey = Key('task_detail_more');
  static const Key shareKey = Key('task_detail_share');
  static const Key checkboxKey = Key('task_detail_checkbox');
  static const Key descriptionKey = Key('task_detail_description');
  static const Key moreSubtasksKey = Key('task_more_subtasks');
  static const Key moreActivityKey = Key('task_more_activity');
  static const Key moreSkipKey = Key('task_more_skip');

  static Future<void> push(
    BuildContext context, {
    required TodayTask task,
    required TaskDetailStore store,
    DateTime? now,
    TaskDetail? initialDetail,
    ValueChanged<TaskDetail>? onChanged,
    Future<void> Function()? onSkip,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (BuildContext _) => TaskDetailPage(
        task: task,
        store: store,
        now: now,
        initialDetail: initialDetail,
        onChanged: onChanged,
        onSkip: onSkip,
      ),
    ),
  );

  @override
  State<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends State<TaskDetailPage> {
  late TaskDetail _detail;

  @override
  void initState() {
    super.initState();
    _detail = widget.initialDetail ?? widget.store.detailFor(widget.task);
    if (widget.initialDetail != null) widget.store.save(_detail);
  }

  void _save(TaskDetail next) {
    widget.store.save(next);
    setState(() => _detail = next);
    widget.onChanged?.call(next);
  }

  void _toggleDone() => _save(_detail.copyWith(done: !_detail.done));

  void _complete() {
    _save(_detail.copyWith(done: true));
    Navigator.of(context).maybePop();
  }

  Future<void> _openSchedule() async {
    final ScheduleSelection? value = await ScheduleSheet.show(
      context,
      strings: AppStrings.of(context),
      now: widget.now,
      initial: ScheduleSelection(
        date: _detail.date,
        time: _detail.time,
        durationMinutes: _detail.durationMinutes,
        reminder: _detail.reminder,
        remindAtPlace: _detail.remindAtPlace,
        repeat: _detail.repeat,
      ),
    );
    if (!mounted || value == null) return;
    _save(
      _detail.copyWith(
        date: value.date,
        replaceDate: true,
        time: value.time,
        durationMinutes: value.durationMinutes,
        reminder: value.reminder,
        remindAtPlace: value.remindAtPlace,
        repeat: value.repeat,
      ),
    );
  }

  Future<void> _openTimeReminder() async {
    final TimeReminderValue? value = await TimeReminderSheet.show(
      context,
      strings: AppStrings.of(context),
      time: _detail.time ?? const TimeOfDay(hour: 9, minute: 0),
      durationMinutes: _detail.durationMinutes,
      reminder: _detail.reminder,
      remindAtPlace: _detail.remindAtPlace,
      date: _detail.date,
      now: widget.now,
    );
    if (!mounted || value == null) return;
    _save(
      _detail.copyWith(
        time: value.time,
        durationMinutes: value.durationMinutes,
        reminder: value.reminder,
        remindAtPlace: value.remindAtPlace,
      ),
    );
  }

  Future<void> _openPriorityLabels() async {
    final PriorityLabelsValue? value = await PriorityLabelsSheet.show(
      context,
      strings: AppStrings.of(context),
      priority: _detail.priority,
      labels: _detail.labels,
    );
    if (!mounted || value == null) return;
    _save(_detail.copyWith(priority: value.priority, labels: value.labels));
  }

  Future<void> _openSubtasks() async {
    await TaskSubtasksPage.push(
      context,
      task: widget.task,
      store: widget.store,
      now: widget.now,
    );
    if (!mounted) return;
    _save(widget.store.detailFor(widget.task));
  }

  Future<void> _openActivity() async {
    await TaskActivityPage.push(context, task: widget.task);
    if (!mounted) return;
    setState(() => _detail = widget.store.detailFor(widget.task));
  }

  FocusTask _focusTask(AppStrings s) {
    String? nextSubtask;
    for (final TaskSubtask subtask in _detail.subtasks) {
      if (!subtask.done) {
        nextSubtask = s.taskDetailText(subtask.key);
        break;
      }
    }
    return FocusTask(
      title: s.taskTitle(_detail.titleKey),
      taskId: widget.task.id,
      highlighted: widget.task.highlighted,
      timeLabel: _detail.time == null ? '' : s.time(_detail.time!),
      projectLabel: s.projectName(widget.task.projectLabel),
      priorityLabel: _detail.priority == TaskPriority.p4
          ? null
          : _detail.priority.label,
      nextSubtask: nextSubtask,
      subtaskProgress: _detail.subtasks.isEmpty
          ? ''
          : '${_detail.doneSubtasks}/${_detail.subtasks.length}',
    );
  }

  Future<void> _openFocus() async {
    final AppStrings s = AppStrings.of(context);
    final FocusOutcome? outcome = await FocusFlowPage.show(
      context,
      strings: s,
      task: _focusTask(s),
    );
    if (!mounted || outcome == null || !outcome.taskDone) return;
    _save(_detail.copyWith(done: true));
  }

  Future<void> _openMore() async {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String? choice = await AnchorSheet.show<String>(
      context,
      height: widget.onSkip == null ? 220 : 288,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          children: <Widget>[
            CaptureNavRow(
              key: TaskDetailPage.moreSubtasksKey,
              icon: Icons.checklist_rounded,
              label: s.captureSubtasksAndFiles,
              value: '',
              onTap: () => Navigator.of(context).pop('subtasks'),
            ),
            const SizedBox(height: 8),
            CaptureNavRow(
              key: TaskDetailPage.moreActivityKey,
              icon: Icons.history_rounded,
              label: s.captureActivity,
              value: '',
              onTap: () => Navigator.of(context).pop('activity'),
            ),
            if (widget.onSkip != null) ...<Widget>[
              const SizedBox(height: 8),
              CaptureNavRow(
                key: TaskDetailPage.moreSkipKey,
                icon: Icons.skip_next_rounded,
                label: s.taskDetailSkipOccurrence,
                value: '',
                onTap: () => Navigator.of(context).pop('skip'),
              ),
            ],
            const SizedBox(height: 8),
            Divider(height: 1, thickness: 1, color: c.borderSubtle),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'subtasks':
        await _openSubtasks();
      case 'activity':
        await _openActivity();
      case 'skip':
        await widget.onSkip?.call();
        if (mounted) Navigator.of(context).maybePop();
    }
  }

  void _share() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.of(context).captureLinkCopied),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String title = s.taskTitle(_detail.titleKey);
    final DateTime today = widget.now ?? DateTime.now();
    final LocalReminder? snooze = _detail.done
        ? null
        : LocalReminderScope.maybeOf(context)?.snoozeForTask(widget.task.id);

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          MediaQuery.paddingOf(context).top + 8,
          20,
          28,
        ),
        children: <Widget>[
          AnchorPageTopBar(
            title: '',
            trailing: <Widget>[
              AnchorRoundIconButton(
                key: TaskDetailPage.shareKey,
                icon: Icons.ios_share_rounded,
                label: s.captureShare,
                size: 48,
                onTap: _share,
              ),
              AnchorRoundIconButton(
                key: TaskDetailPage.moreKey,
                icon: Icons.more_horiz_rounded,
                label: s.captureMore,
                size: 48,
                onTap: _openMore,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: widget.task.projectColorOf(context),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${s.projectName(widget.task.projectLabel)} · '
                  '${s.captureSectionBrief}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLargeRegular.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: TaskCheckbox(
                  key: TaskDetailPage.checkboxKey,
                  done: _detail.done,
                  size: 28,
                  onTap: _toggleDone,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    color: widget.task.highlighted
                        ? c.highlightMarker
                        : Colors.transparent,
                    child: Text(
                      title,
                      style: AppTextStyles.headingH2.copyWith(
                        color: widget.task.highlighted
                            ? c.highlightOnMarker
                            : c.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            _detail.descriptionKey.isEmpty
                ? s.captureNoDescription
                : s.taskDetailText(_detail.descriptionKey),
            key: TaskDetailPage.descriptionKey,
            style: AppTextStyles.bodyLargeRegular.copyWith(
              color: _detail.descriptionKey.isEmpty
                  ? c.textTertiary
                  : c.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          if (snooze != null) ...<Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: c.bgWarningSubtle,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.alarm_on, size: 18, color: c.textWarning),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.snoozedUntil(
                        s.time(TimeOfDay.fromDateTime(snooze.when)),
                      ),
                      style: AppTextStyles.bodyMediumRegular.copyWith(
                        color: c.textWarning,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          TaskPropertiesCard(
            strings: s,
            detail: _detail,
            today: today,
            onDate: _openSchedule,
            onDuration: _openTimeReminder,
            onReminder: _openTimeReminder,
            onPriority: _openPriorityLabels,
            onLabels: _openPriorityLabels,
          ),
          const SizedBox(height: 16),
          TaskSubtasksCard(
            strings: s,
            detail: _detail,
            onToggle: (int index) {
              final List<TaskSubtask> next = <TaskSubtask>[
                for (int i = 0; i < _detail.subtasks.length; i++)
                  if (i == index)
                    _detail.subtasks[i].copyWith(
                      done: !_detail.subtasks[i].done,
                    )
                  else
                    _detail.subtasks[i],
              ];
              _save(_detail.copyWith(subtasks: next));
            },
            onOpen: _openSubtasks,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: TaskActionBar(
            strings: s,
            onFocus: _openFocus,
            onCalendar: _openSchedule,
            onDone: _complete,
          ),
        ),
      ),
    );
  }
}
