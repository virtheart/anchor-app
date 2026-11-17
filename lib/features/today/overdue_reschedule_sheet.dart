import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/today/today_scenarios.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// B05 Overdue reschedule（node 2010:551 / 2044:6336）。
///
/// 外壳复用 [AnchorSheet]（Scrim @45%、402×520、圆角 28、Grabber）。
/// 内容是标题 + 逾期任务列表 + Move to 选项 + 两颗动作按钮。
/// 点 Move 返回具体目标日期；点 Not now 返回 null。
class OverdueRescheduleSheet extends StatefulWidget {
  const OverdueRescheduleSheet({
    super.key,
    required this.strings,
    required this.tasks,
  });

  static const Key primaryKey = Key('overdue_move');
  static const Key secondaryKey = Key('overdue_not_now');

  final AppStrings strings;
  final List<OverdueTaskItem> tasks;

  static Future<DateTime?> show(
    BuildContext context, {
    required AppStrings strings,
    required List<OverdueTaskItem> tasks,
  }) => AnchorSheet.show<DateTime>(
    context,
    child: OverdueRescheduleSheet(strings: strings, tasks: tasks),
  );

  @override
  State<OverdueRescheduleSheet> createState() => _OverdueRescheduleSheetState();
}

class _OverdueRescheduleSheetState extends State<OverdueRescheduleSheet> {
  static const String _today = 'today';
  static const String _tomorrow = 'tomorrow';
  static const String _weekend = 'weekend';
  static const String _picked = 'picked';

  String _target = _today;
  DateTime? _pickedDate;

  DateTime get _todayDate {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime _targetDate() {
    final DateTime today = _todayDate;
    return switch (_target) {
      _tomorrow => DateTime(today.year, today.month, today.day + 1),
      _weekend => _upcomingSaturday(today),
      _picked => _pickedDate ?? today,
      _ => today,
    };
  }

  static DateTime _upcomingSaturday(DateTime today) {
    final int delta = (DateTime.saturday - today.weekday + 7) % 7;
    return DateTime(today.year, today.month, today.day + delta);
  }

  Future<void> _pickDate() async {
    final DateTime today = _todayDate;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          _pickedDate ?? DateTime(today.year, today.month, today.day + 1),
      firstDate: today,
      lastDate: DateTime(today.year, today.month, today.day + 365),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _pickedDate = picked;
      _target = _picked;
    });
  }

  String _targetLabel(BuildContext context) => switch (_target) {
    _tomorrow => widget.strings.actionTomorrow,
    _weekend => widget.strings.overdueWeekend,
    _picked => MaterialLocalizations.of(
      context,
    ).formatMediumDate(_targetDate()),
    _ => widget.strings.todayTag,
  };

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);
    final int count = widget.tasks.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    s.overdueTitle(count),
                    style: AppTextStyles.headingH4.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.overdueSubtitle,
                    style: AppTextStyles.bodyMediumRegular.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (int i = 0; i < widget.tasks.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(height: 8),
                    _OverdueRow(strings: s, colors: c, task: widget.tasks[i]),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    s.overdueMoveTo,
                    style: AppTextStyles.labelMediumSemiBold.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      AnchorChoiceChip(
                        label: s.todayTag,
                        icon: Icons.wb_sunny_outlined,
                        selected: _target == _today,
                        onTap: () => setState(() => _target = _today),
                      ),
                      AnchorChoiceChip(
                        label: s.actionTomorrow,
                        icon: Icons.upload_outlined,
                        selected: _target == _tomorrow,
                        onTap: () => setState(() => _target = _tomorrow),
                      ),
                      AnchorChoiceChip(
                        label: s.overdueWeekend,
                        icon: Icons.calendar_month_outlined,
                        selected: _target == _weekend,
                        onTap: () => setState(() => _target = _weekend),
                      ),
                      AnchorChoiceChip(
                        label: _target == _picked
                            ? _targetLabel(context)
                            : s.overduePickDate,
                        icon: Icons.event_outlined,
                        selected: _target == _picked,
                        onTap: _pickDate,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          AnchorSheetActions(
            secondaryKey: OverdueRescheduleSheet.secondaryKey,
            primaryKey: OverdueRescheduleSheet.primaryKey,
            secondaryLabel: s.overdueNotNow,
            primaryLabel: s.overdueMoveToDate(count, _targetLabel(context)),
            onSecondary: () => Navigator.of(context).pop(),
            onPrimary: () => Navigator.of(context).pop(_targetDate()),
          ),
        ],
      ),
    );
  }
}

/// 单条逾期任务：黑底实心勾 + 标题 + 红色逾期天数 + 项目 + 用时。
class _OverdueRow extends StatelessWidget {
  const _OverdueRow({
    required this.strings,
    required this.colors,
    required this.task,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final OverdueTaskItem task;

  @override
  Widget build(BuildContext context) => Container(
    height: 62,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: colors.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      border: Border.all(color: colors.borderDefault),
    ),
    child: Row(
      children: <Widget>[
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: colors.bgPrimary,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          alignment: Alignment.center,
          child: Icon(Icons.check, size: 14, color: colors.textOnPrimary),
        ),
        const SizedBox(width: 12),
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
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: <Widget>[
                  Flexible(
                    child: Text(
                      strings.overdueDaysLate(task.daysLate),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: colors.textDanger,
                      ),
                    ),
                  ),
                  if (task.projectName != null)
                    Flexible(
                      child: Text(
                        ' · ${task.projectName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmallRegular.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (task.minutes > 0)
          Text(
            strings.minutes(task.minutes),
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
      ],
    ),
  );
}
