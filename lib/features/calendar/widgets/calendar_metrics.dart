import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';

/// 日历三视图共用的尺寸与配色规则。
///
/// 每小时 64（设计稿 E01：8 AM 到 9 AM 的网格线间距），左侧刻度列 56（设计稿
/// 62，按 384 逻辑宽等比收窄）。三个视图共用同一套常量，切视图时事件块的
/// 高度换算才不会出现「日视图 60、周视图 62」这种漂移。

/// 每小时对应的高度。
const double kHourHeight = 64;

/// E05 抽屉与 E04 卡片的统一圆角档位（设计稿 28）。
abstract class AppCalendarSheet {
  static const double radius = 28;
}

/// 左侧小时刻度列的宽度。
const double kLabelWidth = 56;

/// 第一根网格线相对网格原点的偏移（给顶部第一个刻度留出半行，避免被裁）。
const double kGridLead = 7;

/// 某小时网格线的 y。
double hourLineY(int index) => kGridLead + index * kHourHeight;

/// 从 `firstHour` 起算 [minutes] 分钟后的 y，事件块在此基础上再让 2px。
double minutesToY(int minutes) => kGridLead + minutes / 60 * kHourHeight + 2;

/// 块的底色 / 描边：日程灰底、专注黄底、任务白卡。
BoxDecoration blockDecoration(
  CalendarKind kind,
  AppSemanticColors c, {
  double radius = AppRadius.md,
}) => switch (kind) {
  CalendarKind.event => BoxDecoration(
    color: c.bgMuted,
    borderRadius: BorderRadius.circular(radius),
  ),
  CalendarKind.focus => BoxDecoration(
    color: c.highlightMarker,
    borderRadius: BorderRadius.circular(radius),
  ),
  CalendarKind.task => BoxDecoration(
    color: c.bgSurface,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: c.borderSubtle),
  ),
};

/// 块里标题的颜色：黄底用 `highlight/on-marker`，完成的任务降级成三级文字。
Color blockTitleColor(CalendarEntry entry, AppSemanticColors c) {
  if (entry.done) return c.textTertiary;
  if (entry.kind == CalendarKind.focus) return c.highlightOnMarker;
  return c.textPrimary;
}

/// 块的副标题：专注写时长、日程写地点、任务写「项目 · 优先级」。
String? entrySubtitle(AppStrings s, CalendarEntry entry) {
  switch (entry.kind) {
    case CalendarKind.focus:
      return s.calendarFocusMeta(entry.minutes);
    case CalendarKind.task:
      if (entry.projectKey == null) return null;
      final String project = s.calendarProject(entry.projectKey!);
      return entry.priority == null ? project : '$project · ${entry.priority}';
    case CalendarKind.event:
      return entry.placeKey == null ? null : s.calendarPlace(entry.placeKey!);
  }
}

/// 时间轴上的「今天」红线（E01 的 11:15 那根）。
///
/// [lineY] 是红线本身的位置；左侧 44×18 的时刻胶囊、10 的圆点都以它为中心。
class NowIndicator extends StatelessWidget {
  const NowIndicator({super.key, required this.label, required this.lineY});

  final String label;
  final double lineY;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Positioned(
      left: 0,
      right: 0,
      top: lineY - 9,
      height: 18,
      child: IgnorePointer(
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 18,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.bgDanger,
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
              child: Text(
                label,
                style: AppTextStyles.labelSmall.copyWith(
                  color: c.textOnPrimary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: c.bgDanger,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 2),
            Expanded(child: Container(height: 2, color: c.bgDanger)),
            const SizedBox(width: 2),
          ],
        ),
      ),
    );
  }
}
