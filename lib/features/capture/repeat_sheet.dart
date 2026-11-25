import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// C05 Repeat：重复方式单选 + 自定义星期 + 结束条件 + 接下来三次。
class RepeatSheet extends StatefulWidget {
  const RepeatSheet({
    super.key,
    required this.strings,
    required this.initial,
    this.now,
    this.startOn,
  });

  final AppStrings strings;
  final RepeatSetting initial;
  final DateTime? now;
  final DateTime? startOn;

  static const Key customCardKey = Key('repeat_custom_card');
  static const Key endsKey = Key('repeat_ends');
  static const Key nextKey = Key('repeat_next');
  static const Key endDateKey = Key('repeat_end_date');
  static const Key countMinusKey = Key('repeat_count_minus');
  static const Key countPlusKey = Key('repeat_count_plus');

  static Future<RepeatSetting?> show(
    BuildContext context, {
    required AppStrings strings,
    required RepeatSetting initial,
    DateTime? now,
    DateTime? startOn,
  }) => AnchorSheet.show<RepeatSetting>(
    context,
    height: CaptureSheetScaffold.sheetHeight(context, 720),
    child: RepeatSheet(
      strings: strings,
      initial: initial,
      now: now,
      startOn: startOn,
    ),
  );

  @override
  State<RepeatSheet> createState() => _RepeatSheetState();
}

class _RepeatSheetState extends State<RepeatSheet> {
  late RepeatKind _kind = widget.initial.kind;
  late final Set<int> _weekdays = Set<int>.of(widget.initial.weekdays);
  late RepeatEnd _end = widget.initial.end;
  late int _count = widget.initial.count.clamp(1, 999);

  DateTime get _today {
    final DateTime base = widget.now ?? DateTime.now();
    return DateTime(base.year, base.month, base.day);
  }

  DateTime get _startDay {
    final DateTime day = widget.startOn ?? _today;
    return DateTime(day.year, day.month, day.day);
  }

  late DateTime _endOn = () {
    final DateTime candidate =
        widget.initial.endOn ?? _startDay.add(const Duration(days: 30));
    return candidate.isBefore(_startDay) ? _startDay : candidate;
  }();

  RepeatSetting get _value => RepeatSetting(
    kind: _kind,
    weekdays: _weekdays,
    end: _end,
    endOn: _endOn,
    count: _count,
  );

