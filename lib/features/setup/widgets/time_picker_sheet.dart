import 'package:anchor_app/widgets/anchor_sheet.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// A09 的底部时间抽屉：iOS 风格的滚轮，左边小时、右边分钟，
/// 12 小时制（英文）多一列上午 / 下午，24 小时制（中文）只有两列。
///
/// 交互与系统时间选择器一致：滚动实时改值，点「完成」回写；
/// 点遮罩或返回键则返回 null，调用方保持原值。
class TimePickerSheet extends StatefulWidget {
  const TimePickerSheet({
    super.key,
    required this.title,
    required this.value,
    required this.strings,
  });

  /// 每格高度；滚轮高度取 5 格，中心格就是选中值。
  static const double itemExtent = 40;
  static const double wheelHeight = itemExtent * 5;
  static const double sheetHeight = 360;

  static const Key sheetKey = Key('time_picker_sheet');
  static const Key hourKey = Key('time_picker_hour');
  static const Key minuteKey = Key('time_picker_minute');
  static const Key periodKey = Key('time_picker_period');
  static const Key valueKey = Key('time_picker_value');
  static const Key confirmKey = Key('time_picker_confirm');

  final String title;
  final TimeOfDay value;
  final AppStrings strings;

  static Future<TimeOfDay?> show(
    BuildContext context, {
    required String title,
    required TimeOfDay value,
    required AppStrings strings,
  }) {
    return AnchorSheet.showAdaptive<TimeOfDay>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x66000000),
      builder: (BuildContext _) =>
          TimePickerSheet(title: title, value: value, strings: strings),
    );
  }

  @override
  State<TimePickerSheet> createState() => _TimePickerSheetState();
}

class _TimePickerSheetState extends State<TimePickerSheet> {
  late TimeOfDay _value = widget.value;

  late final FixedExtentScrollController _hour = FixedExtentScrollController(
    initialItem: _hourIndex,
  );
  late final FixedExtentScrollController _minute = FixedExtentScrollController(
    initialItem: _value.minute,
  );
  late final FixedExtentScrollController _period = FixedExtentScrollController(
    initialItem: _periodIndex,
  );

  bool get _use24h => widget.strings.uses24Hour;

  /// 24 小时制 24 格，12 小时制 12 格（显示 1–12）。
  int get _hourCount => _use24h ? 24 : 12;

  int get _periodIndex => _value.period == DayPeriod.pm ? 1 : 0;

  /// 12 小时制滚轮显示 1–12，下标 = 显示值 - 1，所以 12 点落到下标 11。
  int get _hourIndex => _use24h
      ? _value.hour
      : (_value.hourOfPeriod == 0 ? 12 : _value.hourOfPeriod) - 1;

  String _hourLabel(int i) => _use24h
      ? i.toString().padLeft(2, '0')
      : (i + 1).toString().padLeft(2, '0');

  String _minuteLabel(int i) => i.toString().padLeft(2, '0');

  void _setHour(int index) {
    // (index + 1) % 12：显示 12 点 → 0 点，其余原样；再按上午 / 下午加 12。
    final int hour = _use24h
        ? index
        : (index + 1) % 12 + (_periodIndex == 1 ? 12 : 0);
    setState(() => _value = TimeOfDay(hour: hour, minute: _value.minute));
  }

  void _setMinute(int minute) =>
      setState(() => _value = TimeOfDay(hour: _value.hour, minute: minute));

  void _setPeriod(int index) {
    // hourOfPeriod 的 12 点要折回 0，否则 12 AM 切下午会算出 24 点。
    final int hour = _value.hourOfPeriod % 12 + (index == 1 ? 12 : 0);
    setState(() => _value = TimeOfDay(hour: hour, minute: _value.minute));
  }

  @override
  void dispose() {
    _hour.dispose();
    _minute.dispose();
    _period.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    // 抽屉高度固定 360，矮屏按屏高 62% 收窄。
    final double height = math.min(
      TimePickerSheet.sheetHeight,
      MediaQuery.sizeOf(context).height * 0.62,
    );

    return Container(
      key: TimePickerSheet.sheetKey,
      height: height,
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      child: Column(
        children: <Widget>[
          // 顶部指示条：纯视觉提示，说明这是从下往上出的抽屉。
          Container(
            margin: const EdgeInsets.only(top: 8),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: c.bgMuted,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headingH5.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ),
                // 右侧胶囊实时显示滚动结果，和系统时间选择器一致。
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: c.bgSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    widget.strings.time(_value),
                    key: TimePickerSheet.valueKey,
                    style: AppTextStyles.labelMediumSemiBold.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: c.borderSubtle),
          SizedBox(
            height: TimePickerSheet.wheelHeight,
            child: Stack(
              children: <Widget>[
                // 几列共用一条选中条，滚动时位置不动，视觉上是一整条。
                Center(
                  child: IgnorePointer(
                    child: Container(
                      height: TimePickerSheet.itemExtent,
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: c.bgSubtle,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                  ),
                ),
                // 列宽收窄并居中：小时与分钟贴近，视觉上像系统选择器；
                // 选中条仍是整条通栏，滚动时不动。
                Center(
                  child: SizedBox(
                    width: _use24h ? 200 : 280,
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          flex: 3,
                          child: _wheel(
                            key: TimePickerSheet.hourKey,
                            controller: _hour,
                            count: _hourCount,
                            label: _hourLabel,
                            onChanged: _setHour,
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: _wheel(
                            key: TimePickerSheet.minuteKey,
                            controller: _minute,
                            count: 60,
                            label: _minuteLabel,
                            onChanged: _setMinute,
                          ),
                        ),
                        if (!_use24h)
                          Expanded(
                            flex: 3,
                            child: _wheel(
                              key: TimePickerSheet.periodKey,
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
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: Material(
                color: c.bgPrimary,
                borderRadius: BorderRadius.circular(AppRadius.full),
                child: InkWell(
                  key: TimePickerSheet.confirmKey,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  onTap: () => Navigator.of(context).pop(_value),
                  child: Center(
                    child: Text(
                      widget.strings.done,
                      style: AppTextStyles.labelLarge.copyWith(
                        color: c.textOnPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(height: MediaQuery.paddingOf(context).bottom),
        ],
      ),
    );
  }

  /// 一列滚轮。`overAndUnderCenterOpacity` 让远离中心的格淡出，做出 iOS 的纵深感。
  Widget _wheel({
    required Key key,
    required FixedExtentScrollController controller,
    required int count,
    required String Function(int) label,
    required ValueChanged<int> onChanged,
  }) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return ListWheelScrollView.useDelegate(
      key: key,
      controller: controller,
      itemExtent: TimePickerSheet.itemExtent,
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
}
