import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';
import 'package:anchor_app/features/calendar/widgets/calendar_metrics.dart';

/// E05 的待安排抽屉：从日期视图底部升起，把任务拖到空闲时段即排期。
///
/// 它不是独立路由 —— 拖拽要能「穿过」抽屉落到后面的时间轴上，只有和网格
/// 待在同一个 `Stack` 里才收得到 `DragTarget` 回调，所以做成页面内的浮层。
/// 卡片除了拖，也可以直接点：自动排到当天第一个空闲整点（不方便拖拽时的兜底）。
class UnscheduledSheet extends StatelessWidget {
  const UnscheduledSheet({
    super.key,
    required this.store,
    required this.strings,
    required this.hover,
    required this.onClose,
    required this.onSchedule,
  });

  final CalendarStore store;
  final AppStrings strings;

  /// 拖拽中悬停的时刻，拖拽浮层右侧显示「2:00 PM」。
  final ValueNotifier<DateTime?> hover;
  final VoidCallback onClose;
  final void Function(CalendarEntry entry) onSchedule;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<CalendarEntry> items = store.backlog;

    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppCalendarSheet.radius),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF14161C).withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Grabber 兼做关闭：设计稿没有关闭按钮，下滑或点它收起。
          GestureDetector(
            key: const Key('calendar_sheet_close'),
            onTap: onClose,
            onVerticalDragEnd: (DragEndDetails d) {
              if ((d.primaryVelocity ?? 0) > 0) onClose();
            },
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              height: 20,
              width: double.infinity,
              child: Center(
                child: Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: c.borderStrong,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  strings.calendarUnscheduled,
                  style: AppTextStyles.headingH5.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
              Text(
                strings.calendarDragHint,
                style: AppTextStyles.bodySmallMedium.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 66,
            child: items.isEmpty
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      strings.calendarNothingScheduled,
                      style: AppTextStyles.bodySmallMedium.copyWith(
                        color: c.textTertiary,
                      ),
                    ),
                  )
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (BuildContext ctx, int i) => _UnscheduledCard(
                      entry: items[i],
                      strings: strings,
                      colors: c,
                      hover: hover,
                      onTap: () => onSchedule(items[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// 抽屉里的一张卡：来源色点 + 时长 + 标题，可拖。
class _UnscheduledCard extends StatelessWidget {
  const _UnscheduledCard({
    required this.entry,
    required this.strings,
    required this.colors,
    required this.hover,
    required this.onTap,
  });

  final CalendarEntry entry;
  final AppStrings strings;
  final AppSemanticColors colors;
  final ValueNotifier<DateTime?> hover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Widget card = Container(
      width: 116,
      // 设计稿 116x66：12 上 + 16 行 + 6 间隔 + 20 标题 + 12 下 = 66。
      // Flutter 的 1px 描边占掉上下各 1px，所以纵向内边距收成 11 才不溢出。
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: entry.tone.colorOf(colors),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                strings.calendarDurationShort(entry.minutes),
                style: AppTextStyles.captionMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // 设计稿卡片 116x66，标题只占一行（12+16+6+20+12 = 66），
          // 多行会在这个固定高度里溢出，所以超出即省略号。
          Text(
            strings.calendarEntryTitle(entry.titleKey),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
        ],
      ),
    );

    return Draggable<String>(
      key: Key('calendar_unscheduled_${entry.id}'),
      data: entry.id,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      onDragStarted: () => hover.value = null,
      onDragEnd: (_) => hover.value = null,
      feedback: _DragFeedback(
        title: strings.calendarEntryTitle(entry.titleKey),
        strings: strings,
        colors: colors,
        hover: hover,
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: card),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: card,
      ),
    );
  }
}

/// 拖拽时跟着手指的浮层：标题 + 当前悬停的时刻（设计稿的 `Slot time`）。
class _DragFeedback extends StatelessWidget {
  const _DragFeedback({
    required this.title,
    required this.strings,
    required this.colors,
    required this.hover,
  });

  final String title;
  final AppStrings strings;
  final AppSemanticColors colors;
  final ValueNotifier<DateTime?> hover;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 284,
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: colors.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: const Color(0xFF14161C).withValues(alpha: 0.16),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: colors.borderStrong, width: 1.5),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ),
            ValueListenableBuilder<DateTime?>(
              valueListenable: hover,
              builder: (BuildContext ctx, DateTime? slot, Widget? _) => Text(
                slot == null ? '' : strings.calendarTime(slot),
                style: AppTextStyles.bodySmallMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
