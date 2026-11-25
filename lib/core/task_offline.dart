import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/task_api.dart';

/// 最近一次成功拉取的任务/项目快照，按账号分开存放。
///
/// 冷启动或断网时先把快照画出来，等网络恢复再由真实数据覆盖。
class TaskCache {
  TaskCache({this.prefs});

  final SharedPreferences? prefs;
  static const String _prefix = 'task_cache_v1';

  String _key(String userId, String scope) => '$_prefix:$userId:$scope';

  List<ProjectData>? readProjects(String userId) => _read(
    _key(userId, 'projects'),
    (Map<String, dynamic> json) => ProjectData.fromJson(json),
  );

  List<TaskData>? readTasks(String userId) => _read(
    _key(userId, 'tasks'),
    (Map<String, dynamic> json) => TaskData.fromJson(json),
  );

  List<TaskData>? readProjectTasks(String userId, String projectId) => _read(
    _key(userId, 'project:$projectId'),
    (Map<String, dynamic> json) => TaskData.fromJson(json),
  );

  void saveProjects(String userId, List<ProjectData> projects) =>
      _save(_key(userId, 'projects'), <Map<String, dynamic>>[
        for (final ProjectData project in projects) project.toJson(),
      ]);

  void saveTasks(String userId, List<TaskData> tasks) => _save(
    _key(userId, 'tasks'),
    <Map<String, dynamic>>[for (final TaskData task in tasks) task.toJson()],
  );

  void saveProjectTasks(
    String userId,
    String projectId,
    List<TaskData> tasks,
  ) => _save(_key(userId, 'project:$projectId'), <Map<String, dynamic>>[
    for (final TaskData task in tasks) task.toJson(),
  ]);

  void clear(String userId) {
    final SharedPreferences? prefs = this.prefs;
    if (prefs == null) return;
    for (final String key in prefs.getKeys().toList(growable: false)) {
      if (key.startsWith('$_prefix:$userId:')) {
        prefs.remove(key);
      }
    }
  }

  List<T>? _read<T>(String key, T Function(Map<String, dynamic>) parse) {
    final SharedPreferences? prefs = this.prefs;
    if (prefs == null) return null;
    final String? raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return null;
      return <T>[
        for (final dynamic item in decoded)
          if (item is Map<String, dynamic>) parse(item),
      ];
    } catch (_) {
      return null;
    }
  }

  void _save(String key, List<Map<String, dynamic>> items) {
    final SharedPreferences? prefs = this.prefs;
    if (prefs == null) return;
    try {
      prefs.setString(key, jsonEncode(items));
    } catch (_) {
      // 缓存写入失败不影响主流程；下一次成功加载会重新写入。
    }
  }
}

/// 一条等待回放的写操作。任务创建在离线时用临时 id，回放成功后把后续
/// 操作里的临时 id 替换成服务端 id。
class PendingTaskOp {
  const PendingTaskOp({
    required this.kind,
    required this.taskId,
    this.payload = const <String, dynamic>{},
    this.scope = 'this',
  });

  /// create / update / delete
  final String kind;
  final String taskId;
  final Map<String, dynamic> payload;
  final String scope;

  PendingTaskOp mapTaskId(String Function(String) map) => PendingTaskOp(
    kind: kind,
    taskId: map(taskId),
    payload: payload,
    scope: scope,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'kind': kind,
    'task_id': taskId,
    'payload': payload,
    'scope': scope,
  };

  static PendingTaskOp? fromJson(Map<String, dynamic> json) {
    final dynamic kind = json['kind'];
    final dynamic taskId = json['task_id'];
    if (kind is! String || taskId is! String) return null;
    final dynamic rawPayload = json['payload'];
    return PendingTaskOp(
      kind: kind,
      taskId: taskId,
      payload: rawPayload is Map<String, dynamic>
          ? rawPayload
          : const <String, dynamic>{},
      scope: json['scope'] as String? ?? 'this',
    );
  }
}

/// 持久化的待发队列：断网时的创建 / 修改 / 删除按顺序落在这里，联网后
/// 依次回放。服务端明确拒绝（4xx）的条目会被丢弃，网络错误则保留继续等。
class TaskOutbox {
  TaskOutbox({this.prefs});

  final SharedPreferences? prefs;
  Future<void> _writeQueue = Future<void>.value();
  static const String _prefix = 'task_outbox_v1';

  String _key(String userId) => '$_prefix:$userId';

  List<PendingTaskOp> read(String userId) {
    final String? raw = prefs?.getString(_key(userId));
    if (raw == null || raw.isEmpty) return const <PendingTaskOp>[];
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const <PendingTaskOp>[];
      return <PendingTaskOp>[
        for (final dynamic item in decoded)
          if (item is Map<String, dynamic>)
            if (PendingTaskOp.fromJson(item) case final PendingTaskOp op) op,
      ];
    } catch (_) {
      return const <PendingTaskOp>[];
    }
  }

  int count(String userId) => read(userId).length;

  Future<void> enqueue(String userId, PendingTaskOp op) =>
      replace(userId, <PendingTaskOp>[...read(userId), op]);

  Future<void> removeFirst(String userId, int count) =>
      _mutate(userId, (List<PendingTaskOp> ops) => ops.skip(count).toList());

  Future<void> replace(String userId, List<PendingTaskOp> ops) =>
      _mutate(userId, (_) => ops);

  Future<void> _mutate(
    String userId,
    List<PendingTaskOp> Function(List<PendingTaskOp>) mutate,
  ) {
    _writeQueue = _writeQueue.then((_) async {
      final SharedPreferences? prefs = this.prefs;
      if (prefs == null) return;
      final List<PendingTaskOp> ops = mutate(read(userId));
      if (ops.isEmpty) {
        await prefs.remove(_key(userId));
        return;
      }
      await prefs.setString(
        _key(userId),
        jsonEncode(<Map<String, dynamic>>[
          for (final PendingTaskOp op in ops) op.toJson(),
        ]),
      );
    });
    return _writeQueue;
  }
}