  Future<void> _pickEndDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _endOn.isBefore(_startDay) ? _startDay : _endOn,
      firstDate: _startDay,
      lastDate: DateTime(_startDay.year + 10, 12, 31),
    );
    if (!mounted || picked == null) return;
    setState(() => _endOn = DateTime(picked.year, picked.month, picked.day));
  }

  void _done() => Navigator.of(context).pop(_value);

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<DateTime> next = _nextOccurrences(_value, _startDay);

    return CaptureSheetScaffold(
      strings: s,
      title: s.captureRepeatTitle,
      onDone: _done,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _row(RepeatKind.never, s.taskDetailText('repeat_never')),
          const SizedBox(height: 8),
          _row(RepeatKind.daily, s.taskDetailText('repeat_every_day')),
          const SizedBox(height: 8),
          _row(
            RepeatKind.weekdays,
            s.taskDetailText('repeat_every_weekday'),
            subtitle: s.taskDetailText('repeat_sub_weekday'),
          ),
          const SizedBox(height: 8),
          _row(
            RepeatKind.weekly,
            s.taskDetailText('repeat_every_week'),
            subtitle: s.captureRepeatWeeklyOn(_startDay),
          ),
          const SizedBox(height: 8),
          _row(
            RepeatKind.monthly,
            s.taskDetailText('repeat_every_month'),
            subtitle: s.captureRepeatMonthlyOn(_startDay),
          ),
          const SizedBox(height: 12),
          _customCard(s, c),
          if (_kind != RepeatKind.never) ...<Widget>[
            const SizedBox(height: 12),
            _endCard(s, c),
          ],
          if (next.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              key: RepeatSheet.nextKey,
              children: <Widget>[
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: c.textTertiary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.captureRepeatNext(next),
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(RepeatKind kind, String label, {String? subtitle}) =>
      CaptureRadioRow(
        key: Key('repeat_${kind.name}'),
        label: label,
        subtitle: subtitle,
        selected: _kind == kind,
        onTap: () => setState(() => _kind = kind),
      );

  Widget _customCard(AppStrings s, AppSemanticColors c) {
    return Container(
      key: RepeatSheet.customCardKey,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          GestureDetector(
            onTap: () => setState(() => _kind = RepeatKind.custom),
            behavior: HitTestBehavior.opaque,
            child: Text(
              s.captureRepeatCustom,
              style: AppTextStyles.bodyLargeMedium.copyWith(
                color: c.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              for (int day = 1; day <= 7; day++) ...<Widget>[
                if (day > 1) const SizedBox(width: 6),
                Expanded(child: _weekdayChip(day, s, c)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _endCard(AppStrings s, AppSemanticColors c) => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
    decoration: BoxDecoration(
      color: c.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      border: Border.all(color: c.borderSubtle),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          s.captureRepeatEnds,
          style: AppTextStyles.bodyLargeRegular.copyWith(
            color: c.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        _endsSegment(s, c),
        if (_end == RepeatEnd.onDate) ...<Widget>[
          const SizedBox(height: 10),
          _dateRow(s, c),
        ],
        if (_end == RepeatEnd.afterCount) ...<Widget>[
          const SizedBox(height: 10),
          _countRow(s, c),
          const SizedBox(height: 6),
          Text(
            s.captureRepeatCountHelp,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textTertiary,
            ),
          ),
        ],
      ],
    ),
  );

  Widget _dateRow(AppStrings s, AppSemanticColors c) => Semantics(
    button: true,
    label: s.captureRepeatEndDateLabel,
    child: GestureDetector(
      key: RepeatSheet.endDateKey,
      onTap: _pickEndDate,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: c.bgSubtle,
          borderRadius: BorderRadius.circular(AppRadius.sm + 2),
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.event_outlined, size: 18, color: c.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                s.captureRepeatEndDateLabel,
                style: AppTextStyles.bodyMediumRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ),
            Text(
              s.captureRepeatEndDate(_endOn),
              style: AppTextStyles.bodyMediumMedium.copyWith(
                color: c.textPrimary,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, size: 18, color: c.textTertiary),
          ],
        ),
      ),
    ),
  );

  Widget _countRow(AppStrings s, AppSemanticColors c) => Container(
    height: 44,
    padding: const EdgeInsets.only(left: 14, right: 4),
    decoration: BoxDecoration(
      color: c.bgSubtle,
      borderRadius: BorderRadius.circular(AppRadius.sm + 2),
    ),
    child: Row(
      children: <Widget>[
        Expanded(
          child: Text(
            s.captureRepeatCountLabel,
            style: AppTextStyles.bodyMediumRegular.copyWith(
              color: c.textSecondary,
            ),
          ),
        ),
        _stepButton(
          key: RepeatSheet.countMinusKey,
          icon: Icons.remove_rounded,
          enabled: _count > 1,
          onTap: () => setState(() => _count -= 1),
        ),
        SizedBox(
          width: 44,
          child: Text(
            '$_count',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMediumMedium.copyWith(
              color: c.textPrimary,
            ),
          ),
        ),
        _stepButton(
          key: RepeatSheet.countPlusKey,
          icon: Icons.add_rounded,
          enabled: _count < 999,
          onTap: () => setState(() => _count += 1),
        ),
      ],
    ),
  );

  Widget _stepButton({
    required Key key,
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        key: key,
        onTap: enabled ? onTap : null,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(
            icon,
            size: 18,
            color: enabled ? c.textPrimary : c.textTertiary,
          ),
        ),
      ),
    );
  }

  Widget _weekdayChip(int day, AppStrings s, AppSemanticColors c) {
    final bool selected = _weekdays.contains(day);
    return Semantics(
      button: true,
      selected: selected,
      label: s.weekdayShort(DateTime(2025, 1, 5 + day)),
      child: GestureDetector(
        onTap: () => setState(() {
          _kind = RepeatKind.custom;
          // 自定义至少要留一天，否则后端会拒绝这个系列。
          if (_weekdays.contains(day)) {
            if (_weekdays.length > 1) _weekdays.remove(day);
          } else {
            _weekdays.add(day);
          }
        }),
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            color: selected ? c.bgPrimary : c.bgSubtle,
            borderRadius: BorderRadius.circular(AppRadius.sm + 2),
          ),
          alignment: Alignment.center,
          child: Text(
            s.weekdayLetter(day),
            style: AppTextStyles.bodyMediumMedium.copyWith(
              color: selected ? c.textOnPrimary : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _endsSegment(AppStrings s, AppSemanticColors c) {
    final List<(RepeatEnd, String)> options = <(RepeatEnd, String)>[
      (RepeatEnd.never, s.taskDetailText('repeat_never')),
      (RepeatEnd.onDate, s.captureRepeatEndsOnDate),
      (RepeatEnd.afterCount, s.captureRepeatAfterCount(_count)),
    ];

    return Container(
      key: RepeatSheet.endsKey,
      height: 40,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        children: <Widget>[
          for (final (RepeatEnd value, String label) in options)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _end = value),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: _end == value ? c.bgSurface : null,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  alignment: Alignment.center,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: AppTextStyles.bodySmallMedium.copyWith(
                        color: _end == value ? c.textPrimary : c.textSecondary,
                      ),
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

/// 从任务开始日之后按重复规则取三次；开始日本身就是第一次。
List<DateTime> _nextOccurrences(RepeatSetting repeat, DateTime startOn) {
  final List<DateTime> result = <DateTime>[];
  if (repeat.kind == RepeatKind.never) return result;
  final int remaining = repeat.count - 1;
  final int limit = repeat.end == RepeatEnd.afterCount && remaining < 3
      ? remaining
      : 3;
  if (limit <= 0) return result;

  final DateTime? endOn = repeat.end == RepeatEnd.onDate
      ? repeat.endOn
      : null;
  DateTime cursor = startOn;
  // 最多找 400 天：覆盖每月 31 日跨过 2 月的情况。
  for (int i = 0; i < 400 && result.length < limit; i++) {
    cursor = cursor.add(const Duration(days: 1));
    if (endOn != null && cursor.isAfter(endOn)) break;
    final bool match = switch (repeat.kind) {
      RepeatKind.never => false,
      RepeatKind.daily => true,
      RepeatKind.weekdays => cursor.weekday <= DateTime.friday,
      RepeatKind.weekly => cursor.weekday == startOn.weekday,
      RepeatKind.monthly => cursor.day == startOn.day,
      RepeatKind.custom => repeat.weekdays.contains(cursor.weekday),
    };
    if (match) result.add(cursor);
  }
  return result;
}
