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
import 'package:anchor_app/core/desktop_layout.dart';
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
    this.focusReason,
    this.onChanged,
    this.onSkip,
  });

  final TodayTask task;
  final TaskDetailStore store;
  final TaskDetail? initialDetail;

  /// 当前焦点的 AI 入选理由；首页卡片上会被截断，详情页展示全文。
  final String? focusReason;

  /// 真实任务仓接入时，每次保存都把完整详情回写为 PATCH。
  final ValueChanged<TaskDetail>? onChanged;

  /// 重复任务「跳过本次」：由调用方写入后端并刷新下一次 occurrence。
  final Future<void> Function()? onSkip;

  /// 测试注入「今天」。
  final DateTime? now;

  static const Key moreKey = Key('task_detail_more');
  static const Key shareKey = Key('task_detail_share');
  static const Key checkboxKey = Key('task_detail_checkbox');
  static const Key titleKey = Key('task_detail_title');
  static const Key titleFieldKey = Key('task_detail_title_field');
  static const Key descriptionKey = Key('task_detail_description');
  static const Key descriptionFieldKey = Key('task_detail_description_field');
  static const Key descriptionSaveKey = Key('task_detail_description_save');
  static const Key moreSubtasksKey = Key('task_more_subtasks');
  static const Key moreActivityKey = Key('task_more_activity');
  static const Key moreSkipKey = Key('task_more_skip');
  static const Key focusReasonKey = Key('task_detail_focus_reason');

  static Future<void> push(
    BuildContext context, {
    required TodayTask task,
    required TaskDetailStore store,
    DateTime? now,
    TaskDetail? initialDetail,
    String? focusReason,
    ValueChanged<TaskDetail>? onChanged,
    Future<void> Function()? onSkip,
  }) {
    Widget build() => TaskDetailPage(
      task: task,
      store: store,
      now: now,
      initialDetail: initialDetail,
      focusReason: focusReason,
      onChanged: onChanged,
      onSkip: onSkip,
    );
    // 桌面壳层里显示到右侧详情栏，列表不被整页覆盖。
    final DesktopDetailController? host = DesktopDetailHost.maybeOf(context);
    if (host != null) return host.show(build());
    return Navigator.of(
      context,
    ).push<void>(MaterialPageRoute<void>(builder: (BuildContext _) => build()));
  }

  @override
  State<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends State<TaskDetailPage> {
  late TaskDetail _detail;

  /// 标题就地编辑：点标题变成输入框，回车或失焦保存。
  bool _editingTitle = false;
  final TextEditingController _titleController = TextEditingController();
  final FocusNode _titleFocus = FocusNode();

  /// 描述抽屉的 controller 由页面持有：关闭动画期间还会重建。
  final TextEditingController _descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _detail = widget.initialDetail ?? widget.store.detailFor(widget.task);
    if (widget.initialDetail != null) widget.store.save(_detail);
    _titleFocus.addListener(() {
      if (!_titleFocus.hasFocus && _editingTitle) _commitTitle();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _titleFocus.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _save(TaskDetail next) {
    widget.store.save(next);
    setState(() => _detail = next);
    widget.onChanged?.call(next);
  }

  void _startTitleEdit() {
    final AppStrings s = AppStrings.of(context);
    _titleController.text = s.taskTitle(_detail.titleKey);
    _titleController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _titleController.text.length,
    );
    setState(() => _editingTitle = true);
    _titleFocus.requestFocus();
  }

  void _commitTitle() {
    if (!_editingTitle) return;
    final AppStrings s = AppStrings.of(context);
    final String value = _titleController.text.trim();
    setState(() => _editingTitle = false);
    if (value.isEmpty) {
      _toast(s.taskDetailTitleEmpty);
      return;
    }
    if (value == s.taskTitle(_detail.titleKey)) return;
    _save(_detail.copyWith(titleKey: value));
  }

  Future<void> _openDescriptionEditor() async {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String current = _detail.descriptionKey.isEmpty
        ? ''
        : s.taskDetailText(_detail.descriptionKey);
    final TextEditingController controller = _descriptionController
      ..text = current;
    final String? result = await AnchorSheet.showAdaptive<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (BuildContext sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              s.taskDetailDescriptionTitle,
              style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: 12),
            TextField(
              key: TaskDetailPage.descriptionFieldKey,
              controller: controller,
              autofocus: true,
              maxLines: 6,
              minLines: 4,
              maxLength: 2000,
              textInputAction: TextInputAction.newline,
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: c.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: s.taskDetailAddDescription,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: Text(s.cancelLabel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: TaskDetailPage.descriptionSaveKey,
                    onPressed: () =>
                        Navigator.of(sheetContext).pop(controller.text.trim()),
                    child: Text(s.saveLabel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (result == null || !mounted) return;
    if (result == current) return;
    _save(_detail.copyWith(descriptionKey: result));
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  void _toggleDone() => _save(_detail.copyWith(done: !_detail.done));

  void _complete() {
    _save(_detail.copyWith(done: true));
    _leave();
  }

  /// 整页 push 时返回上一页；在桌面详情栏里则关闭详情栏。
  void _leave() {
    final DesktopDetailController? host = DesktopDetailHost.maybeOf(context);
    if (host != null) {
      host.close();
      return;
    }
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
        endDate: _detail.endDate,
        dailyReminderTime: _detail.dailyReminderTime,
        repeat: _detail.repeat,
      ),
    );
    if (!mounted || value == null) return;
    _save(
      _detail.copyWith(
        date: value.date,
        replaceDate: true,
        time: value.time,
        replaceTime: true,
        durationMinutes: value.durationMinutes,
        reminder: value.reminder,
        endDate: value.endDate,
        replaceEndDate: true,
        dailyReminderTime: value.dailyReminderTime,
        replaceDailyReminderTime: true,
        clearSpan: value.endDate == null,
        repeat: value.repeat,
      ),
    );
  }

  Future<void> _openTimeReminder() async {
    if (_detail.date == null || _detail.endDate != null) {
      await _openSchedule();
      return;
    }
    final TimeReminderValue? value = await TimeReminderSheet.show(
      context,
      strings: AppStrings.of(context),
      time: _detail.time ?? const TimeOfDay(hour: 9, minute: 0),
      durationMinutes: _detail.durationMinutes,
      reminder: _detail.reminder,
      date: _detail.date,
      now: widget.now,
    );
    if (!mounted || value == null) return;
    _save(
      _detail.copyWith(
        time: value.time,
        durationMinutes: value.durationMinutes,
        reminder: value.reminder,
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

  void _toggleHighlight() {
    _save(_detail.copyWith(isHighlighted: !_detail.isHighlighted));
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
      highlighted: _detail.isHighlighted,
      timeLabel: _detail.time == null ? '' : s.time(_detail.time!),
      projectLabel: s.projectName(widget.task.projectLabel),
      priority: _detail.priority == TaskPriority.p4
          ? null
          : _detail.priority.index + 1,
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
        if (mounted) _leave();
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
                    color: _detail.isHighlighted
                        ? c.highlightMarker
                        : Colors.transparent,
                    child: _editingTitle
                        ? TextField(
                            key: TaskDetailPage.titleFieldKey,
                            controller: _titleController,
                            focusNode: _titleFocus,
                            autofocus: true,
                            maxLines: null,
                            maxLength: 500,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _commitTitle(),
                            style: AppTextStyles.headingH2.copyWith(
                              color: _detail.isHighlighted
                                  ? c.highlightOnMarker
                                  : c.textPrimary,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              counterText: '',
                              hintText: s.taskDetailTitleHint,
                              contentPadding: EdgeInsets.zero,
                              border: UnderlineInputBorder(
                                borderSide: BorderSide(
                                  color: c.textPrimary.withValues(alpha: 0.3),
                                ),
                              ),
                            ),
                          )
                        : GestureDetector(
                            key: TaskDetailPage.titleKey,
                            behavior: HitTestBehavior.opaque,
                            onTap: _startTitleEdit,
                            child: Text(
                              title,
                              style: AppTextStyles.headingH2.copyWith(
                                color: _detail.isHighlighted
                                    ? c.highlightOnMarker
                                    : c.textPrimary,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _openDescriptionEditor,
            child: Text(
              _detail.descriptionKey.isEmpty
                  ? s.taskDetailAddDescription
                  : s.taskDetailText(_detail.descriptionKey),
              key: TaskDetailPage.descriptionKey,
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: _detail.descriptionKey.isEmpty
                    ? c.textTertiary
                    : c.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (widget.focusReason?.trim().isNotEmpty ?? false) ...<Widget>[
            Container(
              key: TaskDetailPage.focusReasonKey,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: c.accentSkySubtle,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.auto_awesome_outlined,
                    size: 18,
                    color: c.accentSky,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          s.taskDetailFocusReason,
                          style: AppTextStyles.captionRegular.copyWith(
                            color: c.textTertiary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.focusReason!.trim(),
                          style: AppTextStyles.bodyMediumRegular.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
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
            onHighlight: _toggleHighlight,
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
