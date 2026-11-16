import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// Today 的任务分组：B01 只有「Top 3」与「Later today」两段。
///
/// B02 List view 的 Morning / Afternoon 分组已按产品决策删除，不要再加回来。
enum TodayGroup { top3, later }

enum TodayPriority { p1, p2 }

/// 项目色点：色值一律取自设计稿 accent/* 语义色，Light / Dark 各自取值。
enum TodayProject { q4Launch, studio, personal, home, health, inbox }

extension TodayProjectX on TodayProject {
  String get key => switch (this) {
    TodayProject.q4Launch => 'q4_launch',
    TodayProject.studio => 'studio',
    TodayProject.personal => 'personal',
    TodayProject.home => 'home',
    TodayProject.health => 'health',
    TodayProject.inbox => 'inbox',
  };

  Color colorOf(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return switch (this) {
      TodayProject.q4Launch => c.accentSky,
      TodayProject.studio => c.accentPurple,
      TodayProject.personal => c.accentGreen,
      TodayProject.home => c.accentOrange,
      TodayProject.health => c.accentPink,
      TodayProject.inbox => c.textTertiary,
    };
  }
}

/// 任务卡第三列元信息的图标种类（时间、项目之后）。
enum TodayMetaKind { subtasks, comments, repeat }

/// 任务模型：只保留 B01 需要的字段，没有视图模式（viewMode）。
///
/// 标题与项目名存 key / 枚举而不是已本地化的字符串：语言切换时页面会重建，
/// 文案由 AppStrings 现场解析，State 里的完成态不会丢。
class TodayTask {
  const TodayTask({
    required this.id,
    required this.titleKey,
    required this.group,
    required this.project,
    this.projectName,
    this.projectColor,
    this.time,
    this.priority = TodayPriority.p2,
    this.done = false,
    this.highlighted = false,
    this.metaKind,
    this.metaValue,
  });

  final String id;
  final String titleKey;
  final TodayGroup group;

  /// 具体时刻；为 null 时卡片显示「Today」（B06 空态新建的任务）。
  final TimeOfDay? time;
  final TodayProject project;

  /// 真实后端的项目名 / 颜色（wire 名）。为 null 时回退到设计稿枚举。
  final String? projectName;
  final String? projectColor;
  final TodayPriority priority;
  final bool done;

  /// 黄色高亮块（B01 当前最该做的一件）。
  final bool highlighted;
  final TodayMetaKind? metaKind;
  final String? metaValue;

  /// P1 黑底强调只出现在 Top 3 中未完成的任务上（B01 第一张卡）。
  bool get emphasis =>
      priority == TodayPriority.p1 && group == TodayGroup.top3 && !done;

  String get priorityLabel => priority == TodayPriority.p1 ? 'P1' : 'P2';

  String get projectLabel => projectName ?? project.key;

  Color projectColorOf(BuildContext context) {
    final String? wire = projectColor;
    if (wire == null) return project.colorOf(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    return switch (wire) {
      'red' => c.accentRed,
      'orange' => c.accentOrange,
      'green' => c.accentGreen,
      'teal' => c.accentSky,
      'blue' => c.accentSky,
      'indigo' => c.accentPurple,
      'purple' => c.accentPurple,
      'pink' => c.accentPink,
      _ => c.textTertiary,
    };
  }

  TodayTask copyWith({
    bool? done,
    TodayGroup? group,
    bool? highlighted,
    TimeOfDay? time,
  }) => TodayTask(
    id: id,
    titleKey: titleKey,
    group: group ?? this.group,
    project: project,
    projectName: projectName,
    projectColor: projectColor,
    time: time ?? this.time,
    priority: priority,
    done: done ?? this.done,
    highlighted: highlighted ?? this.highlighted,
    metaKind: metaKind,
    metaValue: metaValue,
  );
}
