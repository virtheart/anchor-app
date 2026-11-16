import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// C07 / C08 底部操作栏：专注胶囊 + 改期 + 完成。
///
/// 专注按钮不再自己跑倒计时，而是打开 F · Focus 流程（F01 设置 → F02 专注
/// → F03 休息 → F04 完成），由流程结束时回传是否顺便勾选完成。
class TaskActionBar extends StatelessWidget {
  const TaskActionBar({
    super.key,
    required this.strings,
    required this.onFocus,
    required this.onCalendar,
    required this.onDone,
  });

  static const Key focusKey = Key('task_action_focus');
  static const Key calendarKey = Key('task_action_calendar');
  static const Key doneKey = Key('task_action_done');

  final AppStrings strings;
  final VoidCallback onFocus;
  final VoidCallback onCalendar;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.full),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppOverlay.black10,
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Semantics(
              button: true,
              label: strings.captureFocusFor25,
              child: GestureDetector(
                key: TaskActionBar.focusKey,
                onTap: onFocus,
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: c.bgPrimary,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(
                        Icons.timer_outlined,
                        size: 22,
                        color: c.textOnPrimary,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          strings.captureFocusFor25,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.headingH5.copyWith(
                            color: c.textOnPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          AnchorRoundIconButton(
            key: TaskActionBar.calendarKey,
            icon: Icons.calendar_today_outlined,
            label: strings.captureScheduleTitle,
            size: 56,
            iconSize: 22,
            onTap: onCalendar,
          ),
          const SizedBox(width: 8),
          AnchorRoundIconButton(
            key: TaskActionBar.doneKey,
            icon: Icons.check_rounded,
            label: strings.done,
            size: 56,
            iconSize: 24,
            filled: true,
            onTap: onDone,
          ),
        ],
      ),
    );
  }
}
