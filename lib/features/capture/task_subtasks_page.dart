import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/collaboration_api.dart';
import 'package:anchor_app/features/capture/add_file_sheet.dart';
import 'package:anchor_app/features/capture/file_pick_service.dart';
import 'package:anchor_app/features/capture/schedule_sheet.dart';
import 'package:anchor_app/features/capture/task_activity_page.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/features/capture/widgets/task_action_bar.dart';
import 'package:anchor_app/features/capture/widgets/task_files_card.dart';
import 'package:anchor_app/features/capture/widgets/task_subtasks_card.dart';
import 'package:anchor_app/features/focus/focus_flow_page.dart';
import 'package:anchor_app/features/focus/focus_models.dart';
import 'package:anchor_app/features/today/today_task.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// C08 子任务与文件。
class TaskSubtasksPage extends StatefulWidget {
  const TaskSubtasksPage({
    super.key,
    required this.task,
    required this.store,
    this.now,
    this.api,
  });

  final TodayTask task;
  final TaskDetailStore store;
  final DateTime? now;

  /// 测试注入；真机上从 AuthScope 构造 Dio 实现。
  final CollaborationApi? api;

  static const Key moreKey = Key('task_subtasks_more');
  static const Key moreActivityKey = Key('task_subtasks_more_activity');

  static Future<void> push(
    BuildContext context, {
    required TodayTask task,
    required TaskDetailStore store,
    DateTime? now,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (BuildContext _) =>
          TaskSubtasksPage(task: task, store: store, now: now),
    ),
  );

  @override
  State<TaskSubtasksPage> createState() => _TaskSubtasksPageState();
}

class _TaskSubtasksPageState extends State<TaskSubtasksPage> {
  late TaskDetail _detail = widget.store.detailFor(widget.task);
  CollaborationApi? _api;
  List<TaskAttachmentData> _attachments = const <TaskAttachmentData>[];
  bool _filesLoading = false;
  bool _filesFailed = false;
  bool _uploading = false;
  String? _downloadingId;

  @override
  void initState() {
    super.initState();
    _api = widget.api;
    if (_api != null) {
      unawaited(_loadAttachments());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AuthRepository? auth = AuthScope.maybeOf(context);
    if (_api == null && auth != null) {
      _api = DioCollaborationApi(auth);
      unawaited(_loadAttachments());
    }
  }

  Future<void> _loadAttachments() async {
    final CollaborationApi? api = _api;
    if (api == null) return;
    setState(() {
      _filesLoading = true;
      _filesFailed = false;
    });
    try {
      final List<TaskAttachmentData> items = await api.listAttachments(
        widget.task.id,
      );
      if (!mounted) return;
      setState(() {
        _attachments = items;
        _filesLoading = false;
      });
    } on ApiException {
      if (!mounted) return;
      setState(() {
        _filesLoading = false;
        _filesFailed = true;
      });
    }
  }

  void _save(TaskDetail next) {
    widget.store.save(next);
    setState(() => _detail = next);
  }

  void _complete() {
    widget.store.save(_detail.copyWith(done: true));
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
        durationMinutes: value.durationMinutes,
        reminder: value.reminder,
        remindAtPlace: value.remindAtPlace,
        endDate: value.endDate,
        replaceEndDate: true,
        dailyReminderTime: value.dailyReminderTime,
        clearSpan: value.endDate == null,
        repeat: value.repeat,
      ),
    );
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

  Future<void> _openActivity() async {
    await TaskActivityPage.push(context, task: widget.task);
    if (!mounted) return;
    setState(() => _detail = widget.store.detailFor(widget.task));
  }

  Future<void> _openMore() async {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String? choice = await AnchorSheet.show<String>(
      context,
      height: 180,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          children: <Widget>[
            CaptureNavRow(
              key: TaskSubtasksPage.moreActivityKey,
              icon: Icons.history_rounded,
              label: s.captureActivity,
              value: '',
              onTap: () => Navigator.of(context).pop('activity'),
            ),
            const SizedBox(height: 8),
            Divider(height: 1, thickness: 1, color: c.borderSubtle),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    await _openActivity();
  }

  void _share() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.of(context).captureLinkCopied),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openAddFile() async {
    final AppStrings s = AppStrings.of(context);
    final PickedLocalFile? picked = await AddFileSheet.show(
      context,
      strings: s,
    );
    if (!mounted || picked == null) return;
    final CollaborationApi? api = _api;
    if (api == null) return;
    setState(() => _uploading = true);
    try {
      final TaskAttachmentData uploaded = await api.uploadAttachment(
        taskId: widget.task.id,
        name: picked.name,
        bytes: picked.bytes,
      );
      if (!mounted) return;
      setState(() {
        _attachments = <TaskAttachmentData>[uploaded, ..._attachments];
        _uploading = false;
        _filesFailed = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(error.detail ?? s.captureAttachmentFailed),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  Future<void> _deleteFile(TaskAttachmentData file) async {
    final AppStrings s = AppStrings.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(s.captureAttachmentDeleteConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.cancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.captureDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final CollaborationApi? api = _api;
    if (api == null) return;
    try {
      await api.deleteAttachment(file.id);
      if (!mounted) return;
      setState(() {
        _attachments = _attachments
            .where((TaskAttachmentData item) => item.id != file.id)
            .toList(growable: false);
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.detail ?? s.networkErrorTitle),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openFile(TaskAttachmentData file) async {
    final CollaborationApi? api = _api;
    if (api == null || _downloadingId != null) return;
    final AppStrings s = AppStrings.of(context);
    setState(() => _downloadingId = file.id);
    try {
      final List<int> bytes = await api.downloadAttachment(file);
      final Directory dir = await getTemporaryDirectory();
      final File local = File('${dir.path}/${file.id}_${file.name}');
      await local.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      setState(() => _downloadingId = null);
      final Size size = MediaQuery.sizeOf(context);
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[
            XFile(local.path, mimeType: file.contentType, name: file.name),
          ],
          sharePositionOrigin: Rect.fromCenter(
            center: Offset(size.width / 2, size.height / 2),
            width: 1,
            height: 1,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _downloadingId = null);
      final String? detail = error is ApiException ? error.detail : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(detail ?? s.captureAttachmentDownloading),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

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
            title: s.taskTitle(_detail.titleKey),
            trailing: <Widget>[
              AnchorRoundIconButton(
                icon: Icons.ios_share_rounded,
                label: s.captureShare,
                size: 48,
                onTap: _share,
              ),
              AnchorRoundIconButton(
                key: TaskSubtasksPage.moreKey,
                icon: Icons.more_horiz_rounded,
                label: s.captureMore,
                size: 48,
                onTap: _openMore,
              ),
            ],
          ),
          const SizedBox(height: 12),
          TaskSubtasksFullCard(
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
            onAcceptSuggestion: (int index) {
              final List<TaskSubtask> suggestions = <TaskSubtask>[
                ..._detail.suggestions,
              ];
              final TaskSubtask accepted = suggestions.removeAt(index);
              _save(
                _detail.copyWith(
                  suggestions: suggestions,
                  subtasks: <TaskSubtask>[..._detail.subtasks, accepted],
                ),
              );
            },
            onAddSubtask: (String title) => _save(
              _detail.copyWith(
                subtasks: <TaskSubtask>[
                  ..._detail.subtasks,
                  TaskSubtask(key: title),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          TaskFilesCard(
            strings: s,
            files: _attachments,
            loading: _filesLoading,
            failed: _filesFailed,
            uploading: _uploading,
            onOpen: _openFile,
            onAdd: _openAddFile,
            onDelete: _deleteFile,
            onRetry: _loadAttachments,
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
