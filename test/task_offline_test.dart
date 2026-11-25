import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_offline.dart';
import 'package:anchor_app/core/task_store.dart';

TaskData _task(String id, {String title = 'Task', bool done = false}) =>
    TaskData(
      id: id,
      title: title,
      description: '',
      priority: 3,
      done: done,
      triaged: false,
      todayGroup: 'later',
      isHighlighted: false,
      reminder: 'ten_minutes_before',
      repeatKind: 'never',
      repeatWeekdays: const <int>[],
      repeatEnd: 'never',
      labels: const <String>[],
      position: 0,
      subtasks: const <SubtaskData>[],
    );

class _FakeApi implements TaskApi {
  _FakeApi({this.offline = false, List<TaskData>? tasks})
    : tasks = List<TaskData>.of(tasks ?? const <TaskData>[]);

  bool offline;
  final List<TaskData> tasks;
  final List<String> updated = <String>[];
  final List<String> created = <String>[];
  int createCount = 0;
  Completer<void>? updateGate;
  Completer<void>? updateStarted;

  Never _offlineError() => throw const ApiException(detail: '网络连接失败');

  @override
  Future<List<ProjectData>> listProjects() async {
    if (offline) _offlineError();
    return const <ProjectData>[];
  }

  @override
  Future<List<TaskData>> listTasks() async {
    if (offline) _offlineError();
    return List<TaskData>.of(tasks);
  }

  @override
  Future<List<TaskData>> listProjectTasks(String projectId) async {
    if (offline) _offlineError();
    return const <TaskData>[];
  }

  @override
  Future<TaskData> createTask(Map<String, dynamic> payload) async {
    if (offline) _offlineError();
    createCount++;
    final TaskData task = _task(
      'server-$createCount',
      title: payload['title'] as String,
    );
    tasks.add(task);
    created.add(task.id);
    return task;
  }

  @override
  Future<List<TaskData>> setTop3(DateTime day, List<String> taskIds) async =>
      throw UnimplementedError();

  @override
  Future<Top3Annotations> fetchTop3Annotations(DateTime day) async =>
      Top3Annotations.none;

  @override
  Future<TaskData> updateTask(String taskId, Map<String, dynamic> patch) async {
    if (offline) _offlineError();
    updateStarted?.complete();
    await updateGate?.future;
    updated.add(taskId);
    final TaskData current = tasks.firstWhere(
      (TaskData item) => item.id == taskId,
    );
    final TaskData next = _task(
      taskId,
      title: patch['title'] as String? ?? current.title,
      done: patch['done'] as bool? ?? current.done,
    );
    final int index = tasks.indexWhere((TaskData item) => item.id == taskId);
    tasks[index] = next;
    return next;
  }

  @override
  Future<void> deleteTask(String taskId, {String scope = 'this'}) async {
    if (offline) _offlineError();
    tasks.removeWhere((TaskData item) => item.id == taskId);
  }

  @override
  Future<ProjectData> createProject({
    required String name,
    String icon = 'hash',
    String color = 'blue',
    String defaultView = 'list',
    DateTime? dueOn,
  }) => throw UnimplementedError();

  @override
  Future<ProjectData> updateProject(
    String projectId,
    Map<String, dynamic> patch,
  ) => throw UnimplementedError();

  @override
  Future<void> deleteProject(String projectId) => throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
  });

  test('冷启动从本地快照恢复任务', () async {
    TaskCache(prefs: prefs).saveTasks('u1', <TaskData>[_task('t1')]);
    final TaskStore store = TaskStore(
      _FakeApi(),
      cache: TaskCache(prefs: prefs),
      outbox: TaskOutbox(prefs: prefs),
    );
    store.bindUser('u1');
    expect(store.loaded, isTrue);
    expect(store.tasks.single.id, 't1');
    store.dispose();
  });

  test('断网加载保留快照并进入离线状态', () async {
    TaskCache(prefs: prefs).saveTasks('u1', <TaskData>[_task('t1')]);
    final TaskStore store = TaskStore(
      _FakeApi(offline: true),
      cache: TaskCache(prefs: prefs),
      outbox: TaskOutbox(prefs: prefs),
    );
    store.bindUser('u1');
    await store.load(force: true);
    expect(store.offline, isTrue);
    expect(store.error, isNull);
    expect(store.tasks.single.id, 't1');
    store.dispose();
  });

  test('离线勾选完成后入队，联网回放并清空队列', () async {
    TaskCache(prefs: prefs).saveTasks('u1', <TaskData>[_task('t1')]);
    final _FakeApi api = _FakeApi(
      offline: true,
      tasks: <TaskData>[_task('t1')],
    );
    final TaskStore store = TaskStore(
      api,
      cache: TaskCache(prefs: prefs),
      outbox: TaskOutbox(prefs: prefs),
    );
    store.bindUser('u1');
    await store.load();
    await store.setDone('t1', true);
    expect(store.tasks.single.done, isTrue);
    expect(store.pendingChanges, 1);
    expect(store.offline, isTrue);

    api.offline = false;
    await store.flushOutbox();
    expect(store.pendingChanges, 0);
    expect(api.updated, <String>['t1']);
    expect(store.tasks.single.done, isTrue);
    expect(store.offline, isFalse);
    store.dispose();
  });

  test('回放期间新增的离线操作不会被旧队列快照覆盖', () async {
    final TaskOutbox outbox = TaskOutbox(prefs: prefs);
    final TaskCache cache = TaskCache(prefs: prefs);
    cache.saveTasks('u1', <TaskData>[_task('t1')]);
    final _FakeApi api = _FakeApi(
      offline: true,
      tasks: <TaskData>[_task('t1')],
    );
    final TaskStore store = TaskStore(api, cache: cache, outbox: outbox);
    store.bindUser('u1');
    await store.load();
    await store.setDone('t1', true);

    api.offline = false;
    api.updateGate = Completer<void>();
    api.updateStarted = Completer<void>();
    final Future<void> replay = store.flushOutbox();
    await api.updateStarted!.future;
    api.offline = true;
    await store.setDone('t1', false);
    api.updateGate!.complete();
    await replay;

    expect(api.updated, <String>['t1']);
    expect(outbox.read('u1').single.payload['done'], isFalse);
    expect(store.pendingChanges, 1);
    store.dispose();
  });

  test('离线创建使用临时 id，回放后后续修改落到服务端 id', () async {
    final _FakeApi api = _FakeApi(offline: true);
    final TaskStore store = TaskStore(
      api,
      cache: TaskCache(prefs: prefs),
      outbox: TaskOutbox(prefs: prefs),
    );
    store.bindUser('u1');
    await store.load();
    final TaskData pending = await store.createTask(title: '离线任务');
    expect(pending.id, startsWith('local-'));
    await store.updateTask(pending.id, <String, dynamic>{'done': true});
    expect(store.pendingChanges, 2);

    api.offline = false;
    await store.flushOutbox();
    expect(api.created, <String>['server-1']);
    expect(api.updated, <String>['server-1']);
    expect(store.pendingChanges, 0);
    store.dispose();
  });
}
