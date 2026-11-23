import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/capture/time_reminder_sheet.dart';
import 'package:anchor_app/features/capture/repeat_sheet.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// C03 点 Done 回传的完整安排。C01 只用到日期与时间，C07 全都要。
class ScheduleSelection {
  const ScheduleSelection({
    this.date,
    this.time,
    this.durationMinutes = 60,
    this.reminder = ReminderOption.atTime,
    this.remindAtPlace = false,
    this.endDate,
    this.dailyReminderTime,
    this.repeat = const RepeatSetting(),
  });

  final DateTime? date;
  final TimeOfDay? time;
  final int durationMinutes;
  final ReminderOption reminder;
  final bool remindAtPlace;

  /// 区间任务的结束日期；为空表示单日任务。
  final DateTime? endDate;

  /// 每日提醒时刻；为空时沿用开始时间。
  final TimeOfDay? dailyReminderTime;
  final RepeatSetting repeat;
}

/// C03 Schedule：快捷日期 + 月历 + 时间 / 重复入口。
///
/// 月历用真实「今天」，过去日期划线不可选；选中的日期黑底白字。
class ScheduleSheet extends StatefulWidget {
  const ScheduleSheet({
    super.key,
    required this.strings,
    required this.initial,
    this.now,
  });

  final AppStrings strings;
  final ScheduleSelection initial;

  /// 测试注入「今天」，否则快捷行的日期会跟着真实时间漂。
  final DateTime? now;

  static const Key calendarKey = Key('schedule_calendar');
  static const Key timeRowKey = Key('schedule_time_row');
  static const Key spanRowKey = Key('schedule_span_row');
  static const Key dailyReminderRowKey = Key('schedule_daily_reminder_row');
  static const Key repeatRowKey = Key('schedule_repeat_row');
  static const Key summaryKey = Key('schedule_summary');
  static const Key todayKey = Key('schedule_today');
  static const Key tomorrowKey = Key('schedule_tomorrow');
  static const Key weekendKey = Key('schedule_weekend');
  static const Key nextWeekKey = Key('schedule_next_week');
  static const Key noDateKey = Key('schedule_no_date');

  static Future<ScheduleSelection?> show(
    BuildContext context, {
    required AppStrings strings,
    ScheduleSelection initial = const ScheduleSelection(),
    DateTime? now,
  }) => AnchorSheet.show<ScheduleSelection>(
    context,
    height: CaptureSheetScaffold.sheetHeight(context, 736),
    child: ScheduleSheet(strings: strings, initial: initial, now: now),
  );

  @override
  State<ScheduleSheet> createState() => _ScheduleSheetState();
}

class _ScheduleSheetState extends State<ScheduleSheet> {
  late DateTime? _date = widget.initial.date;
  late TimeOfDay? _time = widget.initial.time;
  late int _duration = widget.initial.durationMinutes;
  late ReminderOption _reminder = widget.initial.reminder;
  late bool _place = widget.initial.remindAtPlace;
  late DateTime? _endDate = widget.initial.endDate;
  late TimeOfDay? _dailyReminderTime = widget.initial.dailyReminderTime;
  late RepeatSetting _repeat = widget.initial.repeat;
  late DateTime _month;

  DateTime get _today {
    final DateTime base = widget.now ?? DateTime.now();
    return DateTime(base.year, base.month, base.day);
  }

  @override
  void initState() {
    super.initState();
    final DateTime anchor = _date ?? _today;
    _month = DateTime(anchor.year, anchor.month);
  }

  void _pickDate(DateTime? date) {
    setState(() {
      _date = date;
      if (date == null) {
        _endDate = null;
      } else {
        if (_endDate != null && _endDate!.isBefore(date)) _endDate = null;
        _month = DateTime(date.year, date.month);
      }
    });
  }

