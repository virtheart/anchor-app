import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/task_api.dart';

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// 全部任务与项目的内存快照。页面只读这里，写操作回服务端后替换对应项。
class TaskStore extends ChangeNotifier {
  TaskStore(this._api, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final TaskApi _api;
  final DateTime Function() _clock;

  List<TaskData> _tasks = const <TaskData>[];
  List<ProjectData> _projects = const <ProjectData>[];

  /// 共享项目的任务按项目缓存：项目页展示所有成员的任务，个人页仍然只看
  /// 自己创建的。写操作会把两份缓存一起更新，避免切页后数字不一致。
  final Map<String, List<TaskData>> _projectTasks = <String, List<TaskData>>{};
  final Map<String, Future<void>?> _projectLoads = <String, Future<void>>{};
  DateTime _today = _dateOnly(DateTime.now());
  bool _loading = false;
  bool _loaded = false;
  String? _error;
  String? _userId;
  Future<void>? _loadOperation;
  int _requestSequence = 0;
  bool _disposed = false;

  List<TaskData> get tasks => List<TaskData>.unmodifiable(
    _tasks.where((TaskData task) => !task.skipped),
  );
  List<ProjectData> get projects => List<ProjectData>.unmodifiable(_projects);
  DateTime get today => _today;

  /// 当前时刻（走注入的 clock，便于测试）。
  DateTime get now => _clock();
  bool get loading => _loading;
  bool get loaded => _loaded;
  String? get error => _error;
  String? get userId => _userId;

  List<TaskData> get openTasks =>
      tasks.where((TaskData task) => !task.done).toList(growable: false);

  List<TaskData> get todayTasks => tasks
      .where((TaskData task) => task.isScheduledOn(_today))
      .toList(growable: false);

  List<TaskData> get todayTop3 => todayTasks
      .where((TaskData task) => task.todayGroup == 'top3')
      .toList(growable: false);

  List<TaskData> get todayLater => todayTasks
      .where((TaskData task) => task.todayGroup != 'top3')
      .toList(growable: false);

  List<TaskData> get inboxTasks =>
      tasks.where((TaskData task) => !task.done).toList(growable: false);

  /// 明天起 7 天内的未完成任务，按日期 + 时间排序；全天任务排在当天最前。
  List<TaskData> get upcomingTasks {
    final DateTime start = _today.add(const Duration(days: 1));
    final DateTime end = _today.add(const Duration(days: 7));
    final List<TaskData> list = tasks.where((TaskData task) {
      final DateTime? day = task.scheduledOn;
      return !task.done &&
          day != null &&
          !day.isBefore(start) &&
          !day.isAfter(end);
    }).toList();
    list.sort((TaskData a, TaskData b) {
      final int byDay = a.scheduledOn!.compareTo(b.scheduledOn!);
      if (byDay != 0) return byDay;
      return (a.scheduledTime ?? '').compareTo(b.scheduledTime ?? '');
    });
    return list;
  }

  ProjectData? projectById(String? projectId) {
    if (projectId == null) return null;
    for (final ProjectData project in _projects) {
      if (project.id == projectId) return project;
    }
    return null;
  }

  TaskData? taskById(String? taskId) {
    if (taskId == null) return null;
    for (final TaskData task in _tasks) {
      if (task.id == taskId) return task;
    }
    for (final List<TaskData> list in _projectTasks.values) {
      for (final TaskData task in list) {
        if (task.id == taskId) return task;
      }
    }
    return null;
  }

  List<TaskData> projectTasks(String projectId) => List<TaskData>.unmodifiable(
    _projectTasks[projectId] ?? const <TaskData>[],
  );

  bool projectTasksLoaded(String projectId) =>
      _projectTasks.containsKey(projectId);

  bool projectTasksLoading(String projectId) =>
      _projectLoads[projectId] != null;

  Future<void> loadProjectTasks(String projectId, {bool force = false}) {
    final Future<void>? running = _projectLoads[projectId];
    if (running != null) return running;
    if (_projectTasks.containsKey(projectId) && !force) {
      return Future<void>.value();
    }
    final Future<void> operation = _performProjectLoad(projectId);
    _projectLoads[projectId] = operation;
    return operation.whenComplete(() {
      if (identical(_projectLoads[projectId], operation)) {
        _projectLoads.remove(projectId);
      }
    });
  }

  Future<void> _performProjectLoad(String projectId) async {
    notifyListeners();
    try {
      final List<TaskData> tasks = await _api.listProjectTasks(projectId);
      if (_disposed) return;
      _projectTasks[projectId] = tasks;
      _projectLoads.remove(projectId);
    } on ApiException catch (error) {
      debugPrint('TaskStore.loadProjectTasks failed: $error');
    } finally {
      if (!_disposed) notifyListeners();
    }
  }

  void bindUser(String? userId) {
    if (_userId == userId) return;
    _userId = userId;
    _tasks = const <TaskData>[];
    _projects = const <ProjectData>[];
    _projectTasks.clear();
    _projectLoads.clear();
    _loaded = false;
    _loading = false;
    _error = null;
    _loadOperation = null;
    _today = _dateOnly(_clock());
    notifyListeners();
  }

  void refreshToday() {
    final DateTime next = _dateOnly(_clock());
    if (next == _today) return;
    _today = next;
    notifyListeners();
  }

  Future<void> load({bool force = false}) {
    final Future<void>? running = _loadOperation;
    if (running != null) return running;
    if (_loaded && !force) return Future<void>.value();

    final Future<void> operation = _performLoad();
    _loadOperation = operation;
    return operation.whenComplete(() {
      if (identical(_loadOperation, operation)) {
        _loadOperation = null;
      }
    });
  }

  Future<void> _performLoad() async {
    _loading = true;
    _error = null;
    _today = _dateOnly(_clock());
    // load() 常从 didChangeDependencies 触发；此时同步通知会让
    // TaskStoreScope 在子树构建期间标脏，推迟到当前帧之后再发。
    scheduleMicrotask(() {
      if (!_disposed) notifyListeners();
    });
    try {
      final List<ProjectData> projects = await _api.listProjects();
      final List<TaskData> tasks = await _api.listTasks();
      _projects = projects;
      _tasks = tasks;
      _loaded = true;
    } on ApiException catch (error) {
      debugPrint('TaskStore.load failed: $error');
      _error = error.detail ?? '任务加载失败，请检查网络后重试';
    } catch (error) {
      debugPrint('TaskStore.load failed: $error');
      _error = '任务加载失败，请检查网络后重试';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<TaskData> createTask({
    required String title,
    String description = '',
    String? projectId,
    String? sectionId,
    int priority = 4,
    DateTime? scheduledOn,
    String? scheduledTime,
    int? durationMinutes,
    String todayGroup = 'later',
    bool? isHighlighted,
    bool isTriaged = false,
    String reminder = 'ten_minutes_before',
    bool remindAtPlace = false,
    String repeatKind = 'never',
    List<int> repeatWeekdays = const <int>[],
    String repeatEnd = 'never',
    DateTime? repeatEndOn,
    int? repeatCount,
    List<String> labels = const <String>[],
    String? clientRequestId,
    String? assigneeUserId,
  }) async {
    final String? scheduledDate = scheduledOn == null
        ? null
        : formatApiDate(scheduledOn);
    final String? repeatEndDate = repeatEndOn == null
        ? null
        : formatApiDate(repeatEndOn);
    final TaskData task = await _api.createTask(<String, dynamic>{
      'title': title,
      'description': description,
      'project_id': ?projectId,
      'section_id': ?sectionId,
      'priority': priority,
      'scheduled_on': ?scheduledDate,
      'scheduled_time': ?scheduledTime,
      'duration_minutes': ?durationMinutes,
      'today_group': todayGroup,
      'is_highlighted': ?isHighlighted,
      'triaged': isTriaged,
      'reminder': reminder,
      'remind_at_place': remindAtPlace,
      'repeat_kind': repeatKind,
      'repeat_weekdays': repeatWeekdays,
      'repeat_end': repeatEnd,
      'repeat_end_on': ?repeatEndDate,
      'repeat_count': ?repeatCount,
      'labels': labels,
      'client_request_id': clientRequestId ?? _newRequestId(),
      'assignee_user_id': ?assigneeUserId,
    });
    _tasks = <TaskData>[task, ..._tasks];
    if (task.projectId != null) {
      final List<TaskData>? cached = _projectTasks[task.projectId];
      if (cached != null) {
        _projectTasks[task.projectId!] = <TaskData>[task, ...cached];
      }
    }
    notifyListeners();
    _reloadProjectsQuietly();
    return task;
  }

  Future<TaskData> updateTask(String taskId, Map<String, dynamic> patch) async {
    final TaskData? before = taskById(taskId);
    final TaskData updated = await _api.updateTask(taskId, patch);
    if (patch['is_highlighted'] == true) {
      final DateTime? day = updated.scheduledOn;
      if (day != null) {
        List<TaskData> cleared(List<TaskData> list) => list
            .map((TaskData task) {
              if (task.id == updated.id) return updated;
              if (task.isHighlighted && task.isScheduledOn(day)) {
                return task.copyWith(isHighlighted: false);
              }
              return task;
            })
            .toList(growable: false);
        _tasks = cleared(_tasks);
        for (final MapEntry<String, List<TaskData>> entry
            in _projectTasks.entries) {
          _projectTasks[entry.key] = cleared(entry.value);
        }
      } else {
        _replaceTask(updated);
      }
    } else {
      _replaceTask(updated);
    }
    notifyListeners();
    if (_needsOccurrenceReload(before, patch)) {
      await _reloadTasksQuietly();
    }
    _reloadProjectsQuietly();
    return updated;
  }

  Future<TaskData> setDone(String taskId, bool done) =>
      updateTask(taskId, <String, dynamic>{'done': done});

  Future<TaskData> setSkipped(String taskId) =>
      updateTask(taskId, <String, dynamic>{'skipped': true});

  Future<TaskData> setTriaged(String taskId, bool triaged) =>
      updateTask(taskId, <String, dynamic>{'triaged': triaged});

  Future<void> deleteTask(String taskId, {String scope = 'this'}) async {
    final TaskData? removed = taskById(taskId);
    await _api.deleteTask(taskId, scope: scope);
    _tasks = _tasks
        .where((TaskData task) => task.id != taskId)
        .toList(growable: false);
    for (final MapEntry<String, List<TaskData>> entry
        in _projectTasks.entries) {
      _projectTasks[entry.key] = entry.value
          .where((TaskData task) => task.id != taskId)
          .toList(growable: false);
    }
    notifyListeners();
    if (removed?.seriesId != null || scope == 'future') {
      await _reloadTasksQuietly();
    }
    _reloadProjectsQuietly();
  }

  Future<ProjectData> createProject({
    required String name,
    String icon = 'hash',
    String color = 'blue',
    String defaultView = 'list',
    DateTime? dueOn,
  }) async {
    final ProjectData project = await _api.createProject(
      name: name,
      icon: icon,
      color: color,
      defaultView: defaultView,
      dueOn: dueOn,
    );
    _projects = <ProjectData>[..._projects, project];
    notifyListeners();
    return project;
  }

  Future<ProjectData> updateProject(
    String projectId,
    Map<String, dynamic> patch,
  ) async {
    final ProjectData updated = await _api.updateProject(projectId, patch);
    _projects = _projects
        .map((ProjectData item) => item.id == updated.id ? updated : item)
        .toList(growable: false);
    notifyListeners();
    return updated;
  }

  Future<void> deleteProject(String projectId) async {
    await _api.deleteProject(projectId);
    _projects = _projects
        .where((ProjectData project) => project.id != projectId)
        .toList(growable: false);
    _tasks = _tasks
        .where((TaskData task) => task.projectId != projectId)
        .toList(growable: false);
    notifyListeners();
  }

  /// 完成 / 跳过 / 修改重复规则都会让后端推进或重算下一次 occurrence；
  /// 本地只有当前这条的返回值，必须重新拉取才能看到新生成的任务。
  bool _needsOccurrenceReload(TaskData? before, Map<String, dynamic> patch) {
    if (patch['scope'] == 'future') return true;
    if (before == null) return false;
    if ((patch['done'] == true || patch['skipped'] == true) &&
        before.seriesId != null) {
      return true;
    }
    if (patch.containsKey('repeat_kind') &&
        patch['repeat_kind'] != before.repeatKind) {
      return true;
    }
    if (patch.containsKey('repeat_weekdays')) {
      final List<int> next =
          (patch['repeat_weekdays'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<int>()
              .toList()
            ..sort();
      final List<int> current = List<int>.of(before.repeatWeekdays)..sort();
      if (!listEquals(next, current)) return true;
    }
    if (patch.containsKey('repeat_end') &&
        patch['repeat_end'] != before.repeatEnd) {
      return true;
    }
    if (patch.containsKey('repeat_end_on')) {
      final DateTime? next = parseApiDate(patch['repeat_end_on'] as String?);
      if (!_sameDate(next, before.repeatEndOn)) return true;
    }
    if (patch.containsKey('repeat_count') &&
        patch['repeat_count'] != before.repeatCount) {
      return true;
    }
    return false;
  }

  static bool _sameDate(DateTime? a, DateTime? b) =>
      a?.year == b?.year && a?.month == b?.month && a?.day == b?.day;

  Future<void> _reloadTasksQuietly() async {
    try {
      final List<TaskData> tasks = await _api.listTasks();
      if (_disposed) return;
      _tasks = tasks;
      final List<String> projectIds = List<String>.of(_projectTasks.keys);
      for (final String projectId in projectIds) {
        await loadProjectTasks(projectId, force: true);
      }
      notifyListeners();
    } on ApiException {
      // 写入已成功；下一次加载会补齐新生成的 occurrence。
    }
  }

  /// 接受邀请、切换账号等需要重新对齐全部项目与任务的场景。
  Future<void> refreshAll() async {
    _projectTasks.clear();
    await load(force: true);
    for (final ProjectData project in _projects) {
      await loadProjectTasks(project.id, force: true);
    }
  }

  void _replaceTask(TaskData updated) {
    _tasks = _tasks
        .map((TaskData task) => task.id == updated.id ? updated : task)
        .toList(growable: false);
    for (final MapEntry<String, List<TaskData>> entry
        in _projectTasks.entries) {
      _projectTasks[entry.key] = entry.value
          .map((TaskData task) => task.id == updated.id ? updated : task)
          .toList(growable: false);
    }
  }

  void _reloadProjectsQuietly() {
    Future<void>(() async {
      try {
        final List<ProjectData> projects = await _api.listProjects();
        if (_disposed) return;
        _projects = projects;
        notifyListeners();
      } on ApiException {
        // 任务写入已成功；项目计数稍后随下一次加载刷新。
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  String _newRequestId() {
    _requestSequence += 1;
    return 'app-${_clock().microsecondsSinceEpoch}-$_requestSequence';
  }
}
