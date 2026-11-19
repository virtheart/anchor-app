import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/assistant_api.dart';
import 'package:anchor_app/core/auth_api.dart' show ApiException;
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/features/assistant/assistant_data.dart';
import 'package:anchor_app/features/assistant/widgets/assistant_bits.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// H02 生成中 + H03 计划提案（node 2015:3416 / 2015:3489）。
///
/// 两页共用一个路由：进入时请求 `/app/assistant/plan`，同时按设计稿的
/// 四步检查逐条点亮；结果回来后淡出到真实时间线。接受计划时把当前保留的
/// 块交给 Today；用户按返回则什么都不改，与 H01 副标题承诺一致。
class AssistantPlanFlowPage extends StatefulWidget {
  const AssistantPlanFlowPage({
    super.key,
    required this.strings,
    required this.day,
    this.api,
  });

  final AppStrings strings;

  /// 要规划的那一天；Today 传当前日期，测试传固定日期。
  final DateTime day;

  /// 测试注入；真机上从 AuthScope 构造 Dio 实现。
  final AssistantApi? api;

  static const Key cancelKey = Key('assistant_plan_cancel');
  static const Key acceptKey = Key('assistant_plan_accept');
  static const Key editKey = Key('assistant_plan_edit');
  static const Key undoKey = Key('assistant_plan_undo');
  static const Key retryKey = Key('assistant_plan_retry');

  static Future<AssistantOutcome?> show(
    BuildContext context, {
    required AppStrings strings,
    required DateTime day,
    AssistantApi? api,
  }) => Navigator.of(context).push<AssistantOutcome>(
    MaterialPageRoute<AssistantOutcome>(
      builder: (BuildContext _) =>
          AssistantPlanFlowPage(strings: strings, day: day, api: api),
    ),
  );

  @override
  State<AssistantPlanFlowPage> createState() => _AssistantPlanFlowPageState();
}

enum _PlanPhase { generating, proposal }

class _AssistantPlanFlowPageState extends State<AssistantPlanFlowPage> {
  _PlanPhase _phase = _PlanPhase.generating;

  /// 已完成步骤数：<= 2 时第 3 步转圈，3 时第 4 步转圈。
  int _progress = 0;
  Timer? _ticker;

