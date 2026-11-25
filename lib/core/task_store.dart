import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_offline.dart';

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// 全部任务与项目的内存快照。页面只读这里，写操作回服务端后替换对应项。
class TaskStore extends ChangeNotifier {
  TaskStore(this._api, {DateTime Function()? clock, this.cache, this.outbox})
    : _clock = clock ?? DateTime.now;

  final TaskApi _api;
  final DateTime Function() _clock;
  final TaskCache? cache;
  final TaskOutbox? outbox;

  List<TaskData> _tasks = const <TaskData>[];
  List<ProjectData> _projects = const <ProjectData>[];

  /// 共享项目的任务按项目缓存：项目页展示所有成员的任务，个人页仍然只看
  /// 自己创建的。写操作会把两份缓存一起更新，避免切页后数字不一致。
  final Map<String, List<TaskData>> _projectTasks = <String, List<TaskData>>{};
  final Map<String, Future<void>?> _projectLoads = <String, Future<void>>{};
  late DateTime _today = _dateOnly(_clock());

  /// 用户档案时区（IANA）。为空或无法解析时，日期判断回退设备本地时区。
  String? _timeZone;
  bool _loading = false;
  bool _loaded = false;
  String? _error;
  String? _userId;
  Future<void>? _loadOperation;
  int _requestSequence = 0;
  bool _disposed = false;
  bool _offline = false;

  // ---- 「当前焦点」的 AI 注解：只解释，不参与排序 ----
  Top3Annotations _annotations = Top3Annotations.none;
  DateTime? _annotationDay;
  Future<void>? _annotationOperation;
  int _annotationRetries = 0;

  List<TaskData> get tasks => List<TaskData>.unmodifiable(
    _tasks
        .map((TaskData task) => _taskOn(task, _today))
        .where((TaskData task) => !task.skippedOn(_today)),
  );

  List<TaskData> get allTasks => List<TaskData>.unmodifiable(
    _tasks.map((TaskData task) => _taskOn(task, _today)),
  );
  List<ProjectData> get projects => List<ProjectData>.unmodifiable(_projects);
  DateTime get today => _today;

  /// 当前时刻（走注入的 clock，便于测试）。
  DateTime get now => _clock();

  /// 档案时区下的“墙上时间”。没有档案时区或无法解析时回退设备本地。
  DateTime get nowInZone {
    final String? name = _timeZone;
    if (name == null) return _clock();
    try {
      final tz.TZDateTime local = tz.TZDateTime.from(
        _clock(),
        tz.getLocation(name),
      );
      return DateTime(
        local.year,
        local.month,
        local.day,
        local.hour,
        local.minute,
        local.second,
      );
    } catch (_) {
      return _clock();
    }
  }

  /// 距离档案时区下一天 0 点还有多久（跨午夜刷新用）。
  Duration get untilNextDay {
    final String? name = _timeZone;
    if (name == null) {
      final DateTime current = _clock();
      return DateTime(
        current.year,
        current.month,
        current.day + 1,
      ).difference(current);
    }
    try {
      final tz.Location location = tz.getLocation(name);
      final tz.TZDateTime local = tz.TZDateTime.from(_clock(), location);
      final tz.TZDateTime next = tz.TZDateTime(
        location,
        local.year,
        local.month,
        local.day + 1,
      );
      return next.difference(_clock());
    } catch (_) {
      final DateTime current = _clock();
      return DateTime(
        current.year,
        current.month,
        current.day + 1,
      ).difference(current);
    }
  }

  String? get timeZone => _timeZone;

  /// 档案时区是判断“今天”的唯一权威；改动后立刻重算今天。
  void setTimeZone(String? iana) {
    final String? next = (iana == null || iana.isEmpty) ? null : iana;
    if (next == _timeZone) return;
    _timeZone = next;
    final DateTime day = _dateOnly(nowInZone);
    if (day == _today) return;
    _today = day;
    if (!_disposed) notifyListeners();
  }

  bool get loading => _loading;
  bool get loaded => _loaded;
  String? get error => _error;
  String? get userId => _userId;

  /// 最近一次加载没连上服务端，页面展示的是本地快照。
  bool get offline => _offline;

  /// 断网期间累计、尚未回放到服务端的写操作数量。
  int get pendingChanges =>
      _userId == null ? 0 : (outbox?.count(_userId!) ?? 0);

