import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// C04 点 Done 回传的时间、时长与提醒。
class TimeReminderValue {
  const TimeReminderValue({
    required this.time,
    required this.durationMinutes,
    required this.reminder,
    required this.remindAtPlace,
  });

  final TimeOfDay time;
  final int durationMinutes;
  final ReminderOption reminder;
  final bool remindAtPlace;
}

/// C04 Time & reminder：滚轮选时间、时长胶囊、三档提醒 + 地点提醒。
class TimeReminderSheet extends StatefulWidget {
  const TimeReminderSheet({
    super.key,
    required this.strings,
    required this.time,
    required this.durationMinutes,
    required this.reminder,
    required this.remindAtPlace,
    this.date,
    this.now,
  });

  final AppStrings strings;
  final TimeOfDay time;
  final int durationMinutes;
  final ReminderOption reminder;
  final bool remindAtPlace;

  /// 任务所在日期；没有日期的任务不会排提醒，也就不校验提前量。
  final DateTime? date;

  /// 测试注入「现在」，提前提醒是否已经落到过去以此为准。
  final DateTime? now;

  static const Key timeWheelKey = Key('time_reminder_wheel');
  static const Key placeRowKey = Key('time_reminder_place');
  static const List<int> durations = <int>[15, 30, 45, 60, 120];

  static Future<TimeReminderValue?> show(
    BuildContext context, {
    required AppStrings strings,
    required TimeOfDay time,
    required int durationMinutes,
    required ReminderOption reminder,
    required bool remindAtPlace,
    DateTime? date,
    DateTime? now,
  }) => AnchorSheet.show<TimeReminderValue>(
    context,
    height: CaptureSheetScaffold.sheetHeight(context, 690),
    child: TimeReminderSheet(
      strings: strings,
      time: time,
      durationMinutes: durationMinutes,
      reminder: reminder,
      remindAtPlace: remindAtPlace,
      date: date,
      now: now,
    ),
  );

  @override
  State<TimeReminderSheet> createState() => _TimeReminderSheetState();
}

class _TimeReminderSheetState extends State<TimeReminderSheet> {
  static const double _itemExtent = 40;

  late TimeOfDay _time = widget.time;
  late int _duration = widget.durationMinutes;
  late ReminderOption _reminder = widget.reminder;
  late bool _place = widget.remindAtPlace;

  late final FixedExtentScrollController _hour = FixedExtentScrollController(
    initialItem: _hourIndex,
  );
  late final FixedExtentScrollController _minute = FixedExtentScrollController(
    initialItem: _time.minute,
  );
  late final FixedExtentScrollController _period = FixedExtentScrollController(
    initialItem: _periodIndex,
  );

  bool get _use24h => widget.strings.uses24Hour;
  int get _hourCount => _use24h ? 24 : 12;
  int get _periodIndex => _time.period == DayPeriod.pm ? 1 : 0;
  int get _hourIndex => _use24h
      ? _time.hour
      : (_time.hourOfPeriod == 0 ? 12 : _time.hourOfPeriod) - 1;

  DateTime get _now => widget.now ?? DateTime.now();

  DateTime get _scheduledAt {
    final DateTime day = widget.date ?? _now;
    return DateTime(day.year, day.month, day.day, _time.hour, _time.minute);
  }

  /// 提前 10 分钟 / 1 小时的提醒时刻必须还在未来，否则到点前叫不醒用户。
  bool _reminderAvailable(ReminderOption option) {
    if (option == ReminderOption.atTime || widget.date == null) return true;
    final int minutes = switch (option) {
      ReminderOption.atTime => 0,
      ReminderOption.tenMinutesBefore => 10,
      ReminderOption.oneHourBefore => 60,
    };
    return _scheduledAt.subtract(Duration(minutes: minutes)).isAfter(_now);
  }

  bool get _hasUnavailableAdvance =>
      !_reminderAvailable(ReminderOption.tenMinutesBefore) ||
      !_reminderAvailable(ReminderOption.oneHourBefore);

  @override
  void initState() {
    super.initState();
    // 历史任务可能存着已经太近的提前提醒，打开时直接落到第一档。
    if (!_reminderAvailable(_reminder)) _reminder = ReminderOption.atTime;
  }

  String _hourLabel(int i) => _use24h
      ? i.toString().padLeft(2, '0')
      : (i + 1).toString().padLeft(2, '0');

  void _setTime(TimeOfDay next) {
    setState(() {
      _time = next;
      // 滚轮把时间拉近之后，之前的提前量可能已经落到过去。
      if (!_reminderAvailable(_reminder)) {
        _reminder = ReminderOption.atTime;
      }
    });
  }

  void _setHour(int index) {
    final int hour = _use24h
        ? index
        : (index + 1) % 12 + (_periodIndex == 1 ? 12 : 0);
    _setTime(TimeOfDay(hour: hour, minute: _time.minute));
  }

  void _setMinute(int minute) =>
      _setTime(TimeOfDay(hour: _time.hour, minute: minute));

  void _setPeriod(int index) {
    final int hour = _time.hourOfPeriod % 12 + (index == 1 ? 12 : 0);
    _setTime(TimeOfDay(hour: hour, minute: _time.minute));
  }

  @override
  void dispose() {
    _hour.dispose();
    _minute.dispose();
    _period.dispose();
    super.dispose();
  }

