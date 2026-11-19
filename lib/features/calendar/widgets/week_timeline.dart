import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/desktop_layout.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';
import 'package:anchor_app/features/calendar/widgets/calendar_metrics.dart';

/// E02 周视图：7 列 × 小时网格，事件压成 40 宽的窄块（只写标题）。
///
/// 列宽按可用宽度均分（384 宽下约 41），块高仍按 [kHourHeight] 换算，
/// 所以和日视图看到的是同一份时间比例。
class WeekTimeline extends StatefulWidget {
  const WeekTimeline({
    super.key,
    required this.store,
    required this.strings,
    required this.onOpen,
    required this.onSelectDay,
    this.bottomPadding = 0,
  });

  final CalendarStore store;
  final AppStrings strings;
  final ValueChanged<CalendarEntry> onOpen;
  final ValueChanged<DateTime> onSelectDay;
  final double bottomPadding;

  @override
  State<WeekTimeline> createState() => _WeekTimelineState();
}

class _WeekTimelineState extends State<WeekTimeline> {
  final ScrollController _scroll = ScrollController();
  bool _didAutoScroll = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToNow());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToNow() {
    if (_didAutoScroll || !mounted || !_scroll.hasClients) return;
    _didAutoScroll = true;
    final CalendarStore store = widget.store;
    final DateTime day = store.focusDate;
    final DateTime origin = DateTime(
      day.year,
      day.month,
      day.day,
      store.firstHour,
    );
    final double target = minutesToY(minutesBetween(origin, store.now)) - 140;
    _scroll.jumpTo(target.clamp(0, _scroll.position.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);
    final CalendarStore store = widget.store;
    final List<DateTime> days = weekDays(store.focusDate);
    final int hours = store.lastHour - store.firstHour;
    // 同样一帧只取一次，保证红线位置与「今天是哪一列」的判定用同一时刻。
    final DateTime now = store.now;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double colWidth = (constraints.maxWidth - kLabelWidth) / 7;
        final int? todayColumn = _todayColumn(days, now);
        final bool hasAllDay = days.any(
          (DateTime day) => store.allDayOn(day).isNotEmpty,
        );

        // 每一列都以「当天 8:00」为纵坐标原点：如果把 origin 固定成周一，
        // 周二以后的块会被算成隔了一整天，落到可视区外面（整列看起来是空的）。
        double yOf(DateTime moment) {
          final DateTime dayOrigin = DateTime(
            moment.year,
            moment.month,
            moment.day,
            store.firstHour,
          );
          return minutesToY(minutesBetween(dayOrigin, moment));
        }

        return Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                const SizedBox(width: kLabelWidth),
                for (final DateTime day in days)
                  SizedBox(
                    width: colWidth,
                    child: _DayHeader(
                      day: day,
                      strings: s,
                      colors: c,
                      selected: isSameDay(day, store.focusDate),
                      onTap: () => widget.onSelectDay(day),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (hasAllDay) ...<Widget>[
              _AllDayRow(
                days: days,
                store: store,
                strings: s,
                colors: c,
                colWidth: colWidth,
                onSelectDay: widget.onSelectDay,
              ),
              const SizedBox(height: 4),
            ],
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: EdgeInsets.only(bottom: widget.bottomPadding),
                child: SizedBox(
                  height: hours * kHourHeight + 24,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      for (int i = 0; i < hours; i++) ...<Widget>[
                        Positioned(
                          left: 0,
                          top: i * kHourHeight,
                          width: kLabelWidth - 6,
                          child: Text(
                            s.calendarHourShort(store.firstHour + i),
                            style: AppTextStyles.labelSmall.copyWith(
                              color: c.textTertiary,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        Positioned(
                          left: kLabelWidth,
                          right: 0,
                          top: hourLineY(i),
                          height: 1,
                          child: ColoredBox(color: c.borderSubtle),
                        ),
                      ],
                      for (int d = 0; d < days.length; d++)
                        for (final CalendarEntry entry in store.entriesOn(
                          days[d],
                        ))
                          Positioned(
                            left: kLabelWidth + d * colWidth + 1,
                            width: math.max(18, colWidth - 2),
                            top: yOf(entry.start).clamp(0, double.infinity),
                            height: math.max(
                              20,
                              entry.minutes / 60 * kHourHeight - 2,
                            ),
                            child: _WeekBlock(
                              entry: entry,
                              strings: s,
                              colors: c,
                              onTap: () => widget.onOpen(entry),
                            ),
                          ),
                      // 今天那一列画红线（设计稿只在选中列里有），位置随手机时间走。
                      if (todayColumn != null)
                        Positioned(
                          key: const Key('calendar_now_line_week'),
                          left: kLabelWidth + todayColumn * colWidth + 1,
                          width: math.max(18, colWidth - 2),
                          top: yOf(now),
                          height: 2,
                          child: ColoredBox(color: c.bgDanger),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  int? _todayColumn(List<DateTime> days, DateTime now) {
    final CalendarStore store = widget.store;
    if (!isSameDay(weekStart(now), weekStart(store.focusDate))) return null;
    if (now.hour < store.firstHour || now.hour >= store.lastHour) {
      return null;
    }
    for (int i = 0; i < days.length; i++) {
      if (isSameDay(days[i], now)) return i;
    }
    return null;
  }
}

/// 列头的 `M 10`：选中日反白。
class _DayHeader extends StatelessWidget {
  const _DayHeader({
    required this.day,
    required this.strings,
    required this.colors,
    required this.selected,
    required this.onTap,
  });

  final DateTime day;
  final AppStrings strings;
  final AppSemanticColors colors;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key('calendar_week_col_${day.year}_${day.month}_${day.day}'),
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 46,
        margin: const EdgeInsets.symmetric(horizontal: 1),
        decoration: BoxDecoration(
          color: selected ? colors.bgPrimary : null,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              strings.weekdayLetter(day.weekday),
              style: AppTextStyles.labelSmall.copyWith(
                color: selected ? colors.textOnPrimary : colors.textSecondary,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${day.day}',
              style: AppTextStyles.labelSmall.copyWith(
                color: selected ? colors.textOnPrimary : colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 周视图里的「全天」行：把只有日期、没有时间的任务显示在网格上方。
class _AllDayRow extends StatelessWidget {
  const _AllDayRow({
    required this.days,
    required this.store,
    required this.strings,
    required this.colors,
    required this.colWidth,
    required this.onSelectDay,
  });

  final List<DateTime> days;
  final CalendarStore store;
  final AppStrings strings;
  final AppSemanticColors colors;
  final double colWidth;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: Row(
        children: <Widget>[
          SizedBox(
            width: kLabelWidth - 6,
            child: Text(
              strings.calendarAllDay,
              style: AppTextStyles.labelSmall.copyWith(
                color: colors.textTertiary,
                fontSize: 11,
              ),
            ),
          ),
          for (final DateTime day in days)
            SizedBox(
              width: colWidth,
              child: Builder(
                builder: (BuildContext context) {
                  final List<CalendarEntry> allDay = store.allDayOn(day);
                  if (allDay.isEmpty) return const SizedBox.shrink();
                  final CalendarEntry first = allDay.first;
                  return GestureDetector(
                    key: Key(
                      'calendar_week_all_day_${day.year}_${day.month}_${day.day}',
                    ),
                    onTap: () => onSelectDay(day),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: colors.bgSurface,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(color: colors.borderSubtle),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        allDay.length > 1
                            ? '${first.title} +${allDay.length - 1}'
                            : first.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.captionMicro.copyWith(
                          color: first.done
                              ? colors.textTertiary
                              : colors.textPrimary,
                          decoration: first.done
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: colors.textTertiary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// 周视图里的窄块：只有标题，10/600。
class _WeekBlock extends StatelessWidget {
  const _WeekBlock({
    required this.entry,
    required this.strings,
    required this.colors,
    required this.onTap,
  });

  final CalendarEntry entry;
  final AppStrings strings;
  final AppSemanticColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // 桌面列宽约 100px：标题放大到 13 号，块高够（30px 及以上）就排两行，
    // 实在放不下再省略；手机端列窄块矮，维持单行不变。
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool desktop = isDesktopPlatform;
        final bool twoLines = desktop && constraints.maxHeight >= 30;
        return GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            decoration: blockDecoration(
              entry.kind,
              colors,
              radius: AppRadius.sm,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: desktop ? 4 : 3,
              vertical: twoLines ? 2 : 3,
            ),
            child: Text(
              entry.title,
              maxLines: twoLines ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.captionMicro.copyWith(
                color: blockTitleColor(entry, colors),
                fontSize: desktop ? 13 : null,
                height: desktop ? 1 : null,
                letterSpacing: desktop ? 0 : null,
              ),
            ),
          ),
        );
      },
    );
  }
}
