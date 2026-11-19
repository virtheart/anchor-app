import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/assistant_api.dart';
import 'package:anchor_app/core/auth_api.dart' show ApiException;
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/features/assistant/assistant_data.dart';
import 'package:anchor_app/features/assistant/widgets/assistant_bits.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// H04：Break down（node 2016:3389）。
///
/// 选中一个真实任务后请求 `/app/assistant/breakdown`，把模型给出的步骤
/// 作为子任务追加到该任务；已有子任务会带 id 回传，不会被覆盖或重复创建。
/// 没有任务可拆时允许直接输入标题，确认时先建任务再追加步骤。
class AssistantBreakdownPage extends StatefulWidget {
  const AssistantBreakdownPage({
    super.key,
    required this.strings,
    this.inboxStore,
    this.api,
  });

  final AppStrings strings;
  final InboxStore? inboxStore;
  final AssistantApi? api;

  static const Key addKey = Key('assistant_breakdown_add');
  static const Key fewerKey = Key('assistant_breakdown_fewer');
  static const Key timesKey = Key('assistant_breakdown_times');
  static const Key moreKey = Key('assistant_breakdown_more');
  static const Key taskKey = Key('assistant_breakdown_task');
  static const Key customKey = Key('assistant_breakdown_custom');
  static const Key customSubmitKey = Key('assistant_breakdown_custom_submit');

  static Future<AssistantOutcome?> show(
    BuildContext context, {
    required AppStrings strings,
    InboxStore? inboxStore,
    AssistantApi? api,
  }) => Navigator.of(context).push<AssistantOutcome>(
    MaterialPageRoute<AssistantOutcome>(
      builder: (BuildContext _) => AssistantBreakdownPage(
        strings: strings,
        inboxStore: inboxStore,
        api: api,
      ),
    ),
  );

  @override
  State<AssistantBreakdownPage> createState() => _AssistantBreakdownPageState();
}

class _BreakStep {
  _BreakStep({
    required this.title,
    required this.minutes,
    this.dueKey,
    this.checked = true,
  });

  final String title;
  final int minutes;
  final String? dueKey;
  bool checked;

  _BreakStep copyWith({bool? checked}) => _BreakStep(
    title: title,
    minutes: minutes,
    dueKey: dueKey,
    checked: checked ?? this.checked,
  );
}

class _AssistantBreakdownPageState extends State<AssistantBreakdownPage> {
  final TextEditingController _custom = TextEditingController();