  void _done() => Navigator.of(context).pop(
    TimeReminderValue(
      time: _time,
      durationMinutes: _duration,
      reminder: _reminderAvailable(_reminder)
          ? _reminder
          : ReminderOption.atTime,
      remindAtPlace: _place,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);

    return CaptureSheetScaffold(
      strings: s,
      title: s.captureTimeReminderTitle,
      onDone: _done,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _wheelCard(c),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              Text(
                s.captureDurationLabel,
                style: AppTextStyles.bodyLargeMedium.copyWith(
                  color: c.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                s.captureDurationRange(null, _time, _duration),
                style: AppTextStyles.bodySmallRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final int minutes in TimeReminderSheet.durations)
                _durationChip(minutes, s, c),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            s.captureRemindMe,
            style: AppTextStyles.bodyLargeMedium.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 10),
          CaptureRadioRow(
            label: s.captureReminderAt(_time),
            selected: _reminder == ReminderOption.atTime,
            onTap: () => setState(() => _reminder = ReminderOption.atTime),
          ),
          const SizedBox(height: 8),
          CaptureRadioRow(
            label: s.captureReminderTen,
            selected: _reminder == ReminderOption.tenMinutesBefore,
            enabled: _reminderAvailable(ReminderOption.tenMinutesBefore),
            onTap: () =>
                setState(() => _reminder = ReminderOption.tenMinutesBefore),
          ),
          const SizedBox(height: 8),
          CaptureRadioRow(
            label: s.captureReminderHour,
            selected: _reminder == ReminderOption.oneHourBefore,
            enabled: _reminderAvailable(ReminderOption.oneHourBefore),
            onTap: () =>
                setState(() => _reminder = ReminderOption.oneHourBefore),
          ),
          if (_hasUnavailableAdvance) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              s.captureReminderTooSoon,
              style: AppTextStyles.bodyMediumRegular.copyWith(
                color: c.textTertiary,
              ),
            ),
          ],
          const SizedBox(height: 18),
          _placeRow(s, c),
        ],
      ),
    );
  }

  Widget _wheelCard(AppSemanticColors c) {
    return Container(
      key: TimeReminderSheet.timeWheelKey,
      height: _itemExtent * 5,
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Stack(
        children: <Widget>[
          Center(
            child: IgnorePointer(
              child: Container(
                height: _itemExtent,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: c.bgSurface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
          ),
          Center(
            child: SizedBox(
              width: _use24h ? 180 : 260,
              child: Row(
                children: <Widget>[
                  Expanded(
                    flex: 3,
                    child: _wheel(
                      controller: _hour,
                      count: _hourCount,
                      label: _hourLabel,
                      onChanged: _setHour,
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: _wheel(
                      controller: _minute,
                      count: 60,
                      label: (int i) => i.toString().padLeft(2, '0'),
                      onChanged: _setMinute,
                    ),
                  ),
                  if (!_use24h)
                    Expanded(
                      flex: 3,
                      child: _wheel(
                        controller: _period,
                        count: 2,
                        label: (int i) => widget.strings.dayPeriods[i],
                        onChanged: _setPeriod,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int count,
    required String Function(int) label,
    required ValueChanged<int> onChanged,
  }) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return ListWheelScrollView.useDelegate(
      controller: controller,
      itemExtent: _itemExtent,
      diameterRatio: 1.6,
      perspective: 0.003,
      overAndUnderCenterOpacity: 0.35,
      physics: const FixedExtentScrollPhysics(),
      onSelectedItemChanged: onChanged,
      childDelegate: ListWheelChildBuilderDelegate(
        childCount: count,
        builder: (BuildContext context, int i) => Center(
          child: Text(
            label(i),
            maxLines: 1,
            style: AppTextStyles.numberMedium.copyWith(color: c.textPrimary),
          ),
        ),
      ),
    );
  }

  Widget _durationChip(int minutes, AppStrings s, AppSemanticColors c) {
    final bool selected = _duration == minutes;
    return Semantics(
      button: true,
      selected: selected,
      label: s.captureDurationShort(minutes),
      child: GestureDetector(
        onTap: () => setState(() => _duration = minutes),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: selected ? c.bgPrimary : c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: selected ? null : Border.all(color: c.borderStrong),
          ),
          // Wrap 给的是有界松约束，带 alignment 的 Container 会被拉满整行；
          // widthFactor: 1 让胶囊仍按文字宽度收缩。
          child: Center(
            widthFactor: 1,
            child: Text(
              s.captureDurationShort(minutes),
              style: AppTextStyles.bodyMediumMedium.copyWith(
                color: selected ? c.textOnPrimary : c.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _placeRow(AppStrings s, AppSemanticColors c) {
    return Semantics(
      button: true,
      selected: _place,
      label: s.captureReminderPlace,
      child: GestureDetector(
        key: TimeReminderSheet.placeRowKey,
        onTap: () => setState(() => _place = !_place),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _place ? c.bgSubtle : c.bgSurface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: c.borderSubtle),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.place_outlined,
                  size: 22,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      s.captureReminderPlace,
                      style: AppTextStyles.bodyLargeRegular.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.captureReminderPlaceBody,
                      style: AppTextStyles.bodyMediumRegular.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (_place)
                Icon(Icons.check_rounded, size: 22, color: c.textPrimary)
              else
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: c.borderStrong,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
