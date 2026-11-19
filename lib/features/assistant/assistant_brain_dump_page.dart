import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/assistant_api.dart';
import 'package:anchor_app/core/auth_api.dart' show ApiException;
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/task_api.dart' show parseClockTime;
import 'package:anchor_app/features/assistant/assistant_data.dart';
import 'package:anchor_app/features/assistant/widgets/assistant_bits.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// H05：Brain dump（node 2016:3496）。
///
/// 输入随手记后请求 `/app/assistant/brain-dump`，模型把整段文字拆成任务；
/// 确认写入时逐条调用 `InboxStore.addCaptured`，与 C01 记录卡走同一条落库路径。
class AssistantBrainDumpPage extends StatefulWidget {
  const AssistantBrainDumpPage({
    super.key,
    required this.strings,
    this.inboxStore,
    this.api,
  });

  final AppStrings strings;
  final InboxStore? inboxStore;
  final AssistantApi? api;

  static const Key noteKey = Key('assistant_dump_note');
  static const Key selectAllKey = Key('assistant_dump_select_all');
  static const Key addKey = Key('assistant_dump_add');
  static const Key moreKey = Key('assistant_dump_more');

  static Future<AssistantOutcome?> show(
    BuildContext context, {
    required AppStrings strings,
    InboxStore? inboxStore,
    AssistantApi? api,
  }) => Navigator.of(context).push<AssistantOutcome>(
    MaterialPageRoute<AssistantOutcome>(
      builder: (BuildContext _) => AssistantBrainDumpPage(
        strings: strings,
        inboxStore: inboxStore,
        api: api,
      ),
    ),
  );

  @override
  State<AssistantBrainDumpPage> createState() => _AssistantBrainDumpPageState();
}

class _DumpItem {
  _DumpItem({
    required this.id,
    required this.title,
    this.projectName,
    this.dueLabel,
    this.dueStrong = false,
    this.scheduledOn,
    this.scheduledTime,
    this.priority = 4,
    this.projectId,
  });

  final String id;
  final String title;
  final String? projectName;
  final String? dueLabel;
  final bool dueStrong;
  final DateTime? scheduledOn;
  final String? scheduledTime;
  final int priority;
  final String? projectId;
}

class _AssistantBrainDumpPageState extends State<AssistantBrainDumpPage> {
  final TextEditingController _controller = TextEditingController();

