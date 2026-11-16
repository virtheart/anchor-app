import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// H · AI Assistant 的数据层。
///
/// 与 C / F 一样先做本地示例数据：页面之间的跳转、勾选、移动、写回 Inbox
/// 都是真的，等接上模型后只需替换这里与各页的 `_reply` 生成逻辑。

/// 流程结束后要反馈给 Today 的效果。
enum AssistantEffect { planAccepted, subtasksAdded, inboxAdded, rebalanced }

class AssistantOutcome {
  const AssistantOutcome(
    this.effect, {
    this.count = 0,
    this.titles = const <String>[],
  });

  final AssistantEffect effect;

  /// 添加 / 移动的任务数。
  final int count;

  /// H03 接受计划后要落到 Today 的任务标题（用户可能先删掉几项）。
  final List<String> titles;
}

/// H01 的四张动作卡。
enum AssistantActionType { planDay, breakDown, brainDump, rebalance }

extension AssistantActionTypeX on AssistantActionType {
  String get titleKey => switch (this) {
    AssistantActionType.planDay => 'action_plan',
    AssistantActionType.breakDown => 'action_break',
    AssistantActionType.brainDump => 'action_brain',
    AssistantActionType.rebalance => 'action_rebalance',
  };

  String get subtitleKey => switch (this) {
    AssistantActionType.planDay => 'action_plan_sub',
    AssistantActionType.breakDown => 'action_break_sub',
    AssistantActionType.brainDump => 'action_brain_sub',
    AssistantActionType.rebalance => 'action_rebalance_sub',
  };

  IconData get icon => switch (this) {
    AssistantActionType.planDay => Icons.calendar_today_outlined,
    AssistantActionType.breakDown => Icons.layers_outlined,
    AssistantActionType.brainDump => Icons.lightbulb_outline_rounded,
    AssistantActionType.rebalance => Icons.swap_vert_rounded,
  };
}

/// H01 的最近对话：问题 key + 时间 key + 是否走 H07 的完整示例回复。
class AssistantRecent {
  const AssistantRecent(this.questionKey, this.timeKey, {this.rich = false});

  final String questionKey;
  final String timeKey;
  final bool rich;
}

const List<AssistantRecent> assistantRecents = <AssistantRecent>[
  AssistantRecent('history_push', 'time_yesterday', rich: true),
  AssistantRecent('history_plan', 'time_mon'),
  AssistantRecent('history_move', 'time_wed'),
  AssistantRecent('history_finished', 'time_tue'),
];

/// H05 识别出的任务行。
class AssistantDumpTask {
  const AssistantDumpTask({
    required this.id,
    required this.titleKey,
    required this.projectKey,
    required this.dueKey,
    this.dueStrong = false,
  });

  final String id;
  final String titleKey;
  final String projectKey;
  final String dueKey;
  final bool dueStrong;
}

const List<AssistantDumpTask> assistantDumpSample = <AssistantDumpTask>[
  AssistantDumpTask(
    id: 'landlord',
    titleKey: 'task_landlord',
    projectKey: 'project_home',
    dueKey: 'due_today',
  ),
  AssistantDumpTask(
    id: 'vet',
    titleKey: 'task_vet',
    projectKey: 'project_personal',
    dueKey: 'due_next_week',
  ),
  AssistantDumpTask(
    id: 'expense',
    titleKey: 'task_expense',
    projectKey: 'project_studio',
    dueKey: 'due_fri_strong',
    dueStrong: true,
  ),
  AssistantDumpTask(
    id: 'filters',
    titleKey: 'task_filters',
    projectKey: 'project_errands',
    dueKey: 'due_today',
  ),
  AssistantDumpTask(
    id: 'mom',
    titleKey: 'task_mom',
    projectKey: 'project_personal',
    dueKey: 'due_sun_600',
  ),
];

/// H06 的待移动行。
class AssistantRebalanceRow {
  const AssistantRebalanceRow({
    required this.titleKey,
    required this.metaKey,
    required this.minutes,
  });

  final String titleKey;
  final String metaKey;
  final int minutes;
}

