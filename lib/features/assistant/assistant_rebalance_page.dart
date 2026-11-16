import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/assistant/assistant_data.dart';
import 'package:anchor_app/features/assistant/widgets/assistant_bits.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// H06：Rebalance（node 2016:3595）。
///
/// 四行建议里默认打开前三行 —— 正好把周四从 7h30 压回 5h。底部主按钮的
/// 条数、结果行都跟着开关实时变化；「Not now」直接退回 H01，不改任何日期。
class AssistantRebalancePage extends StatefulWidget {
  const AssistantRebalancePage({super.key, required this.strings});

  final AppStrings strings;

  static const Key moreKey = Key('assistant_rebalance_more');
  static const Key moveKey = Key('assistant_rebalance_move');
  static const Key notNowKey = Key('assistant_rebalance_not_now');

  static Key toggleKey(int index) =>
      ValueKey<String>('assistant_rebalance_toggle_$index');

  static Future<AssistantOutcome?> show(
    BuildContext context, {
    required AppStrings strings,
  }) => Navigator.of(context).push<AssistantOutcome>(
    MaterialPageRoute<AssistantOutcome>(
      builder: (BuildContext _) => AssistantRebalancePage(strings: strings),
    ),
  );

  @override
  State<AssistantRebalancePage> createState() => _AssistantRebalancePageState();
}

class _AssistantRebalancePageState extends State<AssistantRebalancePage> {
  final List<bool> _moved = <bool>[true, true, true, false];

  int get _count => _moved.where((bool moved) => moved).length;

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
      for (int i = 0; i < _moved.length; i++) {
        _moved[i] = i < 3;
      }
    });
  }

  void _move() {
    if (_count == 0) return;
    Navigator.of(context)
        .pop(AssistantOutcome(AssistantEffect.rebalanced, count: _count));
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
              title: s.assistantText('rebalance_title'),
              trailing: AnchorRoundIconButton(
                key: AssistantRebalancePage.moreKey,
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
                  _overbookedCard(s, c),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      const DocketMark(size: 20, radius: 6),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.assistantText('move_these'),
                          style: AppTextStyles.headingH5.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: c.bgSurface,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: c.borderSubtle),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: <Widget>[
                        for (
                          int i = 0;
                          i < assistantRebalanceRows.length;
                          i++
                        ) ...<Widget>[
                          if (i > 0)
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: c.borderSubtle,
                            ),
                          _moveRow(i, s, c),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 18,
                        color: c.textPrimary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.assistantRebalanceFit(_count),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmallMedium.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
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
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: c.bgSurface,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(color: c.borderSubtle),
                ),
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 112,
                      child: AnchorActionButton(
                        key: AssistantRebalancePage.notNowKey,
                        label: s.assistantText('not_now'),
                        outlined: true,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AnchorActionButton(
                        key: AssistantRebalancePage.moveKey,
                        label: s.assistantMoveTasks(_count),
                        onTap: _move,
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

  Widget _overbookedCard(AppStrings s, AppSemanticColors c) {
    return Container(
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
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.borderSubtle),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      s.assistantText('overbooked_title'),
                      style: AppTextStyles.headingH5.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.assistantText('overbooked_meta'),
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: SizedBox(
              height: 14,
              child: Stack(
                children: <Widget>[
                  Container(color: c.accentRed),
                  FractionallySizedBox(
                    widthFactor: 5 / 7.5,
                    child: Container(color: c.bgPrimary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  s.assistantText('free_5h'),
                  style: AppTextStyles.bodySmallRegular.copyWith(
                    color: c.textTertiary,
                  ),
                ),
              ),
              Text(
                s.assistantText('over_2h30'),
                style: AppTextStyles.bodySmallMedium.copyWith(
                  color: c.textDanger,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _moveRow(int index, AppStrings s, AppSemanticColors c) {
    final AssistantRebalanceRow row = assistantRebalanceRows[index];
    return SizedBox(
      height: 64,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  s.assistantText(row.titleKey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  s.assistantText(row.metaKey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmallRegular.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            toggled: _moved[index],
            child: GestureDetector(
              key: AssistantRebalancePage.toggleKey(index),
              onTap: () => setState(() => _moved[index] = !_moved[index]),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 51,
                height: 31,
                padding: const EdgeInsets.all(2),
                alignment: _moved[index]
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: _moved[index] ? c.bgPrimary : c.borderStrong,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Container(
                  width: 27,
                  height: 27,
                  decoration: BoxDecoration(
                    color: c.textOnPrimary,
                    shape: BoxShape.circle,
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
