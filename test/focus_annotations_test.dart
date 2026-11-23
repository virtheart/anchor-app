import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_store.dart';

/// 只回答注解与空任务列表；其余接口不该在这次测试里被调用。
class _AnnotationApi implements TaskApi {
  _AnnotationApi(this._answer);

  Top3Annotations _answer;
  int calls = 0;
  DateTime? lastDay;

  void respond(Top3Annotations next) => _answer = next;

  @override
  Future<Top3Annotations> fetchTop3Annotations(DateTime day) async {
    calls += 1;
    lastDay = day;
    return _answer;
  }

  @override
  Future<List<TaskData>> listTasks() async => const <TaskData>[];

  @override
  Future<List<ProjectData>> listProjects() async => const <ProjectData>[];

  @override
  Future<List<TaskData>> listProjectTasks(String projectId) async =>
      const <TaskData>[];

  @override
  Future<ProjectData> createProject({
    required String name,
    String icon = 'hash',
    String color = 'blue',
    String defaultView = 'list',
    DateTime? dueOn,
  }) async => throw UnimplementedError();

  @override
  Future<ProjectData> updateProject(
    String projectId,
    Map<String, dynamic> patch,
  ) async => throw UnimplementedError();

  @override
  Future<void> deleteProject(String projectId) async =>
      throw UnimplementedError();

  @override
  Future<TaskData> createTask(Map<String, dynamic> payload) async =>
      throw UnimplementedError();

  @override
  Future<TaskData> updateTask(String taskId, Map<String, dynamic> patch) async =>
      throw UnimplementedError();

  @override
  Future<List<TaskData>> setTop3(DateTime day, List<String> taskIds) async =>
      throw UnimplementedError();

  @override
  Future<void> deleteTask(String taskId, {String scope = 'this'}) async =>
      throw UnimplementedError();
}

void main() {
  group('Top3Annotations', () {
    test('解析 reasons / flags，忽略脏数据', () {
      final Top3Annotations parsed = Top3Annotations.fromJson(
        <String, dynamic>{
          'status': 'ready',
          'reasons': <String, dynamic>{
            'a': '这两件拖了两天，明天开会就来不及',
            'b': 123,
          },
          'flags': <dynamic>['三件加起来约 6 小时，今天只剩 90 分钟', null],
        },
      );

      expect(parsed.ready, isTrue);
      expect(parsed.reasons.keys, <String>['a']);
      expect(parsed.flags, hasLength(1));
    });

    test('缺字段时是 idle，不抛异常（老服务端兼容）', () {
      final Top3Annotations parsed = Top3Annotations.fromJson(
        <String, dynamic>{},
      );
      expect(parsed.status, 'idle');
      expect(parsed.reasons, isEmpty);
      expect(parsed.flags, isEmpty);
      expect(parsed.ready, isFalse);
    });
  });

  group('TaskStore 注解', () {
    test('load 之后能按 task_id 取到理由与体检提示', () async {
      final _AnnotationApi api = _AnnotationApi(
        const Top3Annotations(
          status: 'ready',
          reasons: <String, String>{'task-1': '今天不动，明天评审就赶不上'},
          flags: <String>['三件加起来 6 小时，你只剩 90 分钟'],
        ),
      );
      final TaskStore store = TaskStore(api);
      addTearDown(store.dispose);

      await store.load();
      // 注解是 fire-and-forget，等它跑完。
      await store.loadFocusAnnotations();

      expect(store.focusAnnotations.ready, isTrue);
      expect(store.aiReasonFor('task-1'), '今天不动，明天评审就赶不上');
      expect(store.aiReasonFor('task-2'), isNull);
      expect(store.focusFlags, hasLength(1));
    });

    test('pending 会再要一次，拿到 ready 就停', () async {
      final _AnnotationApi api = _AnnotationApi(
        const Top3Annotations(status: 'pending'),
      );
      final TaskStore store = TaskStore(api);
      addTearDown(store.dispose);

      await store.load();
      final Future<void> pendingLoad = store.loadFocusAnnotations();
      // 第一次 pending，等 1.2 秒后重试；重试前把服务端状态改成 ready。
      await Future<void>.delayed(const Duration(milliseconds: 100));
      api.respond(
        const Top3Annotations(
          status: 'ready',
          reasons: <String, String>{'task-1': '逾期两天了'},
        ),
      );
      await pendingLoad;

      expect(store.focusAnnotations.ready, isTrue);
      expect(store.aiReasonFor('task-1'), '逾期两天了');
      expect(api.calls, greaterThanOrEqualTo(2));
    });

    test('接口炸了不影响任务加载，注解保持为空', () async {
      final _AnnotationApi api = _ThrowingApi();
      final TaskStore store = TaskStore(api);
      addTearDown(store.dispose);

      await store.load();
      await store.loadFocusAnnotations();

      expect(store.loaded, isTrue);
      expect(store.focusAnnotations.reasons, isEmpty);
    });
  });
}

class _ThrowingApi extends _AnnotationApi {
  _ThrowingApi() : super(Top3Annotations.none);

  @override
  Future<Top3Annotations> fetchTop3Annotations(DateTime day) async =>
      throw const FormatException('boom');
}
