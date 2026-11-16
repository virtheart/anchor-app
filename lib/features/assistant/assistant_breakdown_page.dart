import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/assistant/assistant_data.dart';
import 'package:anchor_app/features/assistant/widgets/assistant_bits.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// H04：Break down（node 2016:3389）。
///
/// 五条建议里有四条默认勾选，底部按钮的条数与勾选数联动；「精简步骤」
/// 把列表收成前三步，「补充时间」切换时长前缀。确认后只回传条数，
/// 由调用方提示，真正的子任务写入等接上任务详情后再落库。
class AssistantBreakdownPage extends StatefulWidget {
  const AssistantBreakdownPage({super.key, required this.strings});

  final AppStrings strings;

  static const Key addKey = Key('assistant_breakdown_add');
  static const Key fewerKey = Key('assistant_breakdown_fewer');
  static const Key timesKey = Key('assistant_breakdown_times');
  static const Key moreKey = Key('assistant_breakdown_more');

  static Future<AssistantOutcome?> show(
    BuildContext context, {
    required AppStrings strings,
  }) => Navigator.of(context).push<AssistantOutcome>(
    MaterialPageRoute<AssistantOutcome>(
      builder: (BuildContext _) => AssistantBreakdownPage(strings: strings),
    ),
  );

  @override
  State<AssistantBreakdownPage> createState() => _AssistantBreakdownPageState();
}

class _BreakStep {
  const _BreakStep({
    required this.titleKey,
    required this.minutes,
    required this.dueKey,
    this.checked = true,
  });

  final String titleKey;
  final int minutes;
  final String dueKey;
  final bool checked;

  _BreakStep copyWith({bool? checked}) => _BreakStep(
    titleKey: titleKey,
    minutes: minutes,
    dueKey: dueKey,
    checked: checked ?? this.checked,
  );
}

class _AssistantBreakdownPageState extends State<AssistantBreakdownPage> {
  static const List<_BreakStep> _initial = <_BreakStep>[
    _BreakStep(titleKey: 'step_table', minutes: 15, dueKey: 'due_today'),
    _BreakStep(titleKey: 'step_cake', minutes: 10, dueKey: 'due_thu'),
    _BreakStep(titleKey: 'step_invite', minutes: 5, dueKey: 'due_today'),
    _BreakStep(
      titleKey: 'step_gift',
      minutes: 45,
      dueKey: 'due_fri',
      checked: false,
    ),
    _BreakStep(titleKey: 'step_diet', minutes: 10, dueKey: 'due_thu'),
  ];

  List<_BreakStep> _steps = _initial;
  bool _condensed = false;
  bool _showTimes = true;

  List<_BreakStep> get _visible =>
      _condensed ? _steps.take(3).toList() : _steps;

  int get _selectedCount =>
      _visible.where((_BreakStep step) => step.checked).length;

  void _toggle(_BreakStep step) {
    setState(() {
      _steps = <_BreakStep>[
        for (final _BreakStep item in _steps)
          if (item.titleKey == step.titleKey)
            item.copyWith(checked: !item.checked)
          else
            item,
      ];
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
      _steps = _initial;
      _condensed = false;
      _showTimes = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.assistantText('refreshed')),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _submit(AppStrings s) {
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
    Navigator.of(context).pop(
      AssistantOutcome(AssistantEffect.subtasksAdded, count: _selectedCount),
    );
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
                  Container(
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
                                s.assistantText('maya_title'),
                                style: AppTextStyles.headingH5.copyWith(
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.assistantText('maya_meta'),
                                style: AppTextStyles.bodySmallRegular.copyWith(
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const DocketMark(size: 24, radius: 7),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.assistantBreakSummary(visible.length, totalMinutes),
                          style: AppTextStyles.bodyMediumRegular.copyWith(
                            color: c.textSecondary,
                          ),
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
                      if (!_condensed)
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
                onTap: () => _submit(s),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _noop() {}

  Widget _stepRow(_BreakStep step, AppStrings s, AppSemanticColors c) {
    final String meta = _showTimes
        ? '${s.focusMinutesShort(step.minutes)} · '
              '${s.assistantText(step.dueKey)}'
        : s.assistantText(step.dueKey);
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
                  s.assistantText(step.titleKey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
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
            ),
          ),
        ],
      ),
    );
  }
}
