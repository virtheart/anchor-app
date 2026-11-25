import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/features/today/top3_suggestions.dart';

TaskData _task({
  required String id,
  int priority = 4,
  String? scheduledOn,
  String? scheduledTime,
  String? endOn,
  bool done = false,
  bool skipped = false,
  String? seriesId,
  DateTime? seriesStartOn,
  DateTime? missedOn,
  String repeatKind = 'never',
  List<int> repeatWeekdays = const <int>[],
  String repeatEnd = 'never',
  DateTime? repeatEndOn,
  int? repeatCount,
  List<TaskRecurrenceStateData> recurrenceStates =
      const <TaskRecurrenceStateData>[],
}) {
  return TaskData.fromJson(<String, dynamic>{
    'id': id,
    'title': id,
    'priority': priority,
    'done': done,
    'skipped': skipped,
    'scheduled_on': scheduledOn,
    'scheduled_time': scheduledTime,
    'end_on': endOn,
    'series_id': seriesId,
    'series_start_on': seriesStartOn == null
        ? null
        : formatApiDate(seriesStartOn),
    'missed_on': missedOn == null ? null : formatApiDate(missedOn),
    'repeat_kind': repeatKind,
    'repeat_weekdays': repeatWeekdays,
    'repeat_end': repeatEnd,
    'repeat_end_on': repeatEndOn == null ? null : formatApiDate(repeatEndOn),
    'repeat_count': repeatCount,
    'recurrence_states': <Map<String, dynamic>>[
      for (final TaskRecurrenceStateData state in recurrenceStates)
        state.toJson(),
    ],
  });
}

