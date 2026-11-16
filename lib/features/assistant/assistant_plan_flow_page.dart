import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/assistant/assistant_data.dart';
import 'package:anchor_app/features/assistant/widgets/assistant_bits.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// H02 生成中 + H03 计划提案（node 2015:3416 / 2015:3489）。
///
/// 两页共用一个路由：先按设计稿的四步检查逐条点亮，再淡出到时间线。
/// 接受计划时把当前保留的任务标题交给 Today；用户按返回则什么都不改，
/// 与 H01 副标题承诺的「Nothing changes until you accept」一致。
class AssistantPlanFlowPage extends StatefulWidget {
  const AssistantPlanFlowPage({super.key, required this.strings});

  final AppStrings strings;

  static const Key cancelKey = Key('assistant_plan_cancel');
  static const Key acceptKey = Key('assistant_plan_accept');
  static const Key editKey = Key('assistant_plan_edit');
  static const Key undoKey = Key('assistant_plan_undo');

  static Future<AssistantOutcome?> show(
    BuildContext context, {
    required AppStrings strings,
  }) => Navigator.of(context).push<AssistantOutcome>(
    MaterialPageRoute<AssistantOutcome>(
      builder: (BuildContext _) => AssistantPlanFlowPage(strings: strings),
    ),
  );

  @override
  State<AssistantPlanFlowPage> createState() => _AssistantPlanFlowPageState();
}

enum _PlanPhase { generating, proposal }

class _AssistantPlanFlowPageState extends State<AssistantPlanFlowPage> {
  _PlanPhase _phase = _PlanPhase.generating;

  /// 已完成步骤数：设计稿停在第 2 步完成、第 3 步转圈。
  int _progress = 2;
  Timer? _ticker;

  List<AssistantPlanBlock> _blocks = assistantPlanBlocks;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 850), (Timer timer) {
      if (!mounted) return;
      if (_progress >= 3) {
        timer.cancel();
        setState(() => _phase = _PlanPhase.proposal);
        return;
      }
      setState(() => _progress += 1);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _cancel() => Navigator.of(context).pop();

  void _accept(AppStrings s) {
    // 会议与午餐本来就占着日历，接受计划只把「任务类」块写回 Today。
    final List<String> titles = <String>[
      for (final AssistantPlanBlock block in _blocks)
        if (block.removable) s.assistantText(block.titleKey),
    ];
    Navigator.of(context).pop(
      AssistantOutcome(
        AssistantEffect.planAccepted,
        count: titles.length,
        titles: titles,
      ),
    );
  }

  void _undo() => setState(() {
    _blocks = assistantPlanBlocks;
    _editing = false;
  });

  void _showClock() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(widget.strings.assistantText('plan_summary')),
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
            else
              _bottomBar(s, c),
          ],
        ),
      ),
    );
  }

  // ── H02 ───────────────────────────────────────────────────────────────────
  Widget _generating(AppStrings s, AppSemanticColors c) {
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
                    s.assistantText('planning_wed'),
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
    final int kept = <AssistantPlanBlock>[
      for (final AssistantPlanBlock b in _blocks)
        if (b.kind == PlanBlockKind.task ||
            b.kind == PlanBlockKind.focus ||
            b.kind == PlanBlockKind.kept)
          b,
    ].length;
    final int focusBlocks = _blocks
        .where((AssistantPlanBlock b) => b.kind == PlanBlockKind.focus)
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
                      s.assistantText('here_wed'),
                      style: AppTextStyles.headingH5.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                s.assistantText('plan_summary'),
                style: AppTextStyles.bodyMediumRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _summaryChip(s.assistantChipKept(kept), c),
                  _summaryChip(s.assistantChipFromYesterday(2), c),
                  _summaryChip(s.assistantChipFocus(focusBlocks), c),
                ],
              ),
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
    AssistantPlanBlock block,
    AppStrings s,
    AppSemanticColors c,
  ) {
    final bool focus = block.kind == PlanBlockKind.focus;
    final Color background = focus ? c.highlightMarker : c.bgSubtle;
    final Color foreground = focus ? c.highlightOnMarker : c.textPrimary;
    final Widget? trailing = block.trailingKey == null
        ? null
        : (focus
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: c.bgSurface,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    s.assistantText(block.trailingKey!),
                    style: AppTextStyles.bodySmallMedium.copyWith(
                      color: foreground,
                    ),
                  ),
                )
              : Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: block.kind == PlanBlockKind.meeting
                        ? Colors.transparent
                        : c.bgMuted,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    s.assistantText(block.trailingKey!),
                    style: AppTextStyles.bodySmallMedium.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 58,
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              block.time,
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
                    s.assistantText(block.titleKey),
                    style: AppTextStyles.bodyMediumMedium.copyWith(
                      color: foreground,
                    ),
                  ),
                ),
                if (trailing != null) ...<Widget>[
                  const SizedBox(width: 8),
                  trailing,
                ],
                if (_editing && block.removable) ...<Widget>[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => setState(
                      () => _blocks = <AssistantPlanBlock>[
                        for (final AssistantPlanBlock b in _blocks)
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
