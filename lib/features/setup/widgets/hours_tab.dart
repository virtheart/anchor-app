import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/setup/widgets/time_picker_sheet.dart';

/// A09 Work hours & energy：工作时间卡片 + 三个单选的精力时段。
/// 设计稿默认选中 Morning（9:00 AM – 6:00 PM）。
class HoursTab extends StatefulWidget {
  const HoursTab({super.key, required this.strings});

  final AppStrings strings;

  @override
  State<HoursTab> createState() => _HoursTabState();
}

class _HoursTabState extends State<HoursTab> {
  static const List<IconData> _icons = <IconData>[
    Icons.wb_twilight,
    Icons.wb_sunny_outlined,
    Icons.nightlight_outlined,
  ];

  int _period = 0;

  /// 工作时段默认取设计稿的 9:00 AM – 6:00 PM，点击后由底部抽屉改写。
  TimeOfDay _start = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 18, minute: 0);

  Future<void> _pick({required bool start}) async {
    final TimeOfDay? picked = await TimePickerSheet.show(
      context,
      title: start ? widget.strings.startLabel : widget.strings.endLabel,
      value: start ? _start : _end,
      strings: widget.strings,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (start) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // 工作时段卡片：Start 9:00 AM / End 6:00 PM。
          Container(
            height: 102,
            padding: const EdgeInsets.all(16),
            decoration: _card(c),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _TimeBlock(
                    blockKey: const Key('setup_time_start'),
                    label: widget.strings.startLabel,
                    value: widget.strings.time(_start),
                    onTap: () => _pick(start: true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TimeBlock(
                    blockKey: const Key('setup_time_end'),
                    label: widget.strings.endLabel,
                    value: widget.strings.time(_end),
                    onTap: () => _pick(start: false),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.strings.focusBestLabel,
            style: AppTextStyles.bodyMediumMedium.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 16),
          for (int i = 0; i < 3; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 8),
            _periodRow(i),
          ],
        ],
      ),
    );
  }

  BoxDecoration _card(AppSemanticColors c) => BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.borderSubtle),
      );

  Widget _periodRow(int i) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool selected = _period == i;

    return Material(
      color: selected ? c.bgSubtle : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.lg + 2),
      child: InkWell(
        key: Key('setup_period_$i'),
        borderRadius: BorderRadius.circular(AppRadius.lg + 2),
        onTap: () => setState(() => _period = i),
        child: Container(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg + 2),
            border: Border.all(
              color: selected ? c.textPrimary : c.borderSubtle,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.bgSurface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: c.borderDefault),
                ),
                child: Icon(_icons[i], size: 20, color: c.textPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      widget.strings.energyPeriods[i],
                      style: AppTextStyles.headingH5
                          .copyWith(color: c.textPrimary),
                    ),
                    Text(
                      widget.strings.energyRanges[i],
                      style: AppTextStyles.captionRegular
                          .copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              _Radio(selected: selected),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeBlock extends StatelessWidget {
  const _TimeBlock({
    required this.blockKey,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final Key blockKey;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    const double radius = AppRadius.md + 2;

    return Material(
      color: c.bgSubtle,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        key: blockKey,
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall.copyWith(color: c.textSecondary),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.headingH2.copyWith(color: c.textPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? c.bgPrimary : Colors.transparent,
        border: Border.all(
          color: selected ? c.bgPrimary : c.borderStrong,
          width: 1.5,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.textOnPrimary,
                ),
              ),
            )
          : null,
    );
  }
}