  Future<void> _pickSpan(AppStrings s) async {
    if (_date == null) return;
    final int? days = await showDialog<int>(
      context: context,
      builder: (BuildContext dialogContext) => SimpleDialog(
        title: Text(s.captureSpanLabel),
        children: <Widget>[
          for (final int value in const <int>[1, 2, 3, 5, 7, 14, 30])
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(value),
              child: Text(s.captureSpanValue(value)),
            ),
        ],
      ),
    );
    if (days == null || !mounted) return;
    setState(() {
      _endDate = days <= 1 || _date == null
          ? null
          : DateTime(_date!.year, _date!.month, _date!.day + days - 1);
    });
  }

  Future<void> _pickDailyReminderTime(AppStrings s) async {
    final bool? choose = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => SimpleDialog(
        title: Text(s.captureDailyReminderLabel),
        children: <Widget>[
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.captureDailyReminderFollow),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(s.captureTimeLabel),
          ),
        ],
      ),
    );
    if (choose == null || !mounted) return;
    if (!choose) {
      _clearDailyReminderTime();
      return;
    }
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _dailyReminderTime ?? _time ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked == null || !mounted) return;
    setState(() => _dailyReminderTime = picked);
  }

  void _clearDailyReminderTime() {
    if (!mounted) return;
    setState(() => _dailyReminderTime = null);
  }

  Future<void> _editTime() async {
    final TimeReminderValue? value = await TimeReminderSheet.show(
      context,
      strings: widget.strings,
      time: _time ?? const TimeOfDay(hour: 9, minute: 0),
      durationMinutes: _duration,
      reminder: _reminder,
      remindAtPlace: _place,
      date: _date,
      now: widget.now,
    );
    if (!mounted || value == null) return;
    setState(() {
      _time = value.time;
      _duration = value.durationMinutes;
      _reminder = value.reminder;
      _place = value.remindAtPlace;
    });
  }

  Future<void> _editRepeat() async {
    final RepeatSetting? value = await RepeatSheet.show(
      context,
      strings: widget.strings,
      initial: _repeat,
      now: _today,
    );
    if (!mounted || value == null) return;
    setState(() => _repeat = value);
  }

  void _done() => Navigator.of(context).pop(
    ScheduleSelection(
      date: _date,
      time: _time,
      durationMinutes: _duration,
      reminder: _reminder,
      remindAtPlace: _place,
      endDate: _endDate,
      dailyReminderTime: _dailyReminderTime,
      repeat: _repeat,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);

    return CaptureSheetScaffold(
      strings: s,
      title: s.captureScheduleTitle,
      onDone: _done,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          GestureDetector(
            key: ScheduleSheet.summaryKey,
            onTap: _editTime,
            child: Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: c.bgSubtle,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.edit_outlined, size: 20, color: c.textSecondary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.captureScheduleSummary(_date, _time, _duration),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyLargeMedium.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          _quickRow(
            key: ScheduleSheet.todayKey,
            icon: Icons.wb_sunny_outlined,
            label: s.captureScheduleToday,
            value: s.captureScheduleDay(_today),
            date: _today,
          ),
          _quickRow(
            key: ScheduleSheet.tomorrowKey,
            icon: Icons.wb_twilight_outlined,
            label: s.captureScheduleTomorrow,
            value: s.captureScheduleDay(_today.add(const Duration(days: 1))),
            date: _today.add(const Duration(days: 1)),
          ),
          _quickRow(
            key: ScheduleSheet.weekendKey,
            icon: Icons.calendar_today_outlined,
            label: s.captureScheduleWeekend,
            value: s.captureScheduleDay(_thisWeekend(_today)),
            date: _thisWeekend(_today),
          ),
          _quickRow(
            key: ScheduleSheet.nextWeekKey,
            icon: Icons.arrow_forward_rounded,
            label: s.captureScheduleNextWeek,
            value: s.calendarDateShort(_upcoming(_today, DateTime.monday)),
            date: _upcoming(_today, DateTime.monday),
          ),
          _quickRow(
            key: ScheduleSheet.noDateKey,
            icon: Icons.cancel_outlined,
            label: s.captureScheduleNoDate,
            value: '',
            date: null,
          ),
          const SizedBox(height: 14),
          _calendar(s, c),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: c.borderSubtle),
            ),
            child: Column(
              children: <Widget>[
                CaptureNavRow(
                  key: ScheduleSheet.timeRowKey,
                  icon: Icons.schedule_rounded,
                  label: s.captureTimeLabel,
                  value: _time == null
                      ? s.captureNoTime
                      : s.captureDurationRange(_date, _time, _duration),
                  onTap: _editTime,
                ),
                Divider(height: 1, thickness: 1, color: c.borderSubtle),
                CaptureNavRow(
                  key: ScheduleSheet.spanRowKey,
                  icon: Icons.date_range_outlined,
                  label: s.captureSpanLabel,
                  value: _endDate == null || _date == null
                      ? s.captureSpanValue(1)
                      : s.captureSpanValue(
                          _endDate!.difference(_date!).inDays + 1,
                        ),
                  onTap: () => _pickSpan(s),
                ),
                Divider(height: 1, thickness: 1, color: c.borderSubtle),
                CaptureNavRow(
                  key: ScheduleSheet.dailyReminderRowKey,
                  icon: Icons.alarm_on_outlined,
                  label: s.captureDailyReminderLabel,
                  value: _dailyReminderTime == null
                      ? s.captureDailyReminderFollow
                      : s.captureDailyReminderValue(
                          '${_dailyReminderTime!.hour.toString().padLeft(2, '0')}:'
                          '${_dailyReminderTime!.minute.toString().padLeft(2, '0')}',
                        ),
                  onTap: () => _pickDailyReminderTime(s),
                ),
                Divider(height: 1, thickness: 1, color: c.borderSubtle),
                CaptureNavRow(
                  key: ScheduleSheet.repeatRowKey,
                  icon: Icons.sync_rounded,
                  label: s.captureRepeatLabel,
                  value: s.taskDetailText(_repeat.summaryKey()),
                  onTap: _editRepeat,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickRow({
    required Key key,
    required IconData icon,
    required String label,
    required String value,
    required DateTime? date,
  }) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      selected: date == null ? _date == null : _sameDay(date, _date),
      label: label,
      child: GestureDetector(
        key: key,
        onTap: () => _pickDate(date),
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 44,
          child: Row(
            children: <Widget>[
              SizedBox(
                width: 24,
                child: Icon(icon, size: 22, color: c.textPrimary),
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: AppTextStyles.bodyLargeRegular.copyWith(
                  color: c.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                value,
                style: AppTextStyles.bodyMediumRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _calendar(AppStrings s, AppSemanticColors c) {
    final DateTime first = DateTime(_month.year, _month.month);
    final int days = DateTime(_month.year, _month.month + 1, 0).day;
    final int lead = first.weekday - 1;

    final List<Widget> cells = <Widget>[
      for (int i = 0; i < lead; i++) const SizedBox.shrink(),
      for (int d = 1; d <= days; d++)
        _dayCell(DateTime(_month.year, _month.month, d), s, c),
    ];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox.shrink());
    }

    final bool canGoBack = _month.isAfter(DateTime(_today.year, _today.month));

    return Container(
      key: ScheduleSheet.calendarKey,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  s.calendarMonthTitle(_month, _today),
                  style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
                ),
              ),
              _monthButton(
                icon: Icons.chevron_left_rounded,
                label: s.capturePreviousMonth,
                enabled: canGoBack,
                onTap: () => setState(
                  () => _month = DateTime(_month.year, _month.month - 1),
                ),
              ),
              const SizedBox(width: 4),
              _monthButton(
                icon: Icons.chevron_right_rounded,
                label: s.captureNextMonth,
                enabled: true,
                onTap: () => setState(
                  () => _month = DateTime(_month.year, _month.month + 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              for (int i = 1; i <= 7; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      s.weekdayLetter(i),
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: c.textTertiary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (int i = 0; i < cells.length; i += 7)
            Row(
              children: <Widget>[
                for (int j = 0; j < 7; j++)
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: Center(child: cells[i + j]),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _monthButton({
    required IconData icon,
    required String label,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(
            icon,
            size: 24,
            color: enabled ? c.textPrimary : c.textDisabled,
          ),
        ),
      ),
    );
  }

  Widget _dayCell(DateTime date, AppStrings s, AppSemanticColors c) {
    final bool selected = _date != null && _sameDay(_date!, date);
    final bool past = date.isBefore(_today);

    return Semantics(
      button: !past,
      selected: selected,
      label: s.calendarDateShort(date),
      child: GestureDetector(
        onTap: past ? null : () => _pickDate(date),
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.bgPrimary : null,
            shape: BoxShape.circle,
          ),
          child: Text(
            '${date.day}',
            style: AppTextStyles.bodyMediumRegular.copyWith(
              color: selected
                  ? c.textOnPrimary
                  : (past ? c.textTertiary : c.textPrimary),
              decoration: past && !selected
                  ? TextDecoration.lineThrough
                  : TextDecoration.none,
              decorationColor: c.textTertiary,
            ),
          ),
        ),
      ),
    );
  }
}

bool _sameDay(DateTime a, DateTime? b) =>
    b != null && a.year == b.year && a.month == b.month && a.day == b.day;

/// 今天之后的下一个星期 [weekday]（今天就是周一则算下周一）。
DateTime _upcoming(DateTime base, int weekday) {
  final int delta = (weekday - base.weekday + 7) % 7;
  return base.add(Duration(days: delta == 0 ? 7 : delta));
}

/// 本周六；周日时下一个周六。
DateTime _thisWeekend(DateTime today) {
  if (today.weekday == DateTime.saturday) return today;
  if (today.weekday == DateTime.sunday) {
    return today.add(const Duration(days: 6));
  }
  return today.add(Duration(days: DateTime.saturday - today.weekday));
}
