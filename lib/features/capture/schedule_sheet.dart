import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/capture/time_reminder_sheet.dart';
import 'package:anchor_app/features/capture/repeat_sheet.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

enum ScheduleMode { single, span, repeat }

/// C03 点 Done 回传的完整安排。三种模式互斥，保存前统一清理冲突字段。
class ScheduleSelection {
  const ScheduleSelection({
    this.date,
    this.time,
    this.durationMinutes = 60,
    this.reminder = ReminderOption.none,
    this.endDate,
    this.dailyReminderTime,
    this.repeat = const RepeatSetting(),
  });

  final DateTime? date;
  final TimeOfDay? time;
  final int durationMinutes;
  final ReminderOption reminder;
  final DateTime? endDate;
  final TimeOfDay? dailyReminderTime;
  final RepeatSetting repeat;

  ScheduleMode get mode {
    if (date == null) return ScheduleMode.single;
    if (repeat.kind != RepeatKind.never) return ScheduleMode.repeat;
    if (endDate != null && endDate!.isAfter(date!)) return ScheduleMode.span;
    return ScheduleMode.single;
  }

  ScheduleSelection get normalized {
    if (date == null) {
      return ScheduleSelection(durationMinutes: durationMinutes);
    }
    switch (mode) {
      case ScheduleMode.single:
        return ScheduleSelection(
          date: date,
          time: time,
          durationMinutes: durationMinutes,
          reminder: reminder,
        );
      case ScheduleMode.span:
        return ScheduleSelection(
          date: date,
          durationMinutes: durationMinutes,
          reminder: reminder == ReminderOption.none
              ? ReminderOption.none
              : ReminderOption.atTime,
          endDate: endDate,
          dailyReminderTime:
              dailyReminderTime ?? time ?? const TimeOfDay(hour: 9, minute: 0),
        );
      case ScheduleMode.repeat:
        return ScheduleSelection(
          date: date,
          time: time,
          durationMinutes: durationMinutes,
          reminder: reminder,
          repeat: repeat,
        );
    }
  }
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
  static const Key singleModeKey = Key('schedule_single_mode');
  static const Key spanModeKey = Key('schedule_span_mode');
  static const Key repeatModeKey = Key('schedule_repeat_mode');
  static const Key timeRowKey = Key('schedule_time_row');
  static const Key reminderRowKey = Key('schedule_reminder_row');
  static const Key dailyReminderRowKey = Key('schedule_daily_reminder_row');
  static const Key repeatRowKey = Key('schedule_repeat_row');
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
    height: CaptureSheetScaffold.sheetHeight(context, 760),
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
  late DateTime? _endDate = widget.initial.endDate;
  late TimeOfDay? _dailyReminderTime = widget.initial.dailyReminderTime;
  late RepeatSetting _repeat = widget.initial.repeat;
  late ScheduleMode _mode = widget.initial.mode;
  bool _pickingSpanEnd = false;
  late DateTime _month;

  DateTime get _today {
    final DateTime base = widget.now ?? DateTime.now();
    return DateTime(base.year, base.month, base.day);
  }

  ScheduleSelection get _selection => ScheduleSelection(
    date: _date,
    time: _time,
    durationMinutes: _duration,
    reminder: _reminder,
    endDate: _endDate,
    dailyReminderTime: _dailyReminderTime,
    repeat: _repeat,
  );

  @override
  void initState() {
    super.initState();
    final DateTime anchor = _date ?? _today;
    _month = DateTime(anchor.year, anchor.month);
    if (_mode == ScheduleMode.span && _reminder != ReminderOption.none) {
      _reminder = ReminderOption.atTime;
    }
  }

  void _pickDate(DateTime? date) {
    setState(() {
      if (date == null) {
        _date = null;
        _time = null;
        _reminder = ReminderOption.none;
        _endDate = null;
        _dailyReminderTime = null;
        _repeat = const RepeatSetting();
        _pickingSpanEnd = false;
        return;
      }

      if (_mode == ScheduleMode.span) {
        if (!_pickingSpanEnd || _date == null) {
          _date = date;
          _endDate = DateTime(date.year, date.month, date.day + 1);
          _pickingSpanEnd = true;
        } else {
          final DateTime start = date.isBefore(_date!) ? date : _date!;
          final DateTime end = date.isAfter(_date!)
              ? date
              : DateTime(_date!.year, _date!.month, _date!.day + 1);
          _date = start;
          _endDate = end;
          _pickingSpanEnd = false;
        }
      } else {
        _date = date;
      }
      _month = DateTime(date.year, date.month);
    });
  }

