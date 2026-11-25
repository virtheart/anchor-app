import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/core/task_offline.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';

final DateTime _now = DateTime(2026, 11, 17, 9, 30);

TaskData _task(
  String id, {
  String title = 'Task',
  int priority = 3,
  bool done = false,
  bool triaged = false,
  bool highlighted = false,
  DateTime? scheduledOn,
  String? scheduledTime,
  String? projectId,
  String? projectName,
  String todayGroup = 'later',
  String? seriesId,
  DateTime? seriesStartOn,
  DateTime? contextOn,
  DateTime? missedOn,
  List<TaskRecurrenceStateData> recurrenceStates =
      const <TaskRecurrenceStateData>[],
  String repeatKind = 'never',
  List<int> repeatWeekdays = const <int>[],
  String repeatEnd = 'never',
  DateTime? repeatEndOn,
  int? repeatCount,
}) => TaskData(
  id: id,
  title: title,
  description: '',
  projectId: projectId,
  projectName: projectName,
  priority: priority,
  done: done,
  seriesId: seriesId,
  seriesStartOn: seriesStartOn,
  contextOn: contextOn,
  missedOn: missedOn,
  recurrenceStates: recurrenceStates,
  triaged: triaged,
  todayGroup: todayGroup,
  isHighlighted: highlighted,
  scheduledOn: scheduledOn,
  scheduledTime: scheduledTime,
  reminder: 'ten_minutes_before',
  repeatKind: repeatKind,
  repeatWeekdays: repeatWeekdays,
  repeatEnd: repeatEnd,
  repeatEndOn: repeatEndOn,
  repeatCount: repeatCount,
  labels: const <String>[],
  position: 0,
  subtasks: const <SubtaskData>[],
);

String? _projectNameOf(List<ProjectData> projects, String? projectId) {
  for (final ProjectData project in projects) {
    if (project.id == projectId) return project.name;
  }
  return null;
}

ProjectData _project(
  String id, {
  String name = 'Project',
  int taskCount = 0,
  int doneCount = 0,
}) => ProjectData(
  id: id,
  name: name,
  icon: 'hash',
  color: 'blue',
  defaultView: 'list',
  position: 0,
  memberCount: 1,
  taskCount: taskCount,
  doneCount: doneCount,
  sections: const <ProjectSectionData>[],
);

class _FakeTaskApi implements TaskApi {
  _FakeTaskApi({List<TaskData>? tasks, List<ProjectData>? projects})
    : tasks = List<TaskData>.of(tasks ?? const <TaskData>[]),
      projects = List<ProjectData>.of(projects ?? const <ProjectData>[]);

  final List<TaskData> tasks;
  final List<ProjectData> projects;
  int projectListCalls = 0;
  int taskListCalls = 0;
  Completer<void>? projectsGate;
  Map<String, dynamic>? lastCreatePayload;
  Map<String, dynamic>? lastUpdatePayload;
  bool failUpdates = false;

  @override
  Future<List<ProjectData>> listProjects() async {
    projectListCalls += 1;
    final Completer<void>? gate = projectsGate;
    if (gate != null) await gate.future;
    return List<ProjectData>.of(projects);
  }

  @override
  Future<List<TaskData>> listTasks() async {
    taskListCalls += 1;
    return List<TaskData>.of(tasks);
  }

  @override
  Future<List<TaskData>> listProjectTasks(String projectId) async =>
      List<TaskData>.of(tasks.where((TaskData t) => t.projectId == projectId));

  @override
  Future<ProjectData> createProject({
    required String name,
    String icon = 'hash',
    String color = 'blue',
    String defaultView = 'list',
    DateTime? dueOn,
  }) async {
    final ProjectData project = _project('p${projects.length + 1}', name: name);
    projects.add(project);
    return project;
  }

