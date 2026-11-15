import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// A08 Your focus areas：2 列 × 4 行可多选卡片。
/// 设计稿默认选中 Work / Side project / Home 三项。
class FocusTab extends StatefulWidget {
  const FocusTab({super.key, required this.strings});

  final AppStrings strings;

  @override
  State<FocusTab> createState() => _FocusTabState();
}

class _FocusTabState extends State<FocusTab> {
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

  final Set<int> _selected = <int>{0, 1, 2};

  @override
  Widget build(BuildContext context) {
    // 设计稿卡片高 64、行间距 10–14，四行合计 298，内容区 370 够用。
    const double gap = 12;
    const double rowHeight = 64;

    return Column(
      children: <Widget>[
        for (int row = 0; row < 4; row++) ...<Widget>[
          if (row > 0) const SizedBox(height: gap),
          SizedBox(
            height: rowHeight,
            child: Row(
              // 必须 stretch：Row 默认 crossAxisAlignment.center，
              // 卡片会缩到文字自然高度（约 39），64 的行高变成空白间隙。
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(child: _chip(2 * row)),
                const SizedBox(width: gap),
                Expanded(child: _chip(2 * row + 1)),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _chip(int i) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool selected = _selected.contains(i);
    const double radius = 18;

    return Material(
      color: selected ? c.bgSubtle : c.bgSurface,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        key: Key('setup_focus_$i'),
        borderRadius: BorderRadius.circular(radius),
        onTap: () => setState(() {
          if (selected) {
            _selected.remove(i);
          } else {
            _selected.add(i);
          }
        }),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: selected ? c.textPrimary : c.borderSubtle,
              width: selected ? 1.5 : 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: <Widget>[
              _IconTile(icon: _icons[i]),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.strings.focusAreas[i],
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumMedium
                      .copyWith(color: c.textPrimary),
                ),
              ),
              if (selected) const _Check(),
            ],
          ),
        ),
      ),
    );
  }
}

/// 图标瓦片：36×36 白底 r11，内嵌 18×18 图标。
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
      child: Icon(icon, size: 18, color: AppSemanticColors.of(context).textPrimary),
    );
  }
}

/// 选中态右侧的 20×20 深色圆 + 白色对勾。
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