  AssistantApi? _api;
  bool _requested = false;
  AssistantPlanData? _plan;
  List<AssistantPlanBlockData> _blocks = const <AssistantPlanBlockData>[];
  String? _error;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _startTicker();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_requested) return;
    _requested = true;
    final AuthRepository? auth = AuthScope.maybeOf(context);
    _api = widget.api ?? (auth == null ? null : DioAssistantApi(auth));
    unawaited(_load());
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 450), (Timer timer) {
      if (!mounted) return;
      if (_progress >= 3) {
        timer.cancel();
        _revealIfReady();
        return;
      }
      setState(() => _progress += 1);
    });
  }

  void _revealIfReady() {
    if (_plan != null && _phase == _PlanPhase.generating && _progress >= 3) {
      setState(() => _phase = _PlanPhase.proposal);
    }
  }

  Future<void> _load() async {
    final AssistantApi? api = _api;
    if (api == null) {
      _error = widget.strings.assistantPlanFailed;
      return;
    }
    _error = null;
    try {
      final AssistantPlanData plan = await api.planFor(widget.day);
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _blocks = plan.blocks;
      });
      _revealIfReady();
    } catch (error) {
      if (!mounted) return;
      _ticker?.cancel();
      setState(() {
        _error = error is ApiException
            ? (error.detail ?? widget.strings.assistantPlanFailed)
            : widget.strings.assistantPlanFailed;
      });
    }
  }

  void _retry() {
    setState(() {
      _progress = 0;
      _error = null;
    });
    _startTicker();
    unawaited(_load());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _cancel() => Navigator.of(context).pop();

  void _accept(AppStrings s) {
    final AssistantPlanData? plan = _plan;
    if (plan == null) return;
    final List<AssistantPlanBlockData> taskBlocks = <AssistantPlanBlockData>[
      for (final AssistantPlanBlockData block in _blocks)
        if (block.taskId != null) block,
    ];
    Navigator.of(context).pop(
      AssistantOutcome(
        AssistantEffect.planAccepted,
        count: taskBlocks.length,
        titles: <String>[for (final block in taskBlocks) block.title],
        plan: plan.withBlocks(_blocks),
      ),
    );
  }

  void _undo() => setState(() {
    _blocks = _plan?.blocks ?? const <AssistantPlanBlockData>[];
    _editing = false;
  });

  void _showClock() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _plan?.summary ?? widget.strings.assistantText('plan_summary'),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            AssistantTopBar(
              title: s.assistantText('action_plan'),
              trailing: AnchorRoundIconButton(
                icon: Icons.schedule_rounded,
                label: s.focusToday,
                size: 40,
                iconSize: 20,
                onTap: _showClock,
              ),
            ),
            Expanded(
              child: _phase == _PlanPhase.generating
                  ? _generating(s, c)
                  : _proposal(s, c),
            ),
            if (_phase == _PlanPhase.generating)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  MediaQuery.paddingOf(context).bottom + 12,
                ),
                child: AnchorActionButton(
                  key: AssistantPlanFlowPage.cancelKey,
                  label: s.cancelLabel,
                  outlined: true,
                  onTap: _cancel,
                ),
              )
            else if (_blocks.isEmpty)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  MediaQuery.paddingOf(context).bottom + 12,
                ),
                child: AnchorActionButton(
                  label: s.done,
                  outlined: true,
                  onTap: _cancel,
                ),
              )
            else
              _bottomBar(s, c),
          ],
        ),
      ),
    );
  }

  // ── H02 ───────────────────────────────────────────────────────────────────
  Widget _generating(AppStrings s, AppSemanticColors c) {
    if (_error != null) return _errorState(s, c);

    const List<String> steps = <String>[
      'step_calendar',
      'step_tasks',
      'step_focus',
      'step_place',
    ];
    const List<double> skeletonWidths = <double>[0.72, 0.94, 0.6, 0.85, 0.68];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      children: <Widget>[
        Row(
          children: <Widget>[
            const DocketMark(size: 40, radius: 12),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    s.assistantPlanningDay(widget.day),
                    style: AppTextStyles.headingH3.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  Text(
                    s.assistantText('about_seconds'),
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: c.borderSubtle),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          child: Column(
            children: <Widget>[
              for (int i = 0; i < steps.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: 14),
                _checkRow(
                  c,
                  label: s.assistantText(steps[i]),
                  state: i < _progress
                      ? _StepState.done
                      : (i == _progress
                            ? _StepState.loading
                            : _StepState.pending),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        Container(
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: c.borderSubtle),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                s.assistantText('draft_plan'),
                style: AppTextStyles.bodyMediumRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              for (int i = 0; i < skeletonWidths.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Container(
                      width: 44,
                      height: 12,
                      decoration: BoxDecoration(
                        color: c.bgSubtle,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: skeletonWidths[i],
                          child: Container(
                            height: 36,
                            decoration: BoxDecoration(
                              color: c.bgSubtle,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _errorState(AppStrings s, AppSemanticColors c) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      children: <Widget>[
        Row(
          children: <Widget>[
            const DocketMark(size: 40, radius: 12),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                s.assistantPlanningDay(widget.day),
                style: AppTextStyles.headingH3.copyWith(color: c.textPrimary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: c.borderSubtle),
          ),
          child: Column(
            children: <Widget>[
              Icon(Icons.cloud_off_rounded, size: 32, color: c.textTertiary),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMediumRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              AnchorActionButton(
                key: AssistantPlanFlowPage.retryKey,
                label: s.assistantPlanRetry,
                outlined: true,
                onTap: _retry,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _checkRow(
    AppSemanticColors c, {
    required String label,
    required _StepState state,
  }) {
    final bool pending = state == _StepState.pending;
    return SizedBox(
      height: 22,
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 22,
            height: 22,
            child: switch (state) {
              _StepState.done => Container(
                decoration: BoxDecoration(
                  color: c.bgPrimary,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: c.textOnPrimary,
                ),
              ),
              _StepState.loading => Padding(
                padding: const EdgeInsets.all(2),
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: c.textPrimary,
                  backgroundColor: c.borderSubtle,
                ),
              ),
              _StepState.pending => Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: c.borderDefault, width: 1.5),
                ),
              ),
            },
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: pending ? c.textTertiary : c.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── H03 ───────────────────────────────────────────────────────────────────
  Widget _proposal(AppStrings s, AppSemanticColors c) {
    final AssistantPlanData? plan = _plan;
    if (plan == null) return const SizedBox.shrink();

    final int kept = _blocks
        .where((AssistantPlanBlockData b) => b.taskId != null)
        .length;
    final int focusBlocks = _blocks
        .where((AssistantPlanBlockData b) => b.kind == 'focus')
        .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      children: <Widget>[
        Container(
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: c.borderSubtle),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const DocketMark(size: 22, radius: 7),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.assistantProposalTitle(widget.day),
                      style: AppTextStyles.headingH5.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                plan.summary,
                style: AppTextStyles.bodyMediumRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
              if (plan.source == 'deepseek') ...<Widget>[
                const SizedBox(height: 8),
                const AiGeneratedBadge(compact: true),
              ],
              if (kept > 0 || focusBlocks > 0) ...<Widget>[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    if (kept > 0) _summaryChip(s.assistantChipKept(kept), c),
                    if (focusBlocks > 0)
                      _summaryChip(s.assistantChipFocus(focusBlocks), c),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (_blocks.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: c.borderSubtle),
            ),
            child: Center(
              child: Text(
                s.assistantPlanEmpty,
                style: AppTextStyles.bodyMediumRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: c.borderSubtle),
            ),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
            child: Column(
              children: <Widget>[
                for (int i = 0; i < _blocks.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: 6),
                  _timelineBlock(_blocks[i], s, c),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _summaryChip(String label, AppSemanticColors c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        label,
        style: AppTextStyles.bodySmallMedium.copyWith(color: c.textPrimary),
      ),
    );
  }

  Widget _timelineBlock(
    AssistantPlanBlockData block,
    AppStrings s,
    AppSemanticColors c,
  ) {
    final bool focus = block.kind == 'focus';
    final bool rest = block.kind == 'break';
    final bool removable = block.taskId != null;
    final Color background = focus ? c.highlightMarker : c.bgSubtle;
    final Color foreground = focus ? c.highlightOnMarker : c.textPrimary;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 58,
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              _clock(block.start),
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: c.textTertiary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    block.title,
                    style: AppTextStyles.bodyMediumMedium.copyWith(
                      color: foreground,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: focus ? c.bgSurface : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    s.assistantDuration(block.durationMinutes),
                    style: AppTextStyles.bodySmallMedium.copyWith(
                      color: rest ? c.textSecondary : foreground,
                    ),
                  ),
                ),
                if (_editing && removable) ...<Widget>[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => setState(
                      () => _blocks = <AssistantPlanBlockData>[
                        for (final AssistantPlanBlockData b in _blocks)
                          if (b != block) b,
                      ],
                    ),
                    child: Icon(
                      Icons.cancel_rounded,
                      size: 20,
                      color: focus ? c.highlightOnMarker : c.textTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _clock(String value) {
    final List<String> parts = value.split(':');
    if (parts.length != 2) return value;
    final int? hour = int.tryParse(parts[0]);
    if (hour == null) return value;
    final int display = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$display:${parts[1]}';
  }

  Widget _bottomBar(AppStrings s, AppSemanticColors c) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        MediaQuery.paddingOf(context).bottom + 12,
      ),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(color: c.borderSubtle),
        ),
        child: Row(
          children: <Widget>[
            AnchorRoundIconButton(
              key: AssistantPlanFlowPage.undoKey,
              icon: Icons.replay_rounded,
              label: s.assistantText('undo'),
              size: 56,
              iconSize: 22,
              onTap: _undo,
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 84,
              child: AnchorActionButton(
                key: AssistantPlanFlowPage.editKey,
                label: _editing ? s.done : s.editLabel,
                outlined: true,
                onTap: () => setState(() => _editing = !_editing),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AnchorActionButton(
                key: AssistantPlanFlowPage.acceptKey,
                label: s.assistantText('accept_plan'),
                icon: Icons.check_rounded,
                onTap: () => _accept(s),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _StepState { done, loading, pending }