  List<TaskData> get openTasks => tasks
      .where((TaskData task) => !task.doneOn(_today))
      .toList(growable: false);

  List<TaskData> get todayTasks => tasks
      .where((TaskData task) => task.isScheduledOn(_today))
      .toList(growable: false);

  /// 某一天的 Top 3，按服务端保存的顺序返回；逾期任务也会包含在内。
  List<TaskData> top3For(DateTime day) {
    final DateTime target = _dateOnly(day);
    final List<TaskData> list =
        _tasks
            .map((TaskData task) => _taskOn(task, target))
            .where((TaskData task) {
              if (task.todayGroup != 'top3') return false;
              // 旧服务端只有 today_group，没有 top3_on，按原计划日期兼容。
              final DateTime? membership = task.top3On ?? task.scheduledOn;
              return membership != null && _dateOnly(membership) == target;
            })
            .toList(growable: false)
          ..sort(
            (TaskData a, TaskData b) =>
                (a.top3Position ?? 99).compareTo(b.top3Position ?? 99),
          );
    return list;
  }

  /// 今天的「当前焦点」注解（理由 + 体检提示）。没拉到或关闭时为 [Top3Annotations.none]。
  Top3Annotations get focusAnnotations => _annotations;

  /// 某条任务今天的入选理由；没有注解时为 null（页面回退到规则理由）。
  String? aiReasonFor(String taskId) => _annotations.reasons[taskId];

  /// 整体体检提示，0–2 条。
  List<String> get focusFlags => _annotations.flags;

  /// 拉某一天「当前焦点」的 AI 注解。
  ///
  /// 服务端是响应之后后台生成的，第一次多半拿到 `pending`；这里等一会儿再要
  /// 一次，最多两次，免得用户盯着一排永远空着的理由。失败只打日志，不影响
  /// 任务本身。
  Future<void> loadFocusAnnotations({DateTime? day}) {
    final DateTime target = _dateOnly(day ?? _today);
    if (_annotationDay != target) {
      _annotationDay = target;
      _annotations = Top3Annotations.none;
      _annotationRetries = 0;
    }
    final Future<void>? running = _annotationOperation;
    if (running != null) return running;
    final Future<void> operation = _performAnnotationLoad(target);
    _annotationOperation = operation;
    return operation.whenComplete(() {
      if (identical(_annotationOperation, operation)) {
        _annotationOperation = null;
      }
    });
  }

  Future<void> _performAnnotationLoad(DateTime day) async {
    try {
      final Top3Annotations result = await _api.fetchTop3Annotations(day);
      if (_disposed || _annotationDay != day) return;
      _annotations = result;
      notifyListeners();
      if (result.pending && _annotationRetries < 2) {
        _annotationRetries += 1;
        await Future<void>.delayed(const Duration(milliseconds: 1200));
        if (_disposed || _annotationDay != day) return;
        await _performAnnotationLoad(day);
      }
    } catch (error) {
      debugPrint('TaskStore.loadFocusAnnotations failed: $error');
    }
  }