  void _setMode(ScheduleMode mode) {
    if (mode == _mode) return;
    setState(() {
      _mode = mode;
      switch (mode) {
        case ScheduleMode.single:
          _endDate = null;
          _dailyReminderTime = null;
          _repeat = const RepeatSetting();
          _pickingSpanEnd = false;
          break;
        case ScheduleMode.span:
          _repeat = const RepeatSetting();
          _pickingSpanEnd = false;
          if (_date != null &&
              (_endDate == null || !_endDate!.isAfter(_date!))) {
            _endDate = DateTime(_date!.year, _date!.month, _date!.day + 1);
          }
          _dailyReminderTime ??= _time ?? const TimeOfDay(hour: 9, minute: 0);
          _time = null;
          if (_reminder != ReminderOption.none) {
            _reminder = ReminderOption.atTime;
          }
          break;
        case ScheduleMode.repeat:
          _endDate = null;
          _dailyReminderTime = null;
          _pickingSpanEnd = false;
          if (_repeat.kind == RepeatKind.never) {
            _repeat = const RepeatSetting(kind: RepeatKind.daily);
          }
          break;
      }
    });
  }

  Future<void> _pickDailyReminderTime(AppStrings s) async {
    final TimeOfDay defaultTime =
        _dailyReminderTime ?? _time ?? const TimeOfDay(hour: 9, minute: 0);
    final String? choice = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => SimpleDialog(
        title: Text(s.captureDailyReminderLabel),
        children: <Widget>[
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop('none'),
            child: Text(s.captureReminderNone),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop('default'),
            child: Text(s.captureDailyReminderValue(_clock(defaultTime))),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop('custom'),
            child: Text(s.captureTimeLabel),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'none') {
      setState(() {
        _reminder = ReminderOption.none;
        _dailyReminderTime = null;
      });
      return;
    }
    if (choice == 'default') {
      setState(() {
        _reminder = ReminderOption.atTime;
        _dailyReminderTime = defaultTime;
      });
      return;
    }
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: defaultTime,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _reminder = ReminderOption.atTime;
      _dailyReminderTime = picked;
    });
  }

  Future<void> _editTime() async {
    if (_date == null) return;
    final TimeReminderValue? value = await TimeReminderSheet.show(
      context,
      strings: widget.strings,
      time: _time ?? const TimeOfDay(hour: 9, minute: 0),
      durationMinutes: _duration,
      reminder: _reminder,
      date: _date,
      now: widget.now,
    );
    if (!mounted || value == null) return;
    setState(() {
      _time = value.time;
      _duration = value.durationMinutes;
      _reminder = value.reminder;
    });
  }

  Future<void> _editRepeat() async {
    if (_date == null) return;
    final RepeatSetting? value = await RepeatSheet.show(
      context,
      strings: widget.strings,
      initial: _repeat,
      now: _today,
      startOn: _date,
    );
    if (!mounted || value == null) return;
    setState(() => _repeat = value);
  }

  void _done() => Navigator.of(context).pop(_selection.normalized);

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<Widget> rows = _date == null ? const <Widget>[] : _rows(s);

    return CaptureSheetScaffold(
      strings: s,
      title: s.captureScheduleTitle,
      onDone: _done,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _modeSelector(s, c),
          const SizedBox(height: 8),
          Text(
            _modeHelp(s),
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          if (_mode == ScheduleMode.single) ...<Widget>[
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
          ],
          if (_mode != ScheduleMode.single) ...<Widget>[
            _fieldsCard(s, c, rows),
            const SizedBox(height: 16),
          ],
          _calendar(s, c),
          if (_mode == ScheduleMode.single) ...<Widget>[
            const SizedBox(height: 16),
            _fieldsCard(s, c, rows),
          ],
        ],
      ),
    );
  }

  Widget _fieldsCard(AppStrings s, AppSemanticColors c, List<Widget> rows) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: c.borderSubtle),
        ),
        child: rows.isEmpty
            ? SizedBox(
                height: 64,
                child: Center(
                  child: Text(
                    s.captureSchedulePickDateFirst,
                    style: AppTextStyles.bodyMediumRegular.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ),
              )
            : Column(
                children: <Widget>[
                  for (int i = 0; i < rows.length; i++) ...<Widget>[
                    if (i > 0)
                      Divider(height: 1, thickness: 1, color: c.borderSubtle),
                    rows[i],
                  ],
                ],
              ),
      );

  List<Widget> _rows(AppStrings s) => switch (_mode) {
    ScheduleMode.single => <Widget>[
      CaptureNavRow(
        key: ScheduleSheet.timeRowKey,
        icon: Icons.schedule_rounded,
        label: s.captureTimeLabel,
        value: _time == null
            ? s.captureNoTime
            : s.captureDurationRange(_date, _time, _duration),
        onTap: _editTime,
      ),
      CaptureNavRow(
        key: ScheduleSheet.reminderRowKey,
        icon: Icons.alarm_on_outlined,
        label: s.captureReminderLabel,
        value: _reminderValue(s),
        onTap: _editTime,
      ),
    ],
    ScheduleMode.span => <Widget>[
      CaptureNavRow(
        key: ScheduleSheet.dailyReminderRowKey,
        icon: Icons.alarm_on_outlined,
        label: s.captureDailyReminderLabel,
        value: _dailyReminderValue(s),
        onTap: () => _pickDailyReminderTime(s),
      ),
    ],
    ScheduleMode.repeat => <Widget>[
      CaptureNavRow(
        key: ScheduleSheet.timeRowKey,
        icon: Icons.schedule_rounded,
        label: s.captureTimeLabel,
        value: _time == null
            ? s.captureNoTime
            : s.captureDurationRange(_date, _time, _duration),
        onTap: _editTime,
      ),
      CaptureNavRow(
        key: ScheduleSheet.reminderRowKey,
        icon: Icons.alarm_on_outlined,
        label: s.captureReminderLabel,
        value: _reminderValue(s),
        onTap: _editTime,
      ),
      CaptureNavRow(
        key: ScheduleSheet.repeatRowKey,
        icon: Icons.sync_rounded,
        label: s.captureRepeatLabel,
        value: _repeatValue(s),
        onTap: _editRepeat,
      ),
    ],
  };

  String _reminderValue(AppStrings s) => switch (_reminder) {
    ReminderOption.none => s.captureReminderNone,
    ReminderOption.atTime => s.captureReminderAt(
      _time ?? const TimeOfDay(hour: 9, minute: 0),
    ),
    ReminderOption.tenMinutesBefore => s.captureReminderTen,
    ReminderOption.oneHourBefore => s.captureReminderHour,
  };

  String _dailyReminderValue(AppStrings s) {
    if (_reminder == ReminderOption.none) return s.captureReminderNone;
    final TimeOfDay time =
        _dailyReminderTime ?? _time ?? const TimeOfDay(hour: 9, minute: 0);
    return s.captureDailyReminderValue(_clock(time));
  }

  String _repeatValue(AppStrings s) =>
      '${s.taskDetailText(_repeat.summaryKey())}${_repeatEndSuffix(s)}';

  String _repeatEndSuffix(AppStrings s) => switch (_repeat.end) {
    RepeatEnd.never => '',
    RepeatEnd.onDate =>
      _repeat.endOn == null
          ? ''
          : ' · ${s.captureRepeatUntilDate(_repeat.endOn!)}',
    RepeatEnd.afterCount => ' · ${s.captureRepeatAfterCount(_repeat.count)}',
  };

  String _modeHelp(AppStrings s) => switch (_mode) {
    ScheduleMode.single => s.captureSingleModeHelp,
    ScheduleMode.span => s.captureSpanModeHelp,
    ScheduleMode.repeat => s.captureRepeatModeHelp,
  };

  Widget _modeSelector(AppStrings s, AppSemanticColors c) {
    final List<(ScheduleMode, Key, String)>
    options = <(ScheduleMode, Key, String)>[
      (ScheduleMode.single, ScheduleSheet.singleModeKey, s.captureModeSingle),
      (ScheduleMode.span, ScheduleSheet.spanModeKey, s.captureModeSpan),
      (ScheduleMode.repeat, ScheduleSheet.repeatModeKey, s.captureModeRepeat),
    ];
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        children: <Widget>[
          for (final (ScheduleMode mode, Key key, String label) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: _mode == mode,
                enabled: true,
                label: label,
                child: GestureDetector(
                  key: key,
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _setMode(mode),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _mode == mode ? c.bgSurface : null,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: AppTextStyles.bodySmallMedium.copyWith(
                        color: _mode == mode
                            ? c.textPrimary
                            : (_date == null && mode != ScheduleMode.single
                                  ? c.textDisabled
                                  : c.textSecondary),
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

  String _clock(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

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
    final bool isStart = _date != null && _sameDay(_date!, date);
    final bool isEnd =
        _mode == ScheduleMode.span &&
        !_pickingSpanEnd &&
        _endDate != null &&
        _sameDay(_endDate!, date);
    final bool selected = isStart || isEnd;
    final bool inRange =
        _mode == ScheduleMode.span &&
        !_pickingSpanEnd &&
        _date != null &&
        _endDate != null &&
        date.isAfter(_date!) &&
        date.isBefore(_endDate!);
    final bool rangeCell =
        _mode == ScheduleMode.span &&
        !_pickingSpanEnd &&
        (isStart || isEnd || inRange);
    final bool past = date.isBefore(_today);
    final BorderRadius radius = rangeCell
        ? BorderRadius.only(
            topLeft: Radius.circular(
              isStart || date.weekday == DateTime.monday ? 18 : 0,
            ),
            bottomLeft: Radius.circular(
              isStart || date.weekday == DateTime.monday ? 18 : 0,
            ),
            topRight: Radius.circular(
              isEnd || date.weekday == DateTime.sunday ? 18 : 0,
            ),
            bottomRight: Radius.circular(
              isEnd || date.weekday == DateTime.sunday ? 18 : 0,
            ),
          )
        : BorderRadius.circular(18);

    return Semantics(
      button: !past,
      selected: selected,
      label: s.calendarDateShort(date),
      child: GestureDetector(
        onTap: past ? null : () => _pickDate(date),
        child: Container(
          width: rangeCell ? double.infinity : 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isStart
                ? c.bgPrimary
                : isEnd
                ? c.accentPurple
                : inRange
                ? c.bgPrimarySubtle
                : null,
            borderRadius: radius,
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