void main() {
  const AppStrings zh = AppStrings(Locale('zh'));
  final DateTime today = DateTime(2026, 11, 23);

  test('按四层顺序推荐，层内再按规则排序', () {
    final List<TaskData> tasks = <TaskData>[
      _task(id: 'future', scheduledOn: '2026-11-25'),
      _task(id: 'p4', scheduledOn: '2026-11-23'),
      _task(id: 'p1', scheduledOn: '2026-11-23', priority: 1),
      _task(
        id: 'timed-late',
        scheduledOn: '2026-11-23',
        scheduledTime: '15:00',
      ),
      _task(
        id: 'timed-early',
        scheduledOn: '2026-11-23',
        scheduledTime: '09:00',
      ),
      _task(id: 'overdue-1', scheduledOn: '2026-11-22'),
      _task(id: 'overdue-3', scheduledOn: '2026-11-20'),
    ];

    final List<Top3Suggestion> result = buildTop3Suggestions(
      tasks: tasks,
      today: today,
    );

    expect(result.map((Top3Suggestion item) => item.task.id).toList(), <String>[
      'overdue-3',
      'overdue-1',
      'timed-early',
    ]);
    expect(result.first.tier, Top3Tier.overdue);
    expect(result.first.overdueDays, 3);
  });

  test('无具体时刻的今日任务按 P1 → P4 排序', () {
    final List<TaskData> tasks = <TaskData>[
      _task(id: 'p4', scheduledOn: '2026-11-23', priority: 4),
      _task(id: 'p2', scheduledOn: '2026-11-23', priority: 2),
      _task(id: 'p1', scheduledOn: '2026-11-23', priority: 1),
    ];

    final List<Top3Suggestion> result = buildTop3Suggestions(
      tasks: tasks,
      today: today,
    );
    expect(result.map((Top3Suggestion item) => item.task.id).toList(), <String>[
      'p1',
      'p2',
      'p4',
    ]);
  });

  test('已完成、已跳过和排除项不进入推荐', () {
    final List<TaskData> tasks = <TaskData>[
      _task(id: 'done', scheduledOn: '2026-11-23', done: true),
      _task(id: 'skipped', scheduledOn: '2026-11-23', skipped: true),
      _task(id: 'excluded', scheduledOn: '2026-11-23'),
      _task(id: 'ok', scheduledOn: '2026-11-23'),
    ];

    final List<Top3Suggestion> result = buildTop3Suggestions(
      tasks: tasks,
      today: today,
      excludeIds: <String>{'excluded'},
    );
    expect(result.map((Top3Suggestion item) => item.task.id), <String>['ok']);
  });

  test('第四层只在空槽时补充：未来任务与无日期任务', () {
    final List<TaskData> tasks = <TaskData>[
      _task(id: 'today', scheduledOn: '2026-11-23'),
      _task(id: 'undated'),
      _task(id: 'future-2', scheduledOn: '2026-11-25'),
    ];

    final List<Top3Suggestion> result = buildTop3Suggestions(
      tasks: tasks,
      today: today,
    );
    expect(result.map((Top3Suggestion item) => item.task.id).toList(), <String>[
      'today',
      'future-2',
      'undated',
    ]);
    expect(result[1].tier, Top3Tier.advance);
    expect(result[1].reason(zh), contains('2 天后'));
    expect(result[2].reason(zh), contains('还没排期'));
  });

  test('入选理由能一句话说清', () {
    final List<Top3Suggestion> result = buildTop3Suggestions(
      tasks: <TaskData>[
        _task(id: 'overdue', scheduledOn: '2026-11-21'),
        _task(id: 'timed', scheduledOn: '2026-11-23', scheduledTime: '15:00'),
        _task(id: 'p1', scheduledOn: '2026-11-23', priority: 1),
      ],
      today: today,
    );
    expect(result[0].reason(zh), '逾期 2 天');
    expect(result[1].reason(zh), '今天 15:00 有安排');
    expect(result[2].reason(zh), '今天到期 · P1');
  });

  test('重复任务昨日未完成不进入普通逾期层', () {
    final List<Top3Suggestion> result = buildTop3Suggestions(
      tasks: <TaskData>[
        _task(
          id: 'daily',
          scheduledOn: '2026-11-22',
          seriesId: 'series-daily',
          seriesStartOn: DateTime(2026, 11, 22),
          missedOn: DateTime(2026, 11, 22),
          repeatKind: 'daily',
        ),
        _task(id: 'ordinary-overdue', scheduledOn: '2026-11-22'),
      ],
      today: today,
    );
    expect(result.map((Top3Suggestion item) => item.task.id), <String>[
      'ordinary-overdue',
      'daily',
    ]);
    final Top3Suggestion daily = result.last;
    expect(daily.tier, Top3Tier.dueToday);
    expect(daily.overdueDays, 0);
    expect(daily.missedDays, 1);
    expect(daily.reason(zh), '昨日未完成');
  });

  test('重复任务只按当天状态排除', () {
    final List<Top3Suggestion> result = buildTop3Suggestions(
      tasks: <TaskData>[
        _task(
          id: 'done-yesterday',
          scheduledOn: '2026-11-22',
          seriesId: 'series-daily',
          seriesStartOn: DateTime(2026, 11, 22),
          repeatKind: 'daily',
          recurrenceStates: <TaskRecurrenceStateData>[
            TaskRecurrenceStateData(
              date: DateTime(2026, 11, 22),
              done: true,
              skipped: false,
            ),
          ],
        ),
        _task(
          id: 'skipped-today',
          scheduledOn: '2026-11-22',
          seriesId: 'series-other',
          seriesStartOn: DateTime(2026, 11, 22),
          repeatKind: 'daily',
          recurrenceStates: <TaskRecurrenceStateData>[
            TaskRecurrenceStateData(date: today, done: false, skipped: true),
          ],
        ),
      ],
      today: today,
    );
    expect(result.map((Top3Suggestion item) => item.task.id), <String>[
      'done-yesterday',
    ]);
    expect(result.single.reason(zh), '今天到期');
  });

  test('月度重复跳过不存在的日期并遵守次数', () {
    final TaskData monthly = _task(
      id: 'monthly',
      scheduledOn: '2026-01-31',
      seriesId: 'series-monthly',
      seriesStartOn: DateTime(2026, 1, 31),
      repeatKind: 'monthly',
      repeatEnd: 'after_count',
      repeatCount: 3,
    );
    expect(monthly.coversDay(DateTime(2026, 2, 28)), isFalse);
    expect(monthly.coversDay(DateTime(2026, 3, 31)), isTrue);
    expect(monthly.coversDay(DateTime(2026, 4, 30)), isFalse);
    expect(monthly.coversDay(DateTime(2026, 5, 31)), isTrue);
    expect(monthly.coversDay(DateTime(2026, 7, 31)), isFalse);
  });
}