  AssistantApi? _api;
  bool _initialized = false;
  bool _sample = false;
  bool _loading = false;
  bool _applying = false;
  String? _error;
  String _recognizedText = '';
  String _source = '';
  Timer? _debounce;
  List<_DumpItem> _items = const <_DumpItem>[];
  final Set<String> _selected = <String>{};

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final AuthRepository? auth = AuthScope.maybeOf(context);
    _api = widget.api ?? (auth == null ? null : DioAssistantApi(auth));
    if (_api == null) {
      _sample = true;
      _controller.text = widget.strings.assistantText('brain_sample');
      _items = _sampleItems(widget.strings);
      _selected
        ..clear()
        ..addAll(_items.map((_DumpItem item) => item.id));
    }
  }

  List<_DumpItem> _sampleItems(AppStrings s) => <_DumpItem>[
    for (final AssistantDumpTask task in assistantDumpSample)
      _DumpItem(
        id: task.id,
        title: s.assistantText(task.titleKey),
        projectName: s.assistantText(task.projectKey),
        dueLabel: s.assistantText(task.dueKey),
        dueStrong: task.dueStrong,
      ),
  ];

  void _onChanged(String text) {
    if (_sample) {
      setState(() {});
      return;
    }
    setState(() {});
    _debounce?.cancel();
    final String trimmed = text.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _items = const <_DumpItem>[];
        _selected.clear();
        _error = null;
        _recognizedText = '';
        _source = '';
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 900), () {
      if (mounted && _controller.text.trim() != _recognizedText) _recognize();
    });
  }

  Future<void> _recognize() async {
    final AssistantApi? api = _api;
    final String text = _controller.text.trim();
    if (api == null || text.isEmpty || _loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final AssistantBrainDumpData result = await api.brainDump(text);
      if (!mounted) return;
      final List<_DumpItem> items = <_DumpItem>[
        for (int i = 0; i < result.tasks.length; i++)
          _dumpItem(result.tasks[i], i),
      ];
      setState(() {
        _items = items;
        _recognizedText = text;
        _source = result.source;
        _selected
          ..clear()
          ..addAll(items.map((_DumpItem item) => item.id));
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiException
            ? (error.detail ?? widget.strings.assistantPlanFailed)
            : widget.strings.assistantPlanFailed;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  _DumpItem _dumpItem(AssistantDumpTaskData task, int index) {
    final AppStrings s = widget.strings;
    final DateTime? day = task.scheduledOn;
    final String? due = day == null
        ? null
        : (day.year == DateTime.now().year &&
                  day.month == DateTime.now().month &&
                  day.day == DateTime.now().day
              ? s.assistantText('due_today')
              : s.calendarDateShort(day));
    final String? projectName = task.projectId == null
        ? null
        : widget.inboxStore?.projectById(task.projectId!)?.name;
    return _DumpItem(
      id: 'task-$index',
      title: task.title,
      projectName: projectName,
      dueLabel: due,
      dueStrong:
          task.priority <= 2 && day != null && day.isBefore(DateTime.now()),
      scheduledOn: task.scheduledOn,
      scheduledTime: task.scheduledTime,
      priority: task.priority,
      projectId: task.projectId,
    );
  }

  void _toggleTask(_DumpItem task) => setState(() {
    if (!_selected.remove(task.id)) _selected.add(task.id);
  });

  void _toggleAll() {
    setState(() {
      if (_selected.length >= _items.length) {
        _selected.clear();
      } else {
        _selected
          ..clear()
          ..addAll(_items.map((_DumpItem item) => item.id));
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
    _debounce?.cancel();
    setState(() {
      if (_sample) {
        _controller.text = s.assistantText('brain_sample');
        _items = _sampleItems(s);
        _selected
          ..clear()
          ..addAll(_items.map((_DumpItem item) => item.id));
      } else {
        _controller.clear();
        _items = const <_DumpItem>[];
        _selected.clear();
        _recognizedText = '';
        _source = '';
        _error = null;
      }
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

  Future<void> _submit(AppStrings s) async {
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
    final List<_DumpItem> selected = <_DumpItem>[
      for (final _DumpItem item in _items)
        if (_selected.contains(item.id)) item,
    ];
    final InboxStore? store = widget.inboxStore;
    if (store == null || _sample) {
      for (final _DumpItem item in selected) {
        store?.addCaptured(
          title: item.title,
          dueLabel: item.dueLabel,
          priority: item.dueStrong ? InboxPriority.p2 : InboxPriority.p3,
        );
      }
      Navigator.of(context).pop(
        AssistantOutcome(AssistantEffect.inboxAdded, count: selected.length),
      );
      return;
    }

    setState(() => _applying = true);
    try {
      for (final _DumpItem item in selected) {
        await store.addCaptured(
          title: item.title,
          scheduledOn: item.scheduledOn,
          scheduledTime: parseClockTime(item.scheduledTime),
          priority: switch (item.priority) {
            1 => InboxPriority.p1,
            2 => InboxPriority.p2,
            3 => InboxPriority.p3,
            _ => InboxPriority.p4,
          },
          projectId: item.projectId,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(
        AssistantOutcome(AssistantEffect.inboxAdded, count: selected.length),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _applying = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException
                ? (error.detail ?? s.assistantPlanFailed)
                : s.assistantPlanFailed,
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);
    final int count = _items.length;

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
                          onChanged: _onChanged,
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
                            if (!_sample && _controller.text.trim().isNotEmpty)
                              GestureDetector(
                                onTap: _recognize,
                                behavior: HitTestBehavior.opaque,
                                child: Icon(
                                  Icons.auto_awesome,
                                  size: 18,
                                  color: c.textPrimary,
                                ),
                              ),
                            const SizedBox(width: 16),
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
                  if (_loading) ...<Widget>[
                    const SizedBox(height: 14),
                    const LinearProgressIndicator(minHeight: 2),
                  ],
                  if (_error != null) ...<Widget>[
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            _error!,
                            style: AppTextStyles.bodySmallRegular.copyWith(
                              color: c.textDanger,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _recognize,
                          child: Text(s.assistantPlanRetry),
                        ),
                      ],
                    ),
                  ],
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
                          onTap: _items.isEmpty ? null : _toggleAll,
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
                  if (!_sample &&
                      _source == 'deepseek' &&
                      _items.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 8),
                    const Padding(
                      padding: EdgeInsets.only(left: 30),
                      child: AiGeneratedBadge(compact: true),
                    ),
                  ],
                  if (_items.isNotEmpty) ...<Widget>[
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
                          for (int i = 0; i < _items.length; i++) ...<Widget>[
                            if (i > 0)
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: c.borderSubtle,
                              ),
                            _taskRow(_items[i], s, c),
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
                onTap: _applying || _items.isEmpty ? _noop : () => _submit(s),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _noop() {}

  Widget _taskRow(_DumpItem task, AppStrings s, AppSemanticColors c) {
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
                  task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Row(
                  children: <Widget>[
                    if (task.projectName != null) ...<Widget>[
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
                          task.projectName!,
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
                    ],
                    Expanded(
                      child: Text(
                        task.dueLabel ?? s.inboxSomeday,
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