const List<AssistantRebalanceRow> assistantRebalanceRows =
    <AssistantRebalanceRow>[
      AssistantRebalanceRow(
        titleKey: 'row_wiki',
        metaKey: 'row_wiki_meta',
        minutes: 60,
      ),
      AssistantRebalanceRow(
        titleKey: 'row_inbox',
        metaKey: 'row_inbox_meta',
        minutes: 45,
      ),
      AssistantRebalanceRow(
        titleKey: 'row_figma',
        metaKey: 'row_figma_meta',
        minutes: 45,
      ),
      AssistantRebalanceRow(
        titleKey: 'row_retro',
        metaKey: 'row_retro_meta',
        minutes: 60,
      ),
    ];

/// H07 对话里可移动的任务（紫 / 紫 / 绿三个点）。
enum AssistantChatDot { purple, green }

extension AssistantChatDotX on AssistantChatDot {
  Color colorOf(AppSemanticColors c) => switch (this) {
    AssistantChatDot.purple => c.accentPurple,
    AssistantChatDot.green => c.accentGreen,
  };
}

class AssistantChatTask {
  const AssistantChatTask({
    required this.titleKey,
    required this.durationKey,
    required this.dot,
  });

  final String titleKey;
  final String durationKey;
  final AssistantChatDot dot;
}

const List<AssistantChatTask> assistantChatTasks = <AssistantChatTask>[
  AssistantChatTask(
    titleKey: 'chat_task_wiki',
    durationKey: 'chat_meta_1h',
    dot: AssistantChatDot.purple,
  ),
  AssistantChatTask(
    titleKey: 'chat_task_figma',
    durationKey: 'chat_meta_45m',
    dot: AssistantChatDot.purple,
  ),
  AssistantChatTask(
    titleKey: 'chat_task_tax',
    durationKey: 'chat_meta_30m',
    dot: AssistantChatDot.green,
  ),
];

/// H03 时间线上的块类型决定底色与尾标。
enum PlanBlockKind { meeting, task, focus, breakTime, kept }

class AssistantPlanBlock {
  const AssistantPlanBlock({
    required this.time,
    required this.titleKey,
    required this.kind,
    this.trailingKey,
  });

  final String time;
  final String titleKey;
  final PlanBlockKind kind;

  /// `Meeting` / `Kept`，或专注块的时间胶囊（`min_90`）。
  final String? trailingKey;

  bool get removable =>
      kind == PlanBlockKind.task ||
      kind == PlanBlockKind.focus ||
      kind == PlanBlockKind.kept;
}

const List<AssistantPlanBlock> assistantPlanBlocks = <AssistantPlanBlock>[
  AssistantPlanBlock(
    time: '9:00',
    titleKey: 'timeline_standup',
    kind: PlanBlockKind.meeting,
    trailingKey: 'timeline_meeting',
  ),
  AssistantPlanBlock(
    time: '9:30',
    titleKey: 'timeline_quick',
    kind: PlanBlockKind.task,
    trailingKey: 'min_15',
  ),
  AssistantPlanBlock(
    time: '10:30',
    titleKey: 'timeline_deep',
    kind: PlanBlockKind.focus,
    trailingKey: 'min_90',
  ),
  AssistantPlanBlock(
    time: '12:00',
    titleKey: 'timeline_lunch',
    kind: PlanBlockKind.breakTime,
  ),
  AssistantPlanBlock(
    time: '1:00',
    titleKey: 'timeline_review',
    kind: PlanBlockKind.kept,
    trailingKey: 'kept_badge',
  ),
  AssistantPlanBlock(
    time: '3:30',
    titleKey: 'timeline_design_review',
    kind: PlanBlockKind.meeting,
    trailingKey: 'timeline_meeting',
  ),
  AssistantPlanBlock(
    time: '4:30',
    titleKey: 'timeline_invoice',
    kind: PlanBlockKind.kept,
    trailingKey: 'kept_badge',
  ),
];

String assistantTitleOf(AppStrings s, AssistantActionType type) =>
    s.assistantText(type.titleKey);

String assistantSubtitleOf(AppStrings s, AssistantActionType type) =>
    s.assistantText(type.subtitleKey);
