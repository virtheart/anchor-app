import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';

/// D 分区的任务行（设计稿 `Task Item` 362×72、圆角 20）。
///
/// 与 B · Today 的 TaskCard 长得像但结构不同：这里第三列是「日期 / 项目 /
/// 来源 / 子任务进度」的任意组合，右侧是 P1–P3 标签。硬套 Today 的卡片会
/// 让 D04 的「Today + 2/4」和 D01 的「项目 + Added today」都别扭，
/// 所以单独一支，颜色仍走同一套语义 token。
class InboxTaskTile extends StatelessWidget {
  const InboxTaskTile({
    super.key,
    required this.task,
    required this.strings,
    required this.onToggle,
    this.onTap,
    this.showPriority = true,
  });

  final InboxTask task;
  final AppStrings strings;
  final VoidCallback onToggle;
  final VoidCallback? onTap;

  /// D05 看板的卡片是另一套排版，那里不用这个组件；这里给 D03 的搜索/
  /// 项目列表留个关掉标签的口子。
  final bool showPriority;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Semantics(
      label: <String>[
        strings.inboxTaskTitle(task.titleKey),
        if (task.done) strings.habitLegendDone,
      ].join(', '),
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: c.borderSubtle),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              _Checkbox(done: task.done, onTap: onToggle, label: task.titleKey),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _Title(task: task, strings: strings, colors: c),
                    if (_metaCount > 0) ...<Widget>[
                      const SizedBox(height: 4),
                      _Meta(task: task, strings: strings, colors: c),
                    ],
                  ],
                ),
              ),
              if (showPriority) ...<Widget>[
                const SizedBox(width: 8),
                _PriorityTag(task: task, colors: c),
              ],
            ],
          ),
        ),
      ),
    );
  }

  int get _metaCount => <Object?>[
    task.dueKey ?? task.scheduledOn,
    task.projectId,
    task.sourceKey,
    task.subtaskProgress,
    task.assigneeKey ?? task.assigneeName,
  ].where((Object? v) => v != null).length;
}

class _Checkbox extends StatelessWidget {
  const _Checkbox({
    required this.done,
    required this.onTap,
    required this.label,
  });

  final bool done;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AppStrings s = AppStrings.of(context);
    return Semantics(
      button: true,
      label: '${s.habitLegendDone}: $label',
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('inbox_check_$label'),
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: done ? c.bgPrimary : null,
            shape: BoxShape.circle,
            border: Border.all(
              color: done ? c.bgPrimary : c.borderStrong,
              width: 1.5,
            ),
          ),
          alignment: Alignment.center,
          child: done
              ? Icon(Icons.check, size: 13, color: c.textOnPrimary)
              : null,
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({
    required this.task,
    required this.strings,
    required this.colors,
  });

  final InboxTask task;
  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    final String title = strings.inboxTaskTitle(task.titleKey);
    final TextStyle base = AppTextStyles.headingH5;

    if (task.highlighted && !task.done) {
      // 黄底不随主题反色：文字必须用 highlightOnMarker（与 B · Today 一致）。
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: colors.highlightMarker,
          borderRadius: BorderRadius.circular(AppRadius.xs),
        ),
        child: Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: base.copyWith(color: colors.highlightOnMarker),
        ),
      );
    }

    return Text(
      title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: base.copyWith(
        color: task.done ? colors.textTertiary : colors.textPrimary,
        decoration: task.done ? TextDecoration.lineThrough : null,
      ),
    );
  }
}

/// 第三列元信息，顺序与设计稿一致：日期 → 项目 → 来源 → 子任务 → 负责人。
class _Meta extends StatelessWidget {
  const _Meta({
    required this.task,
    required this.strings,
    required this.colors,
  });

  final InboxTask task;
  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = AppTextStyles.captionMedium.copyWith(
      color: colors.textSecondary,
    );

    final DateTime? scheduledOn = task.scheduledOn;
    final String? dueText = scheduledOn != null
        ? _formatScheduled(context, scheduledOn, task.scheduledTime)
        : (task.dueKey == null ? null : strings.inboxDue(task.dueKey!));

    return Row(
      children: <Widget>[
        if (dueText != null) ...<Widget>[
          Icon(Icons.schedule, size: 14, color: colors.textTertiary),
          const SizedBox(width: 4),
          // 日期可能很长（C01 记录的是 `Wed, Nov 12 · 4:00 PM` 这种带时间的
          // 完整写法），不给弹性就会把这一行撑爆，后面的项目名被挤出卡片。
          Flexible(
            child: Text(
              dueText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ],
        if (task.projectId != null) ...<Widget>[
          if (dueText != null) const SizedBox(width: 8),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: _projectColor(context),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              strings.inboxProjectName(_projectName()),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ],
        if (task.sourceKey != null) ...<Widget>[
          if (dueText != null || task.projectId != null)
            const SizedBox(width: 8),
          Icon(Icons.inbox_outlined, size: 14, color: colors.textTertiary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              strings.inboxSource(task.sourceKey!),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ],
        if (task.subtaskProgress != null) ...<Widget>[
          const SizedBox(width: 8),
          Icon(
            Icons.check_circle_outline,
            size: 14,
            color: colors.textTertiary,
          ),
          const SizedBox(width: 4),
          Text(task.subtaskProgress!, style: style),
        ],
        if (task.assigneeKey != null || task.assigneeName != null) ...<Widget>[
          const SizedBox(width: 8),
          Icon(Icons.person_outline, size: 14, color: colors.textTertiary),
          const SizedBox(width: 4),
          Text(
            task.assigneeName ?? strings.memberName(task.assigneeKey!),
            style: style,
          ),
        ],
      ],
    );
  }

  String _projectName() {
    final String? realName = task.projectName;
    if (realName != null) return realName;
    const Map<String, String> names = <String, String>{
      'q4': 'Q4 Launch',
      'studio': 'Studio',
      'personal': 'Personal',
      'home': 'Home',
      'health': 'Health',
    };
    return names[task.projectId] ?? task.projectId!;
  }

  Color _projectColor(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    for (final InboxProjectColor color in InboxProjectColor.values) {
      if (color.name == task.projectColor) return color.colorOf(c);
    }
    return switch (task.projectId) {
      'q4' => c.accentSky,
      'studio' => c.accentPurple,
      'personal' => c.accentGreen,
      'home' => c.accentOrange,
      'health' => c.accentPink,
      _ => c.textTertiary,
    };
  }

  static String _formatScheduled(
    BuildContext context,
    DateTime date,
    TimeOfDay? time,
  ) {
    final MaterialLocalizations localizations = MaterialLocalizations.of(
      context,
    );
    final String day = localizations.formatMediumDate(date);
    if (time == null) return day;
    return '$day · ${time.format(context)}';
  }
}

class _PriorityTag extends StatelessWidget {
  const _PriorityTag({required this.task, required this.colors});

  final InboxTask task;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    final bool strong = task.priority.strong && !task.done;
    return Container(
      width: 31,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: strong ? colors.bgPrimary : colors.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        task.priority.label,
        style: AppTextStyles.numberXSmall.copyWith(
          color: strong ? colors.textOnPrimary : colors.textSecondary,
        ),
      ),
    );
  }
}