  List<TaskData> get inboxTasks => tasks
      .where((TaskData task) => !task.doneOn(_today))
      .toList(growable: false);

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
    (_projectTasks[projectId] ?? const <TaskData>[]).map(
      (TaskData task) => _taskOn(task, _today),
    ),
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
      final String? userId = _userId;
      if (userId != null) {
        cache?.saveProjectTasks(userId, projectId, tasks);
      }
    } on ApiException catch (error) {
      debugPrint('TaskStore.loadProjectTasks failed: $error');
      final String? userId = _userId;
      final List<TaskData>? cached = userId == null
          ? null
          : cache?.readProjectTasks(userId, projectId);
      if (cached != null && !_disposed) {
        _projectTasks[projectId] = cached;
      }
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
    _offline = false;
    _today = _dateOnly(nowInZone);
    _restoreCache(userId);
    notifyListeners();
    // 有缓存时页面不会再触发 load；这里补一次后台刷新，避免提醒时刻等
    // 服务端字段一直停留在上次冷启动的快照。
    if (userId != null && _loaded) unawaited(load(force: true));
  }

  /// 冷启动先把上次的快照画出来，避免断网时首页空白。
  void _restoreCache(String? userId) {
    final TaskCache? cache = this.cache;
    if (cache == null || userId == null) return;
    final List<TaskData>? tasks = cache.readTasks(userId);
    if (tasks == null) return;
    _tasks = tasks;
    _projects = cache.readProjects(userId) ?? const <ProjectData>[];
    _loaded = true;
  }

  void refreshToday() {
    final DateTime next = _dateOnly(nowInZone);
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
    _today = _dateOnly(nowInZone);
    // load() 常从 didChangeDependencies 触发；此时同步通知会让
    // TaskStoreScope 在子树构建期间标脏，推迟到当前帧之后再发。
    scheduleMicrotask(() {
      if (!_disposed) notifyListeners();
    });
    try {
      if (pendingChanges > 0) {
        await _replayOutbox();
      }
      final List<ProjectData> projects = await _api.listProjects();
      final List<TaskData> tasks = await _api.listTasks();
      _projects = projects;
      _tasks = tasks;
      _loaded = true;
      _offline = false;
      _error = null;
      _saveCache();
      // 注解是锦上添花：不 await，失败也不该让任务列表变成错误态。
      unawaited(loadFocusAnnotations());
    } on ApiException catch (error) {
      debugPrint('TaskStore.load failed: $error');
      if (_isNetworkError(error) && _loaded) {
        // 有快照就继续用本地数据，页面顶部会提示离线状态。
        _offline = true;
        _error = null;
      } else {
        _offline = false;
        _error = error.detail ?? '任务加载失败，请检查网络后重试';
      }
    } catch (error) {
      debugPrint('TaskStore.load failed: $error');
      if (_loaded) {
        _offline = true;
        _error = null;
      } else {
        _error = '任务加载失败，请检查网络后重试';
      }
    } finally {
      _loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  void _saveCache() {
    final TaskCache? cache = this.cache;
    final String? userId = _userId;
    if (cache == null || userId == null) return;
    cache.saveProjects(userId, _projects);
    cache.saveTasks(userId, _tasks);
    for (final MapEntry<String, List<TaskData>> entry
        in _projectTasks.entries) {
      cache.saveProjectTasks(userId, entry.key, entry.value);
    }
  }

  static bool _isNetworkError(Object error) =>
      error is ApiException && error.statusCode == null;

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
    String reminder = 'at_time',
    DateTime? endOn,
    String? dailyReminderTime,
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
    final String requestId = clientRequestId ?? _newRequestId();
    final Map<String, dynamic> payload = <String, dynamic>{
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
      'end_on': endOn == null ? null : formatApiDate(endOn),
      'daily_reminder_time': dailyReminderTime,
      'repeat_kind': repeatKind,
      'repeat_weekdays': repeatWeekdays,
      'repeat_end': repeatEnd,
      'repeat_end_on': ?repeatEndDate,
      'repeat_count': ?repeatCount,
      'labels': labels,
      'client_request_id': requestId,
      'assignee_user_id': ?assigneeUserId,
    };
    final TaskData task;
    try {
      task = await _api.createTask(payload);
    } on ApiException catch (error) {
      if (!_isNetworkError(error)) rethrow;
      final TaskData pending = _pendingTask(
        requestId: requestId,
        title: title,
        description: description,
        projectId: projectId,
        sectionId: sectionId,
        priority: priority,
        scheduledOn: scheduledOn,
        scheduledTime: scheduledTime,
        durationMinutes: durationMinutes,
        todayGroup: todayGroup,
        isHighlighted: isHighlighted ?? false,
        triaged: isTriaged,
        reminder: reminder,
        endOn: endOn,
        dailyReminderTime: dailyReminderTime,
        repeatKind: repeatKind,
        repeatWeekdays: repeatWeekdays,
        repeatEnd: repeatEnd,
        repeatEndOn: repeatEndOn,
        repeatCount: repeatCount,
        labels: labels,
        assigneeUserId: assigneeUserId,
      );
      _offline = true;
      _tasks = <TaskData>[pending, ..._tasks];
      if (pending.projectId != null) {
        final List<TaskData>? cached = _projectTasks[pending.projectId];
        if (cached != null) {
          _projectTasks[pending.projectId!] = <TaskData>[pending, ...cached];
        }
      }
      notifyListeners();
      await _enqueue(
        PendingTaskOp(kind: 'create', taskId: pending.id, payload: payload),
      );
      _saveCache();
      return pending;
    }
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
    final Map<String, dynamic> request = Map<String, dynamic>.of(patch);
    if (before?.isRecurring == true &&
        (request.containsKey('done') || request.containsKey('skipped'))) {
      request['on'] = formatApiDate(
        parseApiDate(request['on'] as String?) ?? _today,
      );
    }
    final TaskData updated;
    try {
      updated = await _api.updateTask(taskId, request);
    } on ApiException catch (error) {
      if (!_isNetworkError(error) || before == null) rethrow;
      final TaskData optimistic = _applyPatch(before, request);
      _offline = true;
      _replaceTask(optimistic);
      notifyListeners();
      await _enqueue(
        PendingTaskOp(kind: 'update', taskId: taskId, payload: request),
      );
      _saveCache();
      return optimistic;
    }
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
    if (_needsOccurrenceReload(before, request)) {
      await _reloadTasksQuietly();
    }
    _reloadProjectsQuietly();
    return updated;
  }

  Future<TaskData> setDone(String taskId, bool done, {DateTime? on}) =>
      updateTask(taskId, <String, dynamic>{
        'done': done,
        if (on != null) 'on': formatApiDate(on),
      });

  /// 原子保存某一天的 Top 3；[taskIds] 顺序即展示顺序。
  Future<void> setTop3(DateTime day, List<String> taskIds) async {
    final DateTime target = _dateOnly(day);
    final List<TaskData> saved = await _api.setTop3(target, taskIds);
    final Map<String, TaskData> savedById = <String, TaskData>{
      for (final TaskData task in saved) task.id: task,
    };
    List<TaskData> apply(List<TaskData> list) => list
        .map((TaskData task) {
          final TaskData? updated = savedById[task.id];
          if (updated != null) return updated;
          if (task.top3On != null && _dateOnly(task.top3On!) == target) {
            return task.copyWith(todayGroup: 'later', clearTop3: true);
          }
          return task;
        })
        .toList(growable: false);
    _tasks = apply(_tasks);
    for (final MapEntry<String, List<TaskData>> entry
        in _projectTasks.entries) {
      _projectTasks[entry.key] = apply(entry.value);
    }
    _offline = false;
    notifyListeners();
    _saveCache();
    // 组成变了，服务端会把当天的注解作废重生成；这里重新拉一次。
    if (target == _today) {
      unawaited(loadFocusAnnotations());
    }
    _reloadProjectsQuietly();
  }

  Future<TaskData> setSkipped(String taskId, {DateTime? on}) => updateTask(
    taskId,
    <String, dynamic>{'skipped': true, if (on != null) 'on': formatApiDate(on)},
  );

  Future<void> deleteTask(String taskId, {String scope = 'this'}) async {
    final TaskData? removed = taskById(taskId);
    try {
      await _api.deleteTask(taskId, scope: scope);
    } on ApiException catch (error) {
      if (!_isNetworkError(error)) rethrow;
      _offline = true;
      await _enqueue(
        PendingTaskOp(kind: 'delete', taskId: taskId, scope: scope),
      );
    }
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

  /// 重复规则或作用域变化后重新拉取，保证缓存里的虚拟日期口径一致。
  bool _needsOccurrenceReload(TaskData? before, Map<String, dynamic> patch) {
    if (patch['scope'] == 'future') return true;
    if (before == null) return false;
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
      // 写入已成功；下一次加载会补齐最新任务状态。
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

  TaskData _pendingTask({
    required String requestId,
    required String title,
    required String description,
    required String? projectId,
    required String? sectionId,
    required int priority,
    required DateTime? scheduledOn,
    required String? scheduledTime,
    required int? durationMinutes,
    required String todayGroup,
    required bool isHighlighted,
    required bool triaged,
    required String reminder,
    required DateTime? endOn,
    required String? dailyReminderTime,
    required String repeatKind,
    required List<int> repeatWeekdays,
    required String repeatEnd,
    required DateTime? repeatEndOn,
    required int? repeatCount,
    required List<String> labels,
    required String? assigneeUserId,
  }) {
    final ProjectData? project = projectById(projectId);
    return TaskData(
      id: 'local-$requestId',
      title: title,
      description: description,
      projectId: projectId,
      projectName: project?.name,
      projectColor: project?.color,
      sectionId: sectionId,
      priority: priority,
      done: false,
      triaged: triaged,
      todayGroup: todayGroup,
      isHighlighted: isHighlighted,
      scheduledOn: scheduledOn,
      scheduledTime: scheduledTime,
      durationMinutes: durationMinutes,
      reminder: reminder,
      endOn: endOn,
      dailyReminderTime: dailyReminderTime,
      repeatKind: repeatKind,
      repeatWeekdays: repeatWeekdays,
      repeatEnd: repeatEnd,
      repeatEndOn: repeatEndOn,
      repeatCount: repeatCount,
      labels: labels,
      position: 0,
      subtasks: const <SubtaskData>[],
      assigneeId: assigneeUserId,
      createdAt: _clock(),
      updatedAt: _clock(),
    );
  }

  TaskData _taskOn(TaskData task, DateTime day) {
    if (!task.isRecurring) return task;
    final TaskRecurrenceStateData? state = task.recurrenceStateOn(day);
    final DateTime? missedOn = _missedRecurrenceOn(task, day);
    return task.copyWith(
      contextOn: day,
      missedOn: missedOn,
      clearMissedOn: missedOn == null,
      done: state?.done ?? false,
      skipped: state?.skipped ?? false,
      completedAt: state?.done == true ? state?.markedAt : null,
      clearCompletedAt: state?.done != true,
      skippedAt: state?.skipped == true ? state?.markedAt : null,
      clearSkippedAt: state?.skipped != true,
    );
  }

  DateTime? _missedRecurrenceOn(TaskData task, DateTime before) {
    final DateTime? start = task.seriesStartOn ?? task.scheduledOn;
    if (start == null) return task.missedOn;
    for (int offset = 1; offset <= 366; offset++) {
      final DateTime day = DateTime(
        before.year,
        before.month,
        before.day - offset,
      );
      if (day.isBefore(start)) break;
      if (task.coversDay(day) && !task.doneOn(day) && !task.skippedOn(day)) {
        return day;
      }
    }
    return null;
  }

  /// 离线写入后的乐观视图：只覆盖补丁里出现的字段，其余保持原样。
  TaskData _applyPatch(TaskData before, Map<String, dynamic> patch) {
    final bool? done = patch['done'] as bool?;
    final bool? skipped = patch['skipped'] as bool?;
    final DateTime? on = parseApiDate(patch['on'] as String?);
    List<TaskRecurrenceStateData> states = List<TaskRecurrenceStateData>.of(
      before.recurrenceStates,
    );
    if (before.isRecurring && on != null && (done != null || skipped != null)) {
      states.removeWhere((TaskRecurrenceStateData state) => state.date == on);
      if (done == true || skipped == true) {
        states.add(
          TaskRecurrenceStateData(
            date: on,
            done: done == true,
            skipped: skipped == true,
            markedAt: _clock(),
          ),
        );
      }
    }
    final List<SubtaskData>? subtasks = patch['subtasks'] is List<dynamic>
        ? <SubtaskData>[
            for (final dynamic item in patch['subtasks'] as List<dynamic>)
              if (item is Map<String, dynamic>)
                SubtaskData(
                  id: item['id'] as String? ?? '',
                  title: item['title'] as String? ?? '',
                  done: item['done'] as bool? ?? false,
                  position: item['position'] as int? ?? 0,
                ),
          ]
        : null;
    final TaskData updated = TaskData(
      id: before.id,
      title: patch['title'] as String? ?? before.title,
      description: patch['description'] as String? ?? before.description,
      projectId: patch.containsKey('project_id')
          ? patch['project_id'] as String?
          : before.projectId,
      projectName: before.projectName,
      projectColor: before.projectColor,
      sectionId: before.sectionId,
      sectionName: before.sectionName,
      priority: patch['priority'] as int? ?? before.priority,
      done: before.isRecurring && on != null
          ? (done ?? false)
          : (done ?? before.done),
      completedAt: before.isRecurring && on != null
          ? (done == true ? _clock() : null)
          : (done == null ? before.completedAt : (done ? _clock() : null)),
      skipped: before.isRecurring && on != null
          ? (skipped ?? false)
          : (patch['skipped'] as bool? ?? before.skipped),
      skippedAt: before.isRecurring && on != null
          ? (skipped == true ? _clock() : null)
          : before.skippedAt,
      seriesId: before.seriesId,
      seriesStartOn: before.seriesStartOn,
      contextOn: before.isRecurring && on != null ? on : before.contextOn,
      missedOn: before.missedOn,
      recurrenceStates: states,
      occurrenceOn: before.occurrenceOn,
      occurrenceIndex: before.occurrenceIndex,
      triaged: patch['triaged'] as bool? ?? before.triaged,
      triagedAt: before.triagedAt,
      todayGroup: patch['today_group'] as String? ?? before.todayGroup,
      isHighlighted: patch['is_highlighted'] as bool? ?? before.isHighlighted,
      scheduledOn: patch.containsKey('scheduled_on')
          ? parseApiDate(patch['scheduled_on'] as String?)
          : before.scheduledOn,
      scheduledTime: patch.containsKey('scheduled_time')
          ? patch['scheduled_time'] as String?
          : before.scheduledTime,
      durationMinutes: patch.containsKey('duration_minutes')
          ? patch['duration_minutes'] as int?
          : before.durationMinutes,
      reminder: patch['reminder'] as String? ?? before.reminder,
      remindAt: before.remindAt,
      dailyReminds: before.dailyReminds,
      endOn: patch.containsKey('end_on')
          ? parseApiDate(patch['end_on'] as String?)
          : before.endOn,
      dailyReminderTime: patch.containsKey('daily_reminder_time')
          ? patch['daily_reminder_time'] as String?
          : before.dailyReminderTime,
      repeatKind: patch['repeat_kind'] as String? ?? before.repeatKind,
      repeatWeekdays: patch['repeat_weekdays'] is List<dynamic>
          ? (patch['repeat_weekdays'] as List<dynamic>).whereType<int>().toList(
              growable: false,
            )
          : before.repeatWeekdays,
      repeatEnd: patch['repeat_end'] as String? ?? before.repeatEnd,
      repeatEndOn: patch.containsKey('repeat_end_on')
          ? parseApiDate(patch['repeat_end_on'] as String?)
          : before.repeatEndOn,
      repeatCount: patch.containsKey('repeat_count')
          ? patch['repeat_count'] as int?
          : before.repeatCount,
      labels: patch['labels'] is List<dynamic>
          ? (patch['labels'] as List<dynamic>).whereType<String>().toList(
              growable: false,
            )
          : before.labels,
      position: before.position,
      subtasks: subtasks ?? before.subtasks,
      assigneeId: before.assigneeId,
      assigneeName: before.assigneeName,
      createdAt: before.createdAt,
      updatedAt: _clock(),
    );
    return before.isRecurring ? _taskOn(updated, _today) : updated;
  }

  Future<void> _enqueue(PendingTaskOp op) async {
    final String? userId = _userId;
    if (userId == null) return;
    await outbox?.enqueue(userId, op);
    notifyListeners();
  }

  /// 把待发队列按顺序回放；网络错误保留剩余条目，服务端拒绝的条目丢弃。
  Future<void> _replayOutbox() async {
    final TaskOutbox? outbox = this.outbox;
    final String? userId = _userId;
    if (outbox == null || userId == null) return;
    final List<PendingTaskOp> ops = outbox.read(userId);
    if (ops.isEmpty) return;

    final Map<String, String> ids = <String, String>{};
    String map(String id) => ids[id] ?? id;
    int processed = 0;
    bool retryable = false;
    for (int index = 0; index < ops.length; index++) {
      final PendingTaskOp op = ops[index].mapTaskId(map);
      try {
        switch (op.kind) {
          case 'create':
            final TaskData created = await _api.createTask(op.payload);
            ids[ops[index].taskId] = created.id;
          case 'update':
            await _api.updateTask(op.taskId, op.payload);
          case 'delete':
            await _api.deleteTask(op.taskId, scope: op.scope);
        }
        processed = index + 1;
      } on ApiException catch (error) {
        if (_isNetworkError(error)) {
          retryable = true;
          break;
        }
        // 404/400 等永久失败直接丢弃，避免阻塞后面的操作。
        processed = index + 1;
      }
    }
    await outbox.removeFirst(userId, processed);
    if (processed > 0) {
      _offline = retryable;
      notifyListeners();
    }
  }

  /// 回到前台 / 网络恢复时调用：回放完后重新拉取，让临时 id 换成服务端 id。
  Future<void> flushOutbox() async {
    if (pendingChanges == 0) return;
    await _replayOutbox();
    if (pendingChanges == 0 && _offline) {
      await load(force: true);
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