  AssistantApi? _api;
  bool _initialized = false;
  bool _sample = false;
  bool _loading = false;
  bool _applying = false;
  String? _error;
  InboxTask? _task;
  AssistantBreakdownData? _result;
  List<_BreakStep> _steps = const <_BreakStep>[];
  bool _condensed = false;
  bool _showTimes = true;

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final AuthRepository? auth = AuthScope.maybeOf(context);
    _api = widget.api ?? (auth == null ? null : DioAssistantApi(auth));
    final List<InboxTask> tasks =
        widget.inboxStore?.allOpenTasks ?? const <InboxTask>[];
    if (tasks.isNotEmpty) _task = tasks.first;
    if (_api == null) {
      _useSample();
    } else if (_task != null) {
      _load();
    }
  }

  void _useSample() {
    final AppStrings s = widget.strings;
    _sample = true;
    _steps = <_BreakStep>[
      _BreakStep(
        title: s.assistantText('step_table'),
        minutes: 15,
        dueKey: 'due_today',
      ),
      _BreakStep(
        title: s.assistantText('step_cake'),
        minutes: 10,
        dueKey: 'due_thu',
      ),
      _BreakStep(
        title: s.assistantText('step_invite'),
        minutes: 5,
        dueKey: 'due_today',
      ),
      _BreakStep(
        title: s.assistantText('step_gift'),
        minutes: 45,
        dueKey: 'due_fri',
        checked: false,
      ),
      _BreakStep(
        title: s.assistantText('step_diet'),
        minutes: 10,
        dueKey: 'due_thu',
      ),
    ];
  }

  Future<void> _load() async {
    final AssistantApi? api = _api;
    final InboxTask? task = _task;
    if (api == null || task == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final AssistantBreakdownData result = await api.breakdown(
        taskId: task.id,
        description: task.noteKey,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _steps = <_BreakStep>[
          for (final AssistantStepData step in result.steps)
            _BreakStep(title: step.title, minutes: step.minutes),
        ];
        _condensed = false;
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

  Future<void> _loadCustom() async {
    final AssistantApi? api = _api;
    final String title = _custom.text.trim();
    if (api == null || title.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _task = null;
    });
    try {
      final AssistantBreakdownData result = await api.breakdown(title: title);
      if (!mounted) return;
      setState(() {
        _result = result;
        _steps = <_BreakStep>[
          for (final AssistantStepData step in result.steps)
            _BreakStep(title: step.title, minutes: step.minutes),
        ];
        _condensed = false;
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

  List<_BreakStep> get _visible =>
      _condensed ? _steps.take(3).toList() : _steps;

  int get _selectedCount =>
      _visible.where((_BreakStep step) => step.checked).length;

  void _toggle(_BreakStep step) => setState(() => step.checked = !step.checked);

  Future<void> _pickTask() async {
    final InboxStore? store = widget.inboxStore;
    final List<InboxTask> tasks = store?.allOpenTasks ?? const <InboxTask>[];
    if (tasks.isEmpty) return;
    final String? id = await AnchorSheet.show<String>(
      context,
      height: 420,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          children: <Widget>[
            Expanded(
              child: ListView(
                children: <Widget>[
                  for (final InboxTask task in tasks.take(20))
                    CaptureNavRow(
                      icon: Icons.task_alt_rounded,
                      label: widget.strings.inboxTaskTitle(task.titleKey),
                      value: '',
                      showChevron: task.id == _task?.id,
                      onTap: () => Navigator.of(context).pop(task.id),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (!mounted || id == null || id == _task?.id) return;
    setState(() {
      _task = tasks.firstWhere((InboxTask task) => task.id == id);
      _result = null;
      _steps = const <_BreakStep>[];
      _custom.clear();
    });
    await _load();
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
      _condensed = false;
      _showTimes = true;
      if (_sample) {
        _useSample();
      }
    });
    if (!_sample) {
      await (_task == null ? _loadCustom() : _load());
    }
  }

  Future<void> _submit(AppStrings s) async {
    if (_selectedCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.assistantSelectOne),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_applying) return;
    final List<String> titles = <String>[
      for (final _BreakStep step in _visible)
        if (step.checked) step.title,
    ];
    final InboxStore? store = widget.inboxStore;
    if (_sample || store == null) {
      Navigator.of(context).pop(
        AssistantOutcome(AssistantEffect.subtasksAdded, count: titles.length),
      );
      return;
    }

    setState(() => _applying = true);
    try {
      String? taskId = _task?.id;
      if (taskId == null) {
        final String title = _custom.text.trim();
        if (title.isEmpty) {
          setState(() => _applying = false);
          return;
        }
        final InboxTask created = await store.addCaptured(
          title: title,
          priority: InboxPriority.p2,
          scheduledOn: DateTime.now(),
        );
        taskId = created.id;
      }
      await store.appendSubtasks(taskId, titles);
      if (!mounted) return;
      Navigator.of(context).pop(
        AssistantOutcome(AssistantEffect.subtasksAdded, count: titles.length),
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
    final List<_BreakStep> visible = _visible;
    final int totalMinutes = visible.fold<int>(
      0,
      (int sum, _BreakStep step) => sum + step.minutes,
    );
    final String? customTitle = _custom.text.trim().isEmpty
        ? null
        : _custom.text.trim();
    final bool needsInput =
        !_sample && _task == null && _result == null && !_loading;
    final String summary = _sample
        ? s.assistantBreakSummary(visible.length, totalMinutes)
        : (_result?.summary ??
              s.assistantBreakSummary(visible.length, totalMinutes));

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            AssistantTopBar(
              title: s.assistantText('break_title'),
              trailing: AnchorRoundIconButton(
                key: AssistantBreakdownPage.moreKey,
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
                  _taskCard(s, c, customTitle),
                  if (_error != null) ...<Widget>[
                    const SizedBox(height: 12),
                    _errorRow(s, c),
                  ],
                  if (_loading) ...<Widget>[
                    const SizedBox(height: 16),
                    const LinearProgressIndicator(minHeight: 2),
                  ],
                  if (needsInput) ...<Widget>[
                    const SizedBox(height: 14),
                    TextField(
                      key: AssistantBreakdownPage.customKey,
                      controller: _custom,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _loadCustom(),
                      style: AppTextStyles.bodyLargeRegular.copyWith(
                        color: c.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: s.assistantAskHint,
                        hintStyle: AppTextStyles.bodyLargeRegular.copyWith(
                          color: c.textTertiary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AssistantPillButton(
                        key: AssistantBreakdownPage.customSubmitKey,
                        label: s.assistantText('action_break'),
                        icon: Icons.auto_awesome,
                        filled: true,
                        onTap: _loadCustom,
                      ),
                    ),
                  ],
                  if (visible.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const DocketMark(size: 24, radius: 7),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                summary,
                                style: AppTextStyles.bodyMediumRegular.copyWith(
                                  color: c.textSecondary,
                                ),
                              ),
                              if (_result?.source == 'deepseek') ...<Widget>[
                                const SizedBox(height: 8),
                                const AiGeneratedBadge(compact: true),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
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
                          for (int i = 0; i < visible.length; i++) ...<Widget>[
                            if (i > 0)
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: c.borderSubtle,
                              ),
                            _stepRow(visible[i], s, c),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: <Widget>[
                        if (!_condensed && _steps.length > 3)
                          AssistantPillButton(
                            key: AssistantBreakdownPage.fewerKey,
                            label: s.assistantText('fewer_steps'),
                            icon: Icons.auto_awesome,
                            onTap: () => setState(() => _condensed = true),
                          ),
                        AssistantPillButton(
                          key: AssistantBreakdownPage.timesKey,
                          label: s.assistantText(
                            _showTimes ? 'hide_times' : 'add_times',
                          ),
                          icon: Icons.auto_awesome,
                          onTap: () => setState(() => _showTimes = !_showTimes),
                        ),
                      ],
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
                key: AssistantBreakdownPage.addKey,
                label: s.assistantAddSubtasks(_selectedCount),
                icon: Icons.add_rounded,
                onTap: _applying || visible.isEmpty ? _noop : () => _submit(s),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _taskCard(AppStrings s, AppSemanticColors c, String? customTitle) {
    final InboxTask? task = _task;
    final bool pickable =
        !_sample &&
        (widget.inboxStore?.allOpenTasks ?? const <InboxTask>[]).isNotEmpty;
    final String title = task == null
        ? (customTitle ??
              (_sample
                  ? s.assistantText('maya_title')
                  : s.assistantText('action_break_sub')))
        : s.inboxTaskTitle(task.titleKey);
    final String meta = task == null
        ? (_sample
              ? s.assistantText('maya_meta')
              : s.assistantText('action_break_sub'))
        : _taskMeta(s, task);
    return GestureDetector(
      key: AssistantBreakdownPage.taskKey,
      onTap: pickable ? _pickTask : null,
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: c.borderSubtle),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            AssistantCheck(done: false, onTap: _noop, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headingH5.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (pickable)
              Icon(Icons.unfold_more_rounded, size: 18, color: c.textTertiary),
          ],
        ),
      ),
    );
  }

  String _taskMeta(AppStrings s, InboxTask task) {
    final DateTime? day = task.scheduledOn;
    final String? due = day == null ? null : s.calendarDateShort(day);
    final String priority = task.priority.label;
    return <String>[priority, ?due].join(' · ');
  }

  Widget _errorRow(AppStrings s, AppSemanticColors c) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            _error!,
            style: AppTextStyles.bodySmallRegular.copyWith(color: c.textDanger),
          ),
        ),
        TextButton(
          onPressed: _task == null ? _loadCustom : _load,
          child: Text(s.assistantPlanRetry),
        ),
      ],
    );
  }

  void _noop() {}

  Widget _stepRow(_BreakStep step, AppStrings s, AppSemanticColors c) {
    final String? due = step.dueKey == null
        ? null
        : s.assistantText(step.dueKey!);
    final String meta = <String>[
      if (_showTimes) s.focusMinutesShort(step.minutes),
      ?due,
    ].join(' · ');
    return SizedBox(
      height: 56,
      child: Row(
        children: <Widget>[
          AssistantCheck(
            done: step.checked,
            onTap: () => _toggle(step),
            size: 22,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  step.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                if (meta.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 1),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
