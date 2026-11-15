import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/today/widgets/today_header.dart';
import 'package:anchor_app/features/today/widgets/today_title_row.dart';

/// B06 Today - First run（node 2010:822）：没有任何数据时的空态。
///
/// 触发条件是「任务列表为空」，不是星期几；日期 / 问候与 B01 不同，
/// 也不显示 3/9 进度胶囊。点「+」或三颗建议 chip 会新建第一条任务。
class TodayEmptyState extends StatelessWidget {
  const TodayEmptyState({
    super.key,
    required this.strings,
    required this.onAdd,
  });

  final AppStrings strings;
  final ValueChanged<String> onAdd;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AppStrings s = strings;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TodayHeader(
          strings: s,
          date: s.firstRunDate,
          greeting: s.firstRunGreeting,
          showNotificationDot: false,
        ),
        const SizedBox(height: 16),
        TodayTitleRow(
          strings: s,
          done: 0,
          total: 0,
          showProgress: false,
        ),
        const SizedBox(height: 16),
        _Hero(strings: s, colors: c, onAdd: () => onAdd('first_task')),
        const SizedBox(height: 16),
        Text(
          s.emptyTitle,
          textAlign: TextAlign.center,
          style: AppTextStyles.headingH3.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: 6),
        Center(
          child: SizedBox(
            width: 320,
            child: Text(
              s.emptyDescription,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMediumRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            for (int i = 0; i < s.emptySuggestions.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _SuggestionChip(
                  label: s.emptySuggestions[i],
                  colors: c,
                  onTap: () => onAdd(todaySuggestionKeys[i]),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// 三颗建议 chip 对应的任务标题 key，与 AppStrings.emptySuggestions 顺序一致。
const List<String> todaySuggestionKeys = <String>[
  'suggestion_week',
  'suggestion_groceries',
  'suggestion_call_mom',
];

/// 卡片堆：两张露边的灰卡 + 一张「Your first task」白卡 + 中间 48 的加号。
/// 尺寸按 B06 Hero（20,184，362×216）逐项换算成相对坐标。
class _Hero extends StatelessWidget {
  const _Hero({
    required this.strings,
    required this.colors,
    required this.onAdd,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 216,
        child: Stack(
          children: <Widget>[
            Positioned(
              left: 44,
              right: 44,
              top: 20,
              height: 60,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.bgMuted,
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
            Positioned(
              left: 22,
              right: 22,
              top: 36,
              height: 64,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.bgSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 56,
              height: 88,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.bgSurface,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Stack(
                  children: <Widget>[
                    Positioned(
                      left: 17,
                      top: 18,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.borderStrong,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 56,
                      top: 18,
                      child: Container(
                        height: 28,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.highlightMarker,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          strings.firstTaskPlaceholder,
                          style: AppTextStyles.headingH5.copyWith(
                            color: colors.highlightOnMarker,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 56,
                      top: 51,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.schedule,
                            size: 14,
                            color: colors.textTertiary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            strings.todayTag,
                            style: AppTextStyles.captionRegular.copyWith(
                              color: colors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 164,
              child: Center(
                child: Semantics(
                  button: true,
                  label: strings.addTaskLabel,
                  child: GestureDetector(
                    key: const Key('today_empty_add'),
                    onTap: onAdd,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.bgPrimary,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.add,
                        size: 24,
                        color: colors.textOnPrimary,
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

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({
    required this.label,
    required this.colors,
    required this.onTap,
  });

  final String label;
  final AppSemanticColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(color: colors.borderDefault, width: 1),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.add, size: 16, color: colors.textPrimary),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: AppTextStyles.bodySmallRegular.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