  @override
  Future<ProjectData> updateProject(
    String projectId,
    Map<String, dynamic> patch,
  ) async {
    final int index = projects.indexWhere((ProjectData p) => p.id == projectId);
    final ProjectData current = projects[index];
    final ProjectData updated = _project(
      current.id,
      name: patch['name'] as String? ?? current.name,
      taskCount: current.taskCount,
      doneCount: current.doneCount,
    );
    projects[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteProject(String projectId) async {
    projects.removeWhere((ProjectData p) => p.id == projectId);
    tasks.removeWhere((TaskData t) => t.projectId == projectId);
  }

  @override
  Future<TaskData> createTask(Map<String, dynamic> payload) async {
    lastCreatePayload = payload;
    final String? projectId = payload['project_id'] as String?;
    final TaskData created = _task(
      't${tasks.length + 1}',
      title: payload['title'] as String,
      priority: payload['priority'] as int? ?? 4,
      triaged: payload['triaged'] as bool? ?? false,
      highlighted: payload['is_highlighted'] as bool? ?? false,
      scheduledOn: parseApiDate(payload['scheduled_on'] as String?),
      scheduledTime: payload['scheduled_time'] as String?,
      projectId: projectId,
      projectName: _projectNameOf(projects, projectId),
      todayGroup: payload['today_group'] as String? ?? 'later',
    );
    tasks.insert(0, created);
    return created;
  }

  @override
  Future<List<TaskData>> setTop3(DateTime day, List<String> taskIds) async =>
      throw UnimplementedError();

  @override
  Future<Top3Annotations> fetchTop3Annotations(DateTime day) async =>
      Top3Annotations.none;

  @override
  Future<TaskData> updateTask(String taskId, Map<String, dynamic> patch) async {
    lastUpdatePayload = Map<String, dynamic>.of(patch);
    if (failUpdates) {
      throw const ApiException(detail: 'offline');
    }
    final int index = tasks.indexWhere((TaskData t) => t.id == taskId);
    final TaskData current = tasks[index];
    if (current.isRecurring &&
        (patch.containsKey('done') || patch.containsKey('skipped'))) {
      final DateTime day = parseApiDate(patch['on'] as String?) ?? _now;
      final bool done = patch['done'] as bool? ?? false;
      final bool skipped = patch['skipped'] as bool? ?? false;
      final List<TaskRecurrenceStateData> states = <TaskRecurrenceStateData>[
        for (final TaskRecurrenceStateData state in current.recurrenceStates)
          if (formatApiDate(state.date) != formatApiDate(day)) state,
        if (done || skipped)
          TaskRecurrenceStateData(
            date: day,
            done: done,
            skipped: skipped,
            markedAt: _now,
          ),
      ];
      final TaskData updated = current.copyWith(
        contextOn: day,
        done: done,
        skipped: skipped,
        completedAt: done ? _now : null,
        clearCompletedAt: !done,
        skippedAt: skipped ? _now : null,
        clearSkippedAt: !skipped,
        recurrenceStates: states,
      );
      tasks[index] = updated;
      return updated;
    }
    final DateTime? scheduled = patch.containsKey('scheduled_on')
        ? parseApiDate(patch['scheduled_on'] as String?)
        : current.scheduledOn;
    final String? projectId = patch.containsKey('project_id')
        ? patch['project_id'] as String?
        : current.projectId;
    final TaskData updated = current.copyWith(
      title: patch['title'] as String?,
      priority: patch['priority'] as int?,
      done: patch['done'] as bool?,
      triaged: patch['triaged'] as bool?,
      isHighlighted: patch['is_highlighted'] as bool?,
      todayGroup: patch['today_group'] as String?,
      scheduledOn: scheduled,
      clearSchedule: patch.containsKey('scheduled_on') && scheduled == null,
      scheduledTime: patch['scheduled_time'] as String?,
      clearScheduledTime:
          patch.containsKey('scheduled_time') &&
          patch['scheduled_time'] == null,
    );
    tasks[index] = TaskData(
      id: updated.id,
      title: updated.title,
      description: updated.description,
      projectId: projectId,
      projectName: _projectNameOf(projects, projectId),
      projectColor: updated.projectColor,
      sectionId: updated.sectionId,
      sectionName: updated.sectionName,
      priority: updated.priority,
      done: updated.done,
      completedAt: updated.completedAt,
      skipped: patch['skipped'] as bool? ?? updated.skipped,
      skippedAt: updated.skippedAt,
      seriesId: updated.seriesId,
      seriesStartOn: updated.seriesStartOn,
      contextOn: updated.contextOn,
      missedOn: updated.missedOn,
      recurrenceStates: updated.recurrenceStates,
      occurrenceOn: updated.occurrenceOn,
      occurrenceIndex: updated.occurrenceIndex,
      triaged: updated.triaged,
      triagedAt: updated.triagedAt,
      todayGroup: updated.todayGroup,
      isHighlighted: updated.isHighlighted,
      scheduledOn: updated.scheduledOn,
      scheduledTime: updated.scheduledTime,
      durationMinutes: updated.durationMinutes,
      reminder: updated.reminder,
      repeatKind: updated.repeatKind,
      repeatWeekdays: updated.repeatWeekdays,
      repeatEnd: updated.repeatEnd,
      repeatEndOn: updated.repeatEndOn,
      repeatCount: updated.repeatCount,
      labels: updated.labels,
      position: updated.position,
      subtasks: updated.subtasks,
      createdAt: updated.createdAt,
      updatedAt: updated.updatedAt,
    );
    return tasks[index];
  }

  @override
  Future<void> deleteTask(String taskId, {String scope = 'this'}) async {
    tasks.removeWhere((TaskData t) => t.id == taskId);
  }
}

void main() {
  group('TaskStore', () {
    test('dedupes concurrent loads and derives today buckets', () async {
      final _FakeTaskApi api = _FakeTaskApi(
        projects: <ProjectData>[_project('p1', taskCount: 2)],
        tasks: <TaskData>[
          _task('top', scheduledOn: DateTime(2026, 11, 17), todayGroup: 'top3'),
          _task('later', scheduledOn: DateTime(2026, 11, 17)),
          _task('tomorrow', scheduledOn: DateTime(2026, 11, 18)),
        ],
      );
      api.projectsGate = Completer<void>();
      final TaskStore store = TaskStore(api, clock: () => _now);

      final Future<void> first = store.load();
      final Future<void> second = store.load();
      expect(api.projectListCalls, 1);
      api.projectsGate!.complete();
      await Future.wait(<Future<void>>[first, second]);

      expect(store.loaded, isTrue);
      expect(api.taskListCalls, 1);
      expect(store.todayTasks.map((TaskData t) => t.id), <String>[
        'top',
        'later',
      ]);
      expect(
        store.top3For(DateTime(2026, 11, 17)).map((TaskData t) => t.id),
        <String>['top'],
      );
      expect(store.openTasks.length, 3);
      expect(store.projectById('p1')!.openCount, 2);
      expect(store.projectById(null), isNull);
    });

    test('档案时区决定今天，缺时区回退设备本地', () {
      tzdata.initializeTimeZones();
      // 上海 11/24 01:30，UTC 还是 11/23 17:30。
      final DateTime instant = DateTime.utc(2026, 11, 23, 17, 30);
      final TaskStore store = TaskStore(_FakeTaskApi(), clock: () => instant);
      addTearDown(store.dispose);

      expect(store.today, DateTime(2026, 11, 23));

      store.setTimeZone('Asia/Shanghai');
      expect(store.today, DateTime(2026, 11, 24));
      expect(store.untilNextDay, const Duration(hours: 22, minutes: 30));

      store.setTimeZone(null);
      expect(store.today, DateTime(2026, 11, 23));
    });

    test(
      'createTask sends a local date and inserts the server result',
      () async {
        final _FakeTaskApi api = _FakeTaskApi();
        final TaskStore store = TaskStore(api, clock: () => _now);
        await store.load();

        final TaskData created = await store.createTask(
          title: 'Write recap',
          scheduledOn: DateTime(2026, 11, 17),
          scheduledTime: '09:30',
          priority: 1,
          isTriaged: true,
        );

        expect(api.lastCreatePayload!['scheduled_on'], '2026-11-17');
        expect(api.lastCreatePayload!['scheduled_time'], '09:30');
        expect(api.lastCreatePayload!['reminder'], 'at_time');
        expect(api.lastCreatePayload!['triaged'], isTrue);
        expect(api.lastCreatePayload!['client_request_id'], isNotEmpty);
        expect(created.scheduledAt, const TimeOfDay(hour: 9, minute: 30));
        expect(store.tasks.first.id, created.id);
        expect(store.todayTasks.single.id, created.id);
      },
    );

    test('highlighting a task clears peers on the same local day', () async {
      final TaskData taskA = _task(
        'a',
        highlighted: true,
        scheduledOn: DateTime(2026, 11, 17),
      );
      final TaskData taskB = _task('b', scheduledOn: DateTime(2026, 11, 17));
      final _FakeTaskApi api = _FakeTaskApi(
        tasks: <TaskData>[
          taskA,
          taskB,
          _task('other', scheduledOn: DateTime(2026, 11, 18)),
        ],
      );
      final TaskStore store = TaskStore(api, clock: () => _now);
      await store.load();

      await store.updateTask('b', <String, dynamic>{'is_highlighted': true});

      expect(store.taskById('a')!.isHighlighted, isFalse);
      expect(store.taskById('b')!.isHighlighted, isTrue);
    });

    test('重复规则把开始日计为第一次，即使不匹配星期选择', () {
      final TaskData custom = _task(
        'custom',
        seriesId: 'custom-series',
        scheduledOn: DateTime(2026, 11, 15),
        seriesStartOn: DateTime(2026, 11, 15),
        repeatKind: 'custom',
        repeatWeekdays: const <int>[2],
      );
      expect(custom.coversDay(DateTime(2026, 11, 15)), isTrue);
      expect(custom.coversDay(DateTime(2026, 11, 16)), isFalse);
      expect(custom.coversDay(DateTime(2026, 11, 24)), isTrue);
    });

    test('重复任务按日期完成，补做昨天不会完成今天', () async {
      final TaskData recurring = _task(
        'daily',
        scheduledOn: DateTime(2026, 11, 16),
        seriesId: 'series-daily',
        seriesStartOn: DateTime(2026, 11, 16),
        contextOn: DateTime(2026, 11, 17),
        missedOn: DateTime(2026, 11, 16),
        repeatKind: 'daily',
      );
      final _FakeTaskApi api = _FakeTaskApi(tasks: <TaskData>[recurring]);
      final TaskStore store = TaskStore(api, clock: () => _now);
      addTearDown(store.dispose);
      await store.load();

      await store.setDone('daily', true, on: DateTime(2026, 11, 16));
      expect(api.lastUpdatePayload!['on'], '2026-11-16');
      expect(store.taskById('daily')!.doneOn(DateTime(2026, 11, 16)), isTrue);
      expect(store.taskById('daily')!.doneOn(DateTime(2026, 11, 17)), isFalse);
      expect(store.allTasks.single.missedOn, isNull);
      expect(store.todayTasks.map((TaskData t) => t.id), <String>['daily']);

      await store.setDone('daily', true);
      expect(api.lastUpdatePayload!['on'], '2026-11-17');
      expect(store.taskById('daily')!.doneOn(DateTime(2026, 11, 17)), isTrue);
      expect(store.todayTasks.single.id, 'daily');
      expect(store.allTasks.single.doneOn(DateTime(2026, 11, 18)), isFalse);
    });

    test('跨日后重复任务恢复为未完成', () async {
      DateTime current = _now;
      final _FakeTaskApi api = _FakeTaskApi(
        tasks: <TaskData>[
          _task(
            'daily',
            scheduledOn: DateTime(2026, 11, 17),
            seriesId: 'series-daily',
            seriesStartOn: DateTime(2026, 11, 17),
            repeatKind: 'daily',
          ),
        ],
      );
      final TaskStore store = TaskStore(api, clock: () => current);
      addTearDown(store.dispose);
      await store.load();
      await store.setDone('daily', true);
      expect(store.taskById('daily')!.doneOn(DateTime(2026, 11, 17)), isTrue);

      current = DateTime(2026, 11, 18, 9, 30);
      store.refreshToday();
      expect(store.taskById('daily')!.doneOn(store.today), isFalse);
      expect(store.todayTasks.single.id, 'daily');
    });

    test('跳过今天仍保留未来日历和提醒使用的任务', () async {
      final _FakeTaskApi api = _FakeTaskApi(
        tasks: <TaskData>[
          _task(
            'daily',
            scheduledOn: DateTime(2026, 11, 17),
            seriesId: 'series-daily',
            seriesStartOn: DateTime(2026, 11, 17),
            repeatKind: 'daily',
          ),
        ],
      );
      final TaskStore store = TaskStore(api, clock: () => _now);
      addTearDown(store.dispose);
      await store.load();

      await store.setSkipped('daily');
      expect(store.tasks, isEmpty);
      expect(store.allTasks.single.id, 'daily');
      expect(store.allTasks.single.skippedOn(DateTime(2026, 11, 17)), isTrue);
      expect(store.allTasks.single.coversDay(DateTime(2026, 11, 18)), isTrue);
    });

    test('离线完成保留目标日期到待回放队列', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final TaskOutbox outbox = TaskOutbox(prefs: prefs);
      final _FakeTaskApi api = _FakeTaskApi(
        tasks: <TaskData>[
          _task(
            'daily',
            scheduledOn: DateTime(2026, 11, 16),
            seriesId: 'series-daily',
            seriesStartOn: DateTime(2026, 11, 16),
            missedOn: DateTime(2026, 11, 16),
            repeatKind: 'daily',
          ),
        ],
      )..failUpdates = true;
      final TaskStore store = TaskStore(api, clock: () => _now, outbox: outbox);
      addTearDown(store.dispose);
      store.bindUser('user-offline');
      await store.load();

      await store.setDone('daily', true, on: DateTime(2026, 11, 16));
      expect(store.offline, isTrue);
      expect(store.taskById('daily')!.doneOn(DateTime(2026, 11, 16)), isTrue);
      expect(store.taskById('daily')!.doneOn(DateTime(2026, 11, 17)), isFalse);
      expect(store.allTasks.single.missedOn, isNull);
      final List<PendingTaskOp> pending = outbox.read('user-offline');
      expect(pending.single.payload['on'], '2026-11-16');
      expect(pending.single.payload['done'], isTrue);
    });

    test('skipped occurrences disappear from every open list', () async {
      final _FakeTaskApi api = _FakeTaskApi(
        tasks: <TaskData>[
          _task('a', scheduledOn: DateTime(2026, 11, 17)),
          _task('b', scheduledOn: DateTime(2026, 11, 17)),
        ],
      );
      final TaskStore store = TaskStore(api, clock: () => _now);
      await store.load();

      await store.setSkipped('a');

      expect(store.tasks.map((TaskData t) => t.id), <String>['b']);
      expect(store.todayTasks.map((TaskData t) => t.id), <String>['b']);
      expect(store.inboxTasks.map((TaskData t) => t.id), <String>['b']);
    });

    test('bindUser resets cached account data', () async {
      final _FakeTaskApi api = _FakeTaskApi(
        tasks: <TaskData>[_task('a')],
        projects: <ProjectData>[_project('p1')],
      );
      final TaskStore store = TaskStore(api, clock: () => _now);
      await store.load();
      expect(store.tasks, isNotEmpty);

      store.bindUser('user-2');

      expect(store.tasks, isEmpty);
      expect(store.projects, isEmpty);
      expect(store.loaded, isFalse);
    });
  });

  group('remote InboxStore', () {
    test('reads projects and tasks from TaskStore', () async {
      final _FakeTaskApi api = _FakeTaskApi(
        projects: <ProjectData>[
          _project('p1', name: 'Launch', taskCount: 3, doneCount: 1),
        ],
        tasks: <TaskData>[
          _task('a', title: 'Ship it', projectId: 'p1', projectName: 'Launch'),
          _task('b', done: true),
        ],
      );
      final TaskStore store = TaskStore(api, clock: () => _now);
      await store.load();
      final InboxStore inbox = InboxStore(remote: store);
      addTearDown(inbox.dispose);
      addTearDown(store.dispose);

      expect(inbox.attached, isTrue);
      expect(inbox.pendingCount, 1);
      // 「Ship it」有项目，已经算有归宿，不再需要整理。
      expect(inbox.triageCount, 0);
      expect(inbox.projects.single.name, 'Launch');
      expect(inbox.projects.single.total, 3);
      expect(inbox.projectTasks('p1').single.titleKey, 'Ship it');
      expect(inbox.sharedProjects, isEmpty);
    });

    test(
      'capture, triage, and project moves write through TaskStore',
      () async {
        final _FakeTaskApi api = _FakeTaskApi(
          projects: <ProjectData>[_project('p1', name: 'Launch')],
          tasks: <TaskData>[_task('old', title: 'Old item')],
        );
        final TaskStore store = TaskStore(api, clock: () => _now);
        await store.load();
        final InboxStore inbox = InboxStore(remote: store);
        addTearDown(inbox.dispose);
        addTearDown(store.dispose);

        final InboxTask captured = await inbox.addCaptured(
          title: 'Call the bank',
          priority: InboxPriority.p1,
          scheduledOn: DateTime(2026, 11, 17),
          scheduledTime: const TimeOfDay(hour: 9, minute: 30),
          durationMinutes: 90,
          reminder: 'ten_minutes_before',
        );

        expect(captured.titleKey, 'Call the bank');
        expect(api.lastCreatePayload!['title'], 'Call the bank');
        expect(api.lastCreatePayload!['scheduled_on'], '2026-11-17');
        expect(api.lastCreatePayload!['priority'], 1);
        expect(api.lastCreatePayload!['duration_minutes'], 90);
        expect(api.lastCreatePayload!['reminder'], 'ten_minutes_before');
        expect(api.lastCreatePayload!['triaged'], isFalse);
        expect(store.tasks, hasLength(2));
        // 带日期 = 已经有归宿，不进入整理队列。
        expect(
          inbox.triageQueue.map((InboxTask t) => t.id),
          isNot(contains(captured.id)),
        );
        expect(inbox.triageCount, 1); // 只剩没有日期 / 项目的 Old item

        // 「以后」：清掉日期并写入搁置标记。
        await inbox.schedule(captured.id, InboxBucket.someday);
        expect(store.taskById(captured.id)!.triaged, isTrue);
        expect(store.taskById(captured.id)!.scheduledOn, isNull);

        await inbox.assignToProject(captured.id, 'p1');
        expect(store.taskById(captured.id)!.projectId, 'p1');
        expect(store.taskById(captured.id)!.projectName, 'Launch');
        // 项目本身就是归宿，搁置标记随之清掉。
        expect(store.taskById(captured.id)!.triaged, isFalse);
        expect(inbox.projectTasks('p1').single.id, captured.id);

        await inbox.toggleDone(captured.id);
        expect(store.taskById(captured.id)!.done, isTrue);
        expect(inbox.pendingCount, 1);
      },
    );

    test('triage follows task state instead of a sticky flag', () async {
      final _FakeTaskApi api = _FakeTaskApi(
        projects: <ProjectData>[_project('p1', name: 'Launch')],
        tasks: <TaskData>[
          _task('dated', scheduledOn: DateTime(2026, 11, 24)),
          _task('projected', projectId: 'p1', projectName: 'Launch'),
          _task('parked', triaged: true),
          _task('bare'),
        ],
      );
      final TaskStore store = TaskStore(api, clock: () => _now);
      await store.load();
      final InboxStore inbox = InboxStore(remote: store);
      addTearDown(inbox.dispose);
      addTearDown(store.dispose);

      expect(inbox.triageQueue.map((InboxTask t) => t.id), <String>['bare']);

      // 去掉日期 / 项目 / 搁置，任务会实时回到整理队列。
      await store.updateTask('dated', <String, dynamic>{'scheduled_on': null});
      await store.updateTask('projected', <String, dynamic>{
        'project_id': null,
      });
      await store.updateTask('parked', <String, dynamic>{'triaged': false});
      expect(inbox.triageQueue.map((InboxTask t) => t.id), <String>[
        'dated',
        'projected',
        'parked',
        'bare',
      ]);

      // 再给它一个归宿（这里点「以后」），又会离开。
      await store.updateTask('bare', <String, dynamic>{'triaged': true});
      expect(
        inbox.triageQueue.map((InboxTask t) => t.id),
        isNot(contains('bare')),
      );
    });

    test('capture with only a time fills the nearest upcoming day', () async {
      final _FakeTaskApi api = _FakeTaskApi();
      final TaskStore store = TaskStore(api, clock: () => _now);
      await store.load();
      final InboxStore inbox = InboxStore(remote: store);
      addTearDown(inbox.dispose);
      addTearDown(store.dispose);

      // 现在是 09:30：15:00 还没到 → 今天。
      await inbox.addCaptured(
        title: 'Standup',
        scheduledTime: const TimeOfDay(hour: 15, minute: 0),
      );
      expect(api.lastCreatePayload!['scheduled_on'], '2026-11-17');
      expect(api.lastCreatePayload!['scheduled_time'], '15:00');

      // 09:00 已经过了 → 明天。
      await inbox.addCaptured(
        title: 'Breakfast',
        scheduledTime: const TimeOfDay(hour: 9, minute: 0),
      );
      expect(api.lastCreatePayload!['scheduled_on'], '2026-11-18');
      expect(api.lastCreatePayload!['scheduled_time'], '09:00');
    });

    test('manual no-date capture clears time and recurrence fields', () async {
      final _FakeTaskApi api = _FakeTaskApi();
      final TaskStore store = TaskStore(api, clock: () => _now);
      await store.load();
      final InboxStore inbox = InboxStore(remote: store);
      addTearDown(inbox.dispose);
      addTearDown(store.dispose);

      await inbox.addCaptured(
        title: 'Unscheduled',
        scheduledTime: const TimeOfDay(hour: 15, minute: 0),
        endOn: DateTime(2026, 11, 20),
        dailyReminderTime: '09:00',
        repeatKind: 'daily',
        reminder: 'at_time',
        inferDateFromTime: false,
      );

      expect(api.lastCreatePayload!['scheduled_on'], isNull);
      expect(api.lastCreatePayload!['scheduled_time'], isNull);
      expect(api.lastCreatePayload!['end_on'], isNull);
      expect(api.lastCreatePayload!['daily_reminder_time'], isNull);
      expect(api.lastCreatePayload!['repeat_kind'], 'never');
      expect(api.lastCreatePayload!['reminder'], 'none');
    });

    test('creating and deleting a project stays in sync', () async {
      final _FakeTaskApi api = _FakeTaskApi();
      final TaskStore store = TaskStore(api, clock: () => _now);
      await store.load();
      final InboxStore inbox = InboxStore(remote: store);
      addTearDown(inbox.dispose);
      addTearDown(store.dispose);

      final InboxProject created = await inbox.createProject(
        name: 'Studio',
        color: InboxProjectColor.purple,
        icon: InboxProjectIcon.hash,
        view: InboxProjectView.list,
      );
      expect(store.projectById(created.id)!.name, 'Studio');
      expect(inbox.projects.single.id, created.id);

      await inbox.deleteProject(created.id);
      expect(store.projects, isEmpty);
    });
  });

  test('errors surface without throwing from load', () async {
    final TaskStore store = TaskStore(_FailingTaskApi(), clock: () => _now);
    await store.load();
    expect(store.error, isNotNull);
    expect(store.loaded, isFalse);
    expect(store.loading, isFalse);
  });
}

class _FailingTaskApi extends _FakeTaskApi {
  @override
  Future<List<ProjectData>> listProjects() async =>
      throw const ApiException(detail: 'offline');
}
