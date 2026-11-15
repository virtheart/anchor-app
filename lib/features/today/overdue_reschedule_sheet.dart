import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// B05 Overdue reschedule（node 2010:551 / 2044:6336）。
///
/// 外壳复用 [AnchorSheet]（Scrim @45%、402×520、圆角 28、Grabber）。
/// 内容是标题 + 两条昨天顺延的任务 + Move to 选项 + 两颗动作按钮。
/// 选中结果通过 `Navigator.pop` 以字符串返回：today / tomorrow /
/// weekend / pick_date；点 Not now 返回 null。
class OverdueRescheduleSheet extends StatefulWidget {
  const OverdueRescheduleSheet({super.key, required this.strings});

  static const Key primaryKey = Key('overdue_move');
  static const Key secondaryKey = Key('overdue_not_now');

  final AppStrings strings;

  static Future<String?> show(
    BuildContext context, {
    required AppStrings strings,
  }) => AnchorSheet.show<String>(
    context,
    child: OverdueRescheduleSheet(strings: strings),
  );

  @override
  State<OverdueRescheduleSheet> createState() => _OverdueRescheduleSheetState();
}

class _OverdueRescheduleSheetState extends State<OverdueRescheduleSheet> {
  String _target = 'today';

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    s.overdueTitle(2),
                    style: AppTextStyles.headingH4.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.overdueSubtitle,
                    style: AppTextStyles.bodyMediumRegular.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _OverdueRow(
                    strings: s,
                    colors: c,
                    titleKey: 'renew_parking',
                    projectKey: 'home',
                    minutes: 10,
                  ),
                  const SizedBox(height: 8),
                  _OverdueRow(
                    strings: s,
                    colors: c,
                    titleKey: 'reply_jonah',
                    projectKey: 'personal',
                    minutes: 5,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    s.overdueMoveTo,
                    style: AppTextStyles.labelMediumSemiBold.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      AnchorChoiceChip(
                        label: s.todayTag,
                        icon: Icons.wb_sunny_outlined,
                        selected: _target == 'today',
                        onTap: () => setState(() => _target = 'today'),
                      ),
                      AnchorChoiceChip(
                        label: s.actionTomorrow,
                        icon: Icons.upload_outlined,
                        selected: _target == 'tomorrow',
                        onTap: () => setState(() => _target = 'tomorrow'),
                      ),
                      AnchorChoiceChip(
                        label: s.overdueWeekend,
                        icon: Icons.calendar_month_outlined,
                        selected: _target == 'weekend',
                        onTap: () => setState(() => _target = 'weekend'),
                      ),
                      AnchorChoiceChip(
                        label: s.overduePickDate,
                        icon: Icons.event_outlined,
                        selected: _target == 'pick_date',
                        onTap: () => setState(() => _target = 'pick_date'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          AnchorSheetActions(
            secondaryLabel: s.overdueNotNow,
            primaryLabel: s.overdueMove(2),
            onSecondary: () => Navigator.of(context).pop(),
            onPrimary: () => Navigator.of(context).pop(_target),
          ),
        ],
      ),
    );
  }
}

/// 单条逾期任务：黑底实心勾 + 标题 + 红色 Yesterday + 项目 + 用时。
class _OverdueRow extends StatelessWidget {
  const _OverdueRow({
    required this.strings,
    required this.colors,
    required this.titleKey,
    required this.projectKey,
    required this.minutes,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final String titleKey;
  final String projectKey;
  final int minutes;

  @override
  Widget build(BuildContext context) => Container(
    height: 62,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: colors.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      border: Border.all(color: colors.borderDefault),
    ),
    child: Row(
      children: <Widget>[
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: colors.bgPrimary,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          alignment: Alignment.center,
          child: Icon(Icons.check, size: 14, color: colors.textOnPrimary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                strings.taskTitle(titleKey),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMediumMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: <Widget>[
                  Flexible(
                    child: Text(
                      strings.overdueYesterday,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: colors.textDanger,
                      ),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      ' · ${strings.projectName(projectKey)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Text(
          strings.minutes(minutes),
          style: AppTextStyles.bodySmallRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    ),
  );
}
