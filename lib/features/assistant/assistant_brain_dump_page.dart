import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/assistant/assistant_data.dart';
import 'package:anchor_app/features/assistant/widgets/assistant_bits.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// H05：Brain dump（node 2016:3496）。
///
/// 输入区是可编辑的多行框，字符数实时更新；识别出的五行默认全选，
/// 顶部「Select all」可整组取消。确认写入时逐条落进 InboxStore，
/// 与 C01 记录卡走同一条 `addCaptured` 路径。
class AssistantBrainDumpPage extends StatefulWidget {
  const AssistantBrainDumpPage({
    super.key,
    required this.strings,
    this.inboxStore,
  });

  final AppStrings strings;
  final InboxStore? inboxStore;

  static const Key noteKey = Key('assistant_dump_note');
  static const Key selectAllKey = Key('assistant_dump_select_all');
  static const Key addKey = Key('assistant_dump_add');
  static const Key moreKey = Key('assistant_dump_more');

  static Future<AssistantOutcome?> show(
    BuildContext context, {
    required AppStrings strings,
    InboxStore? inboxStore,
  }) => Navigator.of(context).push<AssistantOutcome>(
    MaterialPageRoute<AssistantOutcome>(
      builder: (BuildContext _) =>
          AssistantBrainDumpPage(strings: strings, inboxStore: inboxStore),
    ),
  );

  @override
  State<AssistantBrainDumpPage> createState() => _AssistantBrainDumpPageState();
}

class _AssistantBrainDumpPageState extends State<AssistantBrainDumpPage> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.strings.assistantText('brain_sample'),
  );

  final Set<String> _selected = <String>{
    for (final AssistantDumpTask task in assistantDumpSample) task.id,
  };

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<AssistantDumpTask> get _tasks => _controller.text.trim().isEmpty
      ? const <AssistantDumpTask>[]
      : assistantDumpSample;

  void _toggleTask(AssistantDumpTask task) => setState(() {
    if (!_selected.remove(task.id)) _selected.add(task.id);
  });

  void _toggleAll() {
    final List<AssistantDumpTask> tasks = _tasks;
    setState(() {
      if (_selected.length >= tasks.length) {
        _selected.clear();
      } else {
        _selected
          ..clear()
          ..addAll(tasks.map((AssistantDumpTask task) => task.id));
      }
    });
  }

  Future<void> _openMore() async {
    final AppStrings s = widget.strings;
    final bool? reset = await AnchorSheet.show<bool>(
      context,
      height: 192,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          children: <Widget>[
            CaptureNavRow(
              icon: Icons.refresh_rounded,
              label: s.assistantStartOver,
              value: '',
              showChevron: false,
              onTap: () => Navigator.of(context).pop(true),
            ),
            CaptureNavRow(
              icon: Icons.close_rounded,
              label: s.cancelLabel,
              value: '',
              showChevron: false,
              onTap: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
    if (!mounted || reset != true) return;
    setState(() {
      _controller.text = s.assistantText('brain_sample');
      _selected
        ..clear()
        ..addAll(assistantDumpSample.map((AssistantDumpTask task) => task.id));
    });
  }

  void _voice() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(widget.strings.assistantVoiceSoon),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _submit(AppStrings s) {
    if (_selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.assistantSelectOne),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final List<AssistantDumpTask> selected = <AssistantDumpTask>[
      for (final AssistantDumpTask task in _tasks)
        if (_selected.contains(task.id)) task,
    ];
    for (final AssistantDumpTask task in selected) {
      widget.inboxStore?.addCaptured(
        title: s.assistantText(task.titleKey),
        dueLabel: s.assistantText(task.dueKey),
        priority: task.dueStrong ? InboxPriority.p2 : InboxPriority.p3,
      );
    }
    Navigator.of(
      context,
    ).pop(AssistantOutcome(AssistantEffect.inboxAdded, count: selected.length));
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<AssistantDumpTask> tasks = _tasks;
    final int count = tasks.length;

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            AssistantTopBar(
              title: s.assistantText('brain_title'),
              trailing: AnchorRoundIconButton(
                key: AssistantBrainDumpPage.moreKey,
                icon: Icons.more_horiz_rounded,
                label: s.captureMore,
                size: 40,
                iconSize: 20,
                onTap: _openMore,
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: c.bgSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Column(
                      children: <Widget>[
                        TextField(
                          key: AssistantBrainDumpPage.noteKey,
                          controller: _controller,
                          minLines: 4,
                          maxLines: 8,
                          onChanged: (_) => setState(() {}),
                          style: AppTextStyles.bodyLargeRegular.copyWith(
                            color: c.textPrimary,
                          ),
                          cursorColor: c.textPrimary,
                          decoration: InputDecoration.collapsed(
                            hintText: s.assistantText('brain_title'),
                            hintStyle: AppTextStyles.bodyLargeRegular.copyWith(
                              color: c.textTertiary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                s.assistantCharacters(_controller.text.length),
                                style: AppTextStyles.bodySmallRegular.copyWith(
                                  color: c.textTertiary,
                                ),
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: s.assistantMicLabel,
                              child: GestureDetector(
                                onTap: _voice,
                                child: Icon(
                                  Icons.mic_none_rounded,
                                  size: 18,
                                  color: c.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 24,
                    child: Row(
                      children: <Widget>[
                        const DocketMark(size: 20, radius: 6),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.assistantFoundTasks(count),
                            style: AppTextStyles.headingH5.copyWith(
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        GestureDetector(
                          key: AssistantBrainDumpPage.selectAllKey,
                          onTap: tasks.isEmpty ? null : _toggleAll,
                          child: Text(
                            s.assistantSelectAll,
                            style: AppTextStyles.bodySmallMedium.copyWith(
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (tasks.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 16),
                    Container(
                      decoration: BoxDecoration(
                        color: c.bgSurface,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        border: Border.all(color: c.borderSubtle),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: <Widget>[
                          for (int i = 0; i < tasks.length; i++) ...<Widget>[
                            if (i > 0)
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: c.borderSubtle,
                              ),
                            _taskRow(tasks[i], s, c),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                MediaQuery.paddingOf(context).bottom + 12,
              ),
              child: AnchorActionButton(
                key: AssistantBrainDumpPage.addKey,
                label: s.assistantAddTasksInbox(_selected.length),
                icon: Icons.cloud_upload_outlined,
                onTap: () => _submit(s),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _taskRow(AssistantDumpTask task, AppStrings s, AppSemanticColors c) {
    final Color dueColor = task.dueStrong ? c.textDanger : c.textSecondary;
    return SizedBox(
      height: 60,
      child: Row(
        children: <Widget>[
          AssistantCheck(
            done: _selected.contains(task.id),
            onTap: () => _toggleTask(task),
            size: 22,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  s.assistantText(task.titleKey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: c.bgSubtle,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Text(
                        s.assistantText(task.projectKey),
                        style: AppTextStyles.bodySmallMedium.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '·',
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: c.textTertiary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.assistantText(task.dueKey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmallRegular.copyWith(
                          color: dueColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
