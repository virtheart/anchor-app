import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';
import 'package:anchor_app/features/calendar/widgets/calendar_metrics.dart';

/// E03 月视图：正确的月网格（周一起算、相邻月补位）+ 选中日的议程。
///
/// 网格用 [monthCells] 生成，行数按真实周数走（5 行就 5 行），
/// 不会出现固定 6 行多出一整排空格的情况。
class MonthBoard extends StatelessWidget {
  const MonthBoard({
    super.key,
    required this.store,
    required this.strings,
    required this.onSelectDay,
    required this.onOpen,
    this.bottomPadding = 0,
  });

  final CalendarStore store;
  final AppStrings strings;
  final ValueChanged<DateTime> onSelectDay;
  final ValueChanged<CalendarEntry> onOpen;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<DateTime> cells = monthCells(store.focusDate);
    final int rows = cells.length ~/ 7;
    final List<CalendarEntry> agenda = store.dayEntries(store.focusDate);
    final int tasks = store.countOn(store.focusDate);

    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            height: 24,
            child: Row(
              children: <Widget>[
                for (int i = 0; i < 7; i++)
                  Expanded(
                    child: Center(
                      child: Text(
                        strings.weekdayLetter(i + 1),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: c.textTertiary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (int r = 0; r < rows; r++)
            SizedBox(
              height: 48,
              child: Row(
                children: <Widget>[
                  for (int d = 0; d < 7; d++)
                    Expanded(
                      child: _MonthCell(
                        day: cells[r * 7 + d],
                        month: store.focusDate.month,
                        title: strings.calendarDayTitle(cells[r * 7 + d]),
                        selected: isSameDay(cells[r * 7 + d], store.focusDate),
                        isToday: isSameDay(cells[r * 7 + d], store.today),
                        tones: store.tonesOn(cells[r * 7 + d]),
                        onTap: () => onSelectDay(cells[r * 7 + d]),
                        colors: c,
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  strings.calendarDayTitle(store.focusDate),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                strings.calendarTaskCount(tasks),
                style: AppTextStyles.bodySmallMedium.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (agenda.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20),
              alignment: Alignment.center,
              child: Text(
                strings.calendarNothingScheduled,
                style: AppTextStyles.bodySmallMedium.copyWith(
                  color: c.textTertiary,
                ),
              ),
            )
          else
            for (int i = 0; i < agenda.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 8),
              _AgendaCard(
                entry: agenda[i],
                strings: strings,
                colors: c,
                onTap: () => onOpen(agenda[i]),
              ),
            ],
        ],
      ),
    );
  }
}

/// 月网格里的一格：32×32 的日期圆（选中反白、今天描边）+ 下方来源色点。
class _MonthCell extends StatelessWidget {
  const _MonthCell({
    required this.day,
    required this.month,
    required this.title,
    required this.selected,
    required this.isToday,
    required this.tones,
    required this.onTap,
    required this.colors,
  });

  final DateTime day;
  final int month;
  final String title;
  final bool selected;
  final bool isToday;
  final List<CalendarTone> tones;
  final VoidCallback onTap;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    final bool inMonth = day.month == month;
    final bool weekend = day.weekday >= DateTime.saturday;
    final Color numberColor = selected
        ? colors.textOnPrimary
        : !inMonth
        ? colors.textDisabled
        : weekend
        ? colors.textSecondary
        : colors.textPrimary;

    return Semantics(
      button: true,
      selected: selected,
      label: title,
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('calendar_cell_${day.year}_${day.month}_${day.day}'),
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? colors.bgPrimary : null,
                shape: BoxShape.circle,
                border: !selected && isToday
                    ? Border.all(color: colors.borderStrong, width: 1.5)
                    : null,
              ),
              child: Text(
                '${day.day}',
                style: AppTextStyles.labelSmall.copyWith(color: numberColor),
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 4,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  for (int i = 0; i < tones.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 3),
                    Container(
                      width: 4,
                      height: 4,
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
    );
  }
}

/// 选中日的议程卡：左侧竖条 + 标题 + 时间（设计稿 62 高、圆角 20）。
class _AgendaCard extends StatelessWidget {
  const _AgendaCard({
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
    final String? subtitle = entrySubtitle(strings, entry);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: colors.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 4,
              height: 32,
              decoration: BoxDecoration(
                color: colors.textPrimary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    entry.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelMedium.copyWith(
                      // 议程卡是普通白/深色卡面，不是黄色专注块，所以不能用
                      // `blockTitleColor`（它给专注块返的是深墨色，深色模式下
                      // 会变成黑字压黑底看不见）。
                      color: entry.done
                          ? colors.textTertiary
                          : colors.textPrimary,
                      decoration: entry.done
                          ? TextDecoration.lineThrough
                          : null,
                      decorationColor: colors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.allDay
                        ? (subtitle == null
                              ? strings.calendarAllDay
                              : '${strings.calendarAllDay} · $subtitle')
                        : (subtitle == null
                              ? strings.calendarTimeRange(
                                  entry.start,
                                  entry.minutes,
                                )
                              : '${strings.calendarTimeRange(entry.start, entry.minutes)}'
                                    ' · $subtitle'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.captionMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
