import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';
import 'package:anchor_app/features/calendar/widgets/calendar_metrics.dart';

/// E01 的周日期条：`Mon 10 / Tue 11 / …`，选中日反白、每格下面一行来源色点。
///
/// 点某一天 = 把日视图切到那天（不跳页，选中态在原地变）。
class CalendarWeekStrip extends StatelessWidget {
  const CalendarWeekStrip({
    super.key,
    required this.store,
    required this.strings,
    required this.onSelect,
  });

  final CalendarStore store;
  final AppStrings strings;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<DateTime> days = weekDays(store.focusDate);
    return SizedBox(
      height: 69,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          for (final DateTime day in days)
            _DayCell(
              key: Key('calendar_day_${day.year}_${day.month}_${day.day}'),
              day: day,
              strings: strings,
              selected: isSameDay(day, store.focusDate),
              isToday: isSameDay(day, store.today),
              tones: store.tonesOn(day),
              onTap: () => onSelect(day),
              colors: c,
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.day,
    required this.strings,
    required this.selected,
    required this.isToday,
    required this.tones,
    required this.onTap,
    required this.colors,
  });

  final DateTime day;
  final AppStrings strings;
  final bool selected;
  final bool isToday;
  final List<CalendarTone> tones;
  final VoidCallback onTap;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    final Color fg = selected ? colors.textOnPrimary : colors.textPrimary;
    final Color sub = selected ? colors.textOnPrimary : colors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: strings.calendarDayTitle(day),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 44,
          height: 69,
          decoration: BoxDecoration(
            color: selected ? colors.bgPrimary : null,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: !selected && isToday
                ? Border.all(color: colors.borderStrong)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                strings.weekdayShort(day),
                maxLines: 1,
                style: AppTextStyles.labelSmall.copyWith(
                  color: sub,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${day.day}',
                style: AppTextStyles.numberSmall.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 5,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    for (int i = 0; i < tones.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(width: 3),
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: selected && tones[i] == CalendarTone.ink
                              ? colors.textOnPrimary
                              : tones[i].colorOf(colors),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// E01 日视图：8:00 起的时间轴 + 事件块 + 今天红线 + 拖拽落位。
///
/// 交互：
///   - 点事件 / 专注块 → E04 详情；点任务块 → 勾选完成（长按进详情）
///   - 点「昨天遗留的 N 个快任务」→ E05 待安排抽屉
///   - 待安排卡片拖到空的整点格 → 落位（占用格收不到拖拽事件，天然拒绝重叠）
class DayTimeline extends StatefulWidget {
  const DayTimeline({
    super.key,
    required this.store,
    required this.strings,
    required this.onOpen,
    required this.onToggleTask,
    required this.onOpenUnscheduled,
    required this.hover,
    this.bottomPadding = 0,
  });

  final CalendarStore store;
  final AppStrings strings;
  final ValueChanged<CalendarEntry> onOpen;
  final Future<void> Function(CalendarEntry) onToggleTask;
  final VoidCallback onOpenUnscheduled;

  /// 拖拽落位时悬停的时刻，供拖拽浮层显示「Slot time」。
  final ValueNotifier<DateTime?> hover;
  final double bottomPadding;

  @override
  State<DayTimeline> createState() => _DayTimelineState();
}

class _DayTimelineState extends State<DayTimeline> {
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

  /// 打开页面时滚到「现在」上方一小时左右，避免一进来只看到凌晨。
  void _scrollToNow() {
    if (_didAutoScroll || !mounted || !_scroll.hasClients) return;
    _didAutoScroll = true;
    final CalendarStore store = widget.store;
    if (!isSameDay(store.now, store.focusDate)) return;
    final double target =
        minutesToY(minutesBetween(_dayStart(store.firstHour), store.now)) - 140;
    _scroll.jumpTo(target.clamp(0, _scroll.position.maxScrollExtent));
  }

  DateTime _dayStart(int hour) {
    final DateTime day = widget.store.focusDate;
    return DateTime(day.year, day.month, day.day, hour);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);
    final CalendarStore store = widget.store;
    final int hours = store.lastHour - store.firstHour;
    // 一帧里只取一次「现在」：标签与红线必须用同一个时刻，跨分钟边界时
    // 才不会出现「09:59 的胶囊配 10:00 的线」。
    final DateTime now = store.now;
    final List<CalendarEntry> allDay = store.allDayOn(store.focusDate);

    return Column(
      children: <Widget>[
        if (allDay.isNotEmpty)
          _AllDayStrip(
            entries: allDay,
            strings: s,
            colors: c,
            onToggle: widget.onToggleTask,
            onOpen: widget.onOpen,
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double height = hours * kHourHeight + 24;
              final DateTime dayStart = _dayStart(store.firstHour);
              final List<CalendarEntry> entries = store.entriesOn(
                store.focusDate,
              );
              final int trayCount = store.backlog.length;
              final DateTime? traySlot = trayCount == 0 ? null : _traySlot();

              return SingleChildScrollView(
                controller: _scroll,
                padding: EdgeInsets.only(bottom: widget.bottomPadding),
                child: SizedBox(
                  width: constraints.maxWidth,
                  height: height,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      for (int i = 0; i < hours; i++)
                        _HourSlot(
                          index: i,
                          hour: store.firstHour + i,
                          day: store.focusDate,
                          strings: s,
                          colors: c,
                          hover: widget.hover,
                          onDrop: _drop,
                        ),
                      if (traySlot != null)
                        Positioned(
                          left: kLabelWidth,
                          right: 0,
                          top: minutesToY(minutesBetween(dayStart, traySlot)),
                          height: 30,
                          child: _TrayBlock(
                            label: s.calendarUnscheduledCount(trayCount),
                            onTap: widget.onOpenUnscheduled,
                            colors: c,
                          ),
                        ),
                      for (final CalendarEntry entry in entries)
                        Positioned(
                          left: kLabelWidth,
                          right: 0,
                          top: minutesToY(
                            minutesBetween(dayStart, entry.start),
                          ),
                          height: math.max(
                            28,
                            entry.minutes / 60 * kHourHeight - 3,
                          ),
                          child: _EntryBlock(
                            entry: entry,
                            strings: s,
                            colors: c,
                            onTap: () => unawaited(widget.onToggleTask(entry)),
                            onLongPress: () => widget.onOpen(entry),
                          ),
                        ),
                      if (isSameDay(now, store.focusDate) &&
                          now.hour >= store.firstHour &&
                          now.hour < store.lastHour)
                        NowIndicator(
                          key: const Key('calendar_now_indicator'),
                          label: s.calendarTime(now),
                          lineY: minutesToY(minutesBetween(dayStart, now)) - 2,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// 快任务条落在第一个空着的半小时格（默认 9:30，与设计稿一致）。
  DateTime _traySlot() {
    final DateTime day = widget.store.focusDate;
    DateTime candidate = DateTime(
      day.year,
      day.month,
      day.day,
      widget.store.firstHour + 1,
      30,
    );
    for (int i = 0; i < 16; i++) {
      if (widget.store.slotFree(candidate, 30)) return candidate;
      candidate = candidate.add(const Duration(minutes: 30));
    }
    return candidate;
  }

  Future<void> _drop(String id, DateTime slot) async {
    final bool ok;
    try {
      ok = await widget.store.scheduleAt(id, slot);
    } catch (_) {
      widget.hover.value = null;
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(widget.strings.networkErrorTitle)));
      return;
    }
    widget.hover.value = null;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? widget.strings.calendarScheduledAt(
                  widget.strings.calendarTime(slot),
                )
              : widget.strings.calendarSlotTaken,
        ),
      ),
    );
  }
}

/// 一小时一格：左侧刻度、一条细分隔线，右侧整块是可落位的 [DragTarget]。
class _HourSlot extends StatelessWidget {
  const _HourSlot({
    required this.index,
    required this.hour,
    required this.day,
    required this.strings,
    required this.colors,
    required this.hover,
    required this.onDrop,
  });

  final int index;
  final int hour;
  final DateTime day;
  final AppStrings strings;
  final AppSemanticColors colors;
  final ValueNotifier<DateTime?> hover;
  final Future<void> Function(String id, DateTime slot) onDrop;

  DateTime get slot => DateTime(day.year, day.month, day.day, hour);

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      top: index * kHourHeight,
      height: kHourHeight,
      child: Stack(
        children: <Widget>[
          Positioned(
            left: 0,
            top: 0,
            width: kLabelWidth,
            child: Text(
              strings.calendarHourLabel(hour),
              style: AppTextStyles.labelSmall.copyWith(
                color: colors.textTertiary,
                fontSize: 11,
              ),
            ),
          ),
          Positioned(
            left: kLabelWidth,
            right: 0,
            top: kGridLead,
            height: 1,
            child: ColoredBox(color: colors.borderSubtle),
          ),
          Positioned(
            left: kLabelWidth,
            right: 0,
            top: 0,
            bottom: 0,
            child: DragTarget<String>(
              key: Key('calendar_slot_$hour'),
              onWillAcceptWithDetails: (DragTargetDetails<String> details) {
                hover.value = slot;
                return true;
              },
              onMove: (DragTargetDetails<String> details) => hover.value = slot,
              onLeave: (String? data) => hover.value = null,
              onAcceptWithDetails: (DragTargetDetails<String> details) =>
                  unawaited(onDrop(details.data, slot)),
              builder:
                  (
                    BuildContext ctx,
                    List<String?> candidate,
                    List<dynamic> rejected,
                  ) {
                    if (candidate.isEmpty) return const SizedBox.expand();
                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: colors.bgSubtle,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: colors.textPrimary,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        '${strings.calendarDropHere} · ${strings.calendarTime(slot)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.textPrimary,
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

/// 时间轴上的一个块。
class _EntryBlock extends StatelessWidget {
  const _EntryBlock({
    required this.entry,
    required this.strings,
    required this.colors,
    required this.onTap,
    required this.onLongPress,
  });

  final CalendarEntry entry;
  final AppStrings strings;
  final AppSemanticColors colors;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double h = constraints.maxHeight;
        final bool compact = h < 44;
        // 桌面窗口里时间轴很宽，但 1 小时的块只有约 66 高：
        // 标题放大到 16 并允许两行，第三行起才用省略号；副标题要让位给换行。
        final bool showSubtitle = h >= (compact ? 52 : 90);
        final String? subtitle = entrySubtitle(strings, entry);
        return GestureDetector(
          onTap: onTap,
          onLongPress: onLongPress,
          behavior: HitTestBehavior.opaque,
          child: Container(
            key: Key('calendar_entry_${entry.id}'),
            decoration: blockDecoration(entry.kind, colors),
            padding: EdgeInsets.symmetric(
              horizontal: 10,
              vertical: compact ? 3 : 8,
            ),
            child: Row(
              crossAxisAlignment: compact
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: <Widget>[
                _TaskDot(done: entry.done, colors: colors),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisAlignment: compact
                        ? MainAxisAlignment.center
                        : MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        entry.title,
                        // 矮块（30/45 分钟）只放一行；够高的块放两行，超出才省略。
                        maxLines: h >= 64 ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: blockTitleColor(entry, colors),
                          fontSize: 16,
                          height: compact ? 18 / 16 : 22 / 16,
                          fontWeight: FontWeight.w600,
                          decoration: entry.done
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: colors.textTertiary,
                        ),
                      ),
                      if (!compact &&
                          showSubtitle &&
                          subtitle != null) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.captionRegular.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 当天只有日期、没有时间的任务：横向排一行，点击完成、长按进详情。
class _AllDayStrip extends StatelessWidget {
  const _AllDayStrip({
    required this.entries,
    required this.strings,
    required this.colors,
    required this.onToggle,
    required this.onOpen,
  });

  final List<CalendarEntry> entries;
  final AppStrings strings;
  final AppSemanticColors colors;
  final Future<void> Function(CalendarEntry) onToggle;
  final ValueChanged<CalendarEntry> onOpen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: kLabelWidth,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                strings.calendarAllDay,
                style: AppTextStyles.labelSmall.copyWith(
                  color: colors.textTertiary,
                  fontSize: 11,
                ),
              ),
            ),
          ),
          Expanded(
            child: SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: entries.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (BuildContext context, int index) {
                  final CalendarEntry entry = entries[index];
                  return GestureDetector(
                    key: Key('calendar_all_day_${entry.id}'),
                    onTap: () => unawaited(onToggle(entry)),
                    onLongPress: () => onOpen(entry),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 220),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: colors.bgSurface,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.borderSubtle),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          _TaskDot(done: entry.done, colors: colors),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              entry.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.labelMedium.copyWith(
                                color: entry.done
                                    ? colors.textTertiary
                                    : colors.textPrimary,
                                decoration: entry.done
                                    ? TextDecoration.lineThrough
                                    : null,
                                decorationColor: colors.textTertiary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 任务块的勾选圆点。
class _TaskDot extends StatelessWidget {
  const _TaskDot({required this.done, required this.colors});

  final bool done;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: done ? colors.bgPrimary : null,
        shape: BoxShape.circle,
        border: done
            ? null
            : Border.all(color: colors.borderStrong, width: 1.5),
      ),
      child: done
          ? Icon(Icons.check, size: 11, color: colors.textOnPrimary)
          : null,
    );
  }
}

/// 「昨天遗留的 N 个快任务」条：点开 E05 的待安排抽屉。
class _TrayBlock extends StatelessWidget {
  const _TrayBlock({
    required this.label,
    required this.onTap,
    required this.colors,
  });

  final String label;
  final VoidCallback onTap;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('calendar_unscheduled_tray'),
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          color: colors.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: colors.borderSubtle),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          children: <Widget>[
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: colors.bgPrimary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelMedium.copyWith(
                  color: colors.textTertiary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
