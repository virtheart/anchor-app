import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// A08 Your focus areas：2 列 × 4 行可多选卡片。
class FocusTab extends StatelessWidget {
  const FocusTab({
    super.key,
    required this.strings,
    required this.selected,
    required this.onChanged,
  });

  static const List<String> codes = <String>[
    'work',
    'side_project',
    'home',
    'health',
    'study',
    'family',
    'money',
    'creative',
  ];

  final AppStrings strings;
  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    const double gap = 12;
    const double rowHeight = 64;

    return Column(
      children: <Widget>[
        for (int row = 0; row < 4; row++) ...<Widget>[
          if (row > 0) const SizedBox(height: gap),
          SizedBox(
            height: rowHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(child: _chip(context, 2 * row)),
                const SizedBox(width: gap),
                Expanded(child: _chip(context, 2 * row + 1)),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _chip(BuildContext context, int i) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool isSelected = selected.contains(i);
    const double radius = 18;

    return Material(
      color: isSelected ? c.bgSubtle : c.bgSurface,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        key: Key('setup_focus_$i'),
        borderRadius: BorderRadius.circular(radius),
        onTap: () {
          final Set<int> next = <int>{...selected};
          if (isSelected) {
            next.remove(i);
          } else {
            next.add(i);
          }
          onChanged(next);
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: isSelected ? c.textPrimary : c.borderSubtle,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: <Widget>[
              _IconTile(icon: _icons[i]),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  strings.focusAreas[i],
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
              if (isSelected) const _Check(),
            ],
          ),
        ),
      ),
    );
  }

  static const List<IconData> _icons = <IconData>[
    Icons.work_outline,
    Icons.rocket_launch_outlined,
    Icons.home_outlined,
    Icons.favorite_border,
    Icons.school_outlined,
    Icons.people_outline,
    Icons.account_balance_wallet_outlined,
    Icons.palette_outlined,
  ];
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: AppSemanticColors.of(context).bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.md - 1),
        border: Border.all(color: AppSemanticColors.of(context).borderDefault),
      ),
      child: Icon(
        icon,
        size: 18,
        color: AppSemanticColors.of(context).textPrimary,
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check();

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(color: c.bgPrimary, shape: BoxShape.circle),
      child: Icon(Icons.check, size: 12, color: c.textOnPrimary),
    );
  }
}
