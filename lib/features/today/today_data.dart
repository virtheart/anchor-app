import 'package:flutter/material.dart';

import 'package:anchor_app/features/today/today_task.dart';

/// B01 的示例任务（设计稿可见卡片 + 同页其它文案补齐）。
///
/// 设计稿状态：进度 `3/9 done`、Later today `4 tasks`。这里用 9 条任务让它
/// 自洽：Top 3 共 3 条（1 条已完成），Later 共 6 条（2 条已完成 → 剩 4 条）。
/// 所有标题都取自设计稿 B01 / B04 / B05 / B08，没有自造任务。
List<TodayTask> todaySampleTasks() => const <TodayTask>[
      TodayTask(
        id: 'draft_q4',
        titleKey: 'draft_q4',
        group: TodayGroup.top3,
        project: TodayProject.q4Launch,
        time: TimeOfDay(hour: 13, minute: 0),
        priority: TodayPriority.p1,
        highlighted: true,
        metaKind: TodayMetaKind.subtasks,
        metaValue: '2/4',
      ),
      TodayTask(
        id: 'review_homepage',
        titleKey: 'review_homepage',
        group: TodayGroup.top3,
        project: TodayProject.studio,
        time: TimeOfDay(hour: 15, minute: 30),
        priority: TodayPriority.p2,
        metaKind: TodayMetaKind.comments,
        metaValue: '3',
      ),
      TodayTask(
        id: 'book_dentist',
        titleKey: 'book_dentist',
        group: TodayGroup.top3,
        project: TodayProject.personal,
        time: TimeOfDay(hour: 9, minute: 0),
        priority: TodayPriority.p1,
        done: true,
        metaKind: TodayMetaKind.subtasks,
        metaValue: '2/4',
      ),
      TodayTask(
        id: 'send_invoice',
        titleKey: 'send_invoice',
        group: TodayGroup.later,
        project: TodayProject.studio,
        time: TimeOfDay(hour: 16, minute: 30),
        priority: TodayPriority.p2,
        metaKind: TodayMetaKind.subtasks,
        metaValue: '2/4',
      ),
      TodayTask(
        id: 'pay_electricity',
        titleKey: 'pay_electricity',
        group: TodayGroup.later,
        project: TodayProject.home,
        time: TimeOfDay(hour: 9, minute: 30),
        priority: TodayPriority.p1,
        metaKind: TodayMetaKind.repeat,
      ),
      TodayTask(
        id: 'renew_parking',
        titleKey: 'renew_parking',
        group: TodayGroup.later,
        project: TodayProject.home,
        time: TimeOfDay(hour: 17, minute: 0),
      ),
      TodayTask(
        id: 'reply_maya',
        titleKey: 'reply_maya',
        group: TodayGroup.later,
        project: TodayProject.studio,
        time: TimeOfDay(hour: 10, minute: 0),
      ),
      TodayTask(
        id: 'reply_jonah',
        titleKey: 'reply_jonah',
        group: TodayGroup.later,
        project: TodayProject.personal,
        time: TimeOfDay(hour: 11, minute: 0),
        done: true,
      ),
      TodayTask(
        id: 'stretch',
        titleKey: 'stretch',
        group: TodayGroup.later,
        project: TodayProject.health,
        time: TimeOfDay(hour: 11, minute: 30),
        done: true,
      ),
    ];

/// B06 空态里点「+」或建议 chip 新建的任务：没有具体时刻，显示「Today」。
TodayTask todayNewTask(String titleKey, int sequence) => TodayTask(
      id: 'new_$sequence',
      titleKey: titleKey,
      group: TodayGroup.later,
      project: TodayProject.inbox,
    );
