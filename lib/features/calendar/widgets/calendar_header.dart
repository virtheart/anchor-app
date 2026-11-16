import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// E01–E03 共用的标题行：月份（可点，弹视图菜单）+ 搜索 + 今天。
///
/// 设计稿 40 高：标题 24/600，右侧 40 圆钮 + 8 间距 + 68×40 的 Today 胶囊。
/// 月份后面带 `chevron-down` 表示可点 —— 日视图没有视图切换条（设计稿 E01
/// 就是周条），所以「切到周 / 月」「回到今天」「规划下周」都收在这个菜单里。
class CalendarHeader extends StatelessWidget {
  const CalendarHeader({
    super.key,
    required this.title,
    required this.onMenu,
    required this.onSearch,
    required this.onToday,
    required this.strings,
  });

  /// 已格式化好的月份 / 周范围标题。
  final String title;
  final VoidCallback onMenu;
  final VoidCallback onSearch;
  final VoidCallback onToday;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return SizedBox(
      height: 40,
      child: Row(
        children: <Widget>[
          Flexible(
            child: GestureDetector(
              onTap: onMenu,
              behavior: HitTestBehavior.opaque,
              child: Semantics(
                button: true,
                label: strings.calendarMenuTitle,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.headingH2.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 20,
                      color: c.textPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnchorRoundIconButton(
            key: const Key('calendar_search'),
            icon: Icons.search,
            label: strings.calendarSearch,
            onTap: onSearch,
          ),
          const SizedBox(width: 8),
          _TodayPill(label: strings.calendarToday, onTap: onToday),
        ],
      ),
    );
  }
}

/// 68×40 的 `Today` 胶囊：白底 + `border/subtle` 描边，点一下回到今天。
class _TodayPill extends StatelessWidget {
  const _TodayPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('calendar_today'),
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 40,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(color: c.borderSubtle),
          ),
          child: Text(
            label,
            style: AppTextStyles.bodySmallMedium.copyWith(
              color: c.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// E02 / E03 顶部的 Day / Week / Month 分段控件。
///
/// 设计稿：362×40 白底、`border/subtle` 描边、内边距 4 + 3 间距；选中段是
/// 白色药丸 + 轻微投影（iOS 分段控件的做法），未选中段只改文字色与字重。
class CalendarViewSwitch extends StatelessWidget {
  const CalendarViewSwitch({
    super.key,
    required this.current,
    required this.onChanged,
    required this.strings,
  });

  final CalendarView current;
  final ValueChanged<CalendarView> onChanged;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    // 轨道用 bg/subtle，选中段用 bg/surface，两态都要能看出药丸：
    // 深色下 surface 比 subtle 更暗、对比反而不足，所以深色改用 bg/muted
    // （比轨道亮一档），浅色仍是设计稿的白底。
    final Color thumb = Theme.of(context).brightness == Brightness.dark
        ? c.bgMuted
        : c.bgSurface;
    return Container(
      height: 40,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          for (final CalendarView view in CalendarView.values)
            Expanded(
              child: _Segment(
                label: strings.calendarViewName(view.name),
                selected: view == current,
                selectedColor: thumb,
                onTap: () => onChanged(view),
              ),
            ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? selectedColor : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.full),
            boxShadow: selected
                ? <BoxShadow>[
                    BoxShadow(
                      color: const Color(0xFF14161C).withValues(alpha: 0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            maxLines: 1,
            style: selected
                ? AppTextStyles.labelSmallSemiBold.copyWith(
                    color: c.textPrimary,
                  )
                : AppTextStyles.labelSmall.copyWith(color: c.textSecondary),
          ),
        ),
      ),
    );
  }
}
