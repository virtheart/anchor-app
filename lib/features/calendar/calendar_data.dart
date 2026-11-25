import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_store.dart';

/// E · Calendar 的数据层。
///
/// 日历只展示真实任务：有 `scheduled_on` 的任务进入日期视图，没有日期的
/// 未完成任务进入待安排抽屉。日程 / 专注等示例数据不再参与，避免出现
/// 「界面有块、后端没有这条记录」的假数据。
///
/// 日期数学按真实 [DateTime] 计算：周一为一周起点、月网格的空格从相邻月份
/// 取真实日期、跨月 / 跨年 / 闰年都走 Dart 的日期构造函数。

/// 日历的三个视图（E01 / E02 / E03）。
enum CalendarView { day, week, month }

/// 块的种类。当前只有真实任务一种，保留枚举让三套视图的配色规则不必重写。
enum CalendarKind { task }

/// 块的配色来源。周条与月网格上的小圆点按项目色区分。
enum CalendarTone { ink, sky, purple, green, orange, yellow }

extension CalendarToneX on CalendarTone {
  Color colorOf(AppSemanticColors c) => switch (this) {
    CalendarTone.ink => c.bgPrimary,
    CalendarTone.sky => c.accentSky,
    CalendarTone.purple => c.accentPurple,
    CalendarTone.green => c.accentGreen,
    CalendarTone.orange => c.accentOrange,
    CalendarTone.yellow => c.highlightMarker,
  };
}

// ─────────────────────────────────────────────────────────────────────────────
// 日期数学
// ─────────────────────────────────────────────────────────────────────────────

/// 去掉时分秒。用构造函数而不是 `subtract(Duration)`：夏令时切换那天
/// 加 24 小时可能落回前一天，构造函数会把日期规整到正确的一天。
DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// 加减天数，同上走构造函数。
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// 加减月份：目标月没有这一天时（1/31 + 1 月）落到月末，不会溢出到下个月。
DateTime addMonths(DateTime d, int n) {
  final int total = d.year * 12 + (d.month - 1) + n;
  final int year = total ~/ 12;
  final int month = total % 12 + 1;
  final int last = daysInMonth(year, month);
  return DateTime(year, month, d.day > last ? last : d.day);
}

/// 是否同一天（只看年月日）。
bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// 当月天数：下个月第 0 天 = 本月最后一天。
int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// 所在周的周一（DateTime.weekday 里周一是 1）。
DateTime weekStart(DateTime d) =>
    addDays(dayOnly(d), -(d.weekday - DateTime.monday));

/// 一周七天（周一起）。
List<DateTime> weekDays(DateTime d) {
  final DateTime start = weekStart(d);
  return <DateTime>[for (int i = 0; i < 7; i++) addDays(start, i)];
}

/// 月视图网格：从「1 号所在周的周一」到「月末所在周的周日」，始终 7 的倍数。
List<DateTime> monthCells(DateTime focus) {
  final DateTime first = DateTime(focus.year, focus.month, 1);
  final DateTime last = DateTime(
    focus.year,
    focus.month,
    daysInMonth(focus.year, focus.month),
  );
  final DateTime start = weekStart(first);
  final DateTime end = addDays(weekStart(last), 6);
  final int total = end.difference(start).inDays + 1;
  return <DateTime>[for (int i = 0; i < total; i++) addDays(start, i)];
}

/// 两个时间的分钟差（用毫秒算，避免跨 DST 时 `Duration.inMinutes` 偏差）。
int minutesBetween(DateTime a, DateTime b) =>
    (b.millisecondsSinceEpoch - a.millisecondsSinceEpoch) ~/ 60000;

// ─────────────────────────────────────────────────────────────────────────────
// 模型
// ─────────────────────────────────────────────────────────────────────────────

/// 时间轴上的一个块。每个块都对应后端的一条真实任务。
class CalendarEntry {
  const CalendarEntry({
    required this.id,
    required this.title,
    required this.start,
    required this.minutes,
    this.allDay = false,
    this.tone = CalendarTone.ink,
    this.projectKey,
    this.priority,
    this.priorityValue = 4,
    this.done = false,
    this.reminder = true,
    this.isHighlighted = false,
    this.taskId,
    this.date,
  });

  final String id;

  /// 用户输入的任务标题，直接显示；不再经过翻译 key。
  final String title;
  final DateTime start;

  /// 时长（分钟）。时间轴块高 = 时长 / 60 × 每小时高度。
  final int minutes;

  /// 只有日期、没有具体时间的任务：显示在当天顶部，而不是伪造一个时刻。
  final bool allDay;

  final CalendarTone tone;

  /// 关联项目名，显示在任务块副标题里。
  final String? projectKey;
  final String? priority;
  final int priorityValue;
  final bool done;
  final bool reminder;
  final bool isHighlighted;
  final String? taskId;
  final DateTime? date;

  CalendarKind get kind => CalendarKind.task;

  DateTime get end => start.add(Duration(minutes: minutes));

  /// 副标题：项目 · 优先级。
  String? get subtitle {
    if (projectKey == null) return null;
    return priority == null ? projectKey : '$projectKey · $priority';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Store
// ─────────────────────────────────────────────────────────────────────────────

/// 一天在 E06 里的负载。
class DayLoad {
  const DayLoad({required this.date, required this.minutes});
  final DateTime date;
  final int minutes;
}

/// E06 的整页数据：五天负载 + 最重的那天 + 可挪的任务数。
class WeekPlan {
  const WeekPlan({
    required this.loads,
    required this.totalMinutes,
    required this.usualMinutes,
    required this.heaviest,
    required this.fixTarget,
    required this.movableTasks,
  });

  final List<DayLoad> loads;
  final int totalMinutes;

  /// 「你通常每天 X 小时」：五天负载的平均值，取到半小时。
  final int usualMinutes;
  final DayLoad? heaviest;

  /// 把任务挪去哪天（最重那天的前一天，落在工作日里）。
  final DateTime? fixTarget;

  /// 最重那天能挪走的任务（未完成的任务块）。
  final List<CalendarEntry> movableTasks;

  /// 最重的一天不超过「通常负载 + 1 小时」就算平衡。
  bool get balanced =>
      heaviest == null || heaviest!.minutes <= usualMinutes + 60;
}

class CalendarStore extends ChangeNotifier {
  CalendarStore({DateTime Function()? clock}) : _clock = clock ?? DateTime.now {
    final DateTime now = _clock();
    _focus = dayOnly(now);
    _lastMinute = _minuteIndex(now);
    if (clock == null) {
      _clockTimer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => refreshNow(),
      );
    }
  }

  final DateTime Function() _clock;
  Timer? _clockTimer;
  int _lastMinute = -1;
  TaskStore? _tasks;
  bool _disposed = false;

  /// 只精确到分钟：红线一分钟走 64/60 ≈ 1.07px，分钟级刷新已经足够平滑。
  static int _minuteIndex(DateTime d) =>
      d.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute;

  /// 时间轴显示范围（含首不含尾的小时）。默认 8:00–21:00，
  /// 登录后由档案的工作时间收窄，见 [setHourRange]。
  int _firstHour = 8;
  int _lastHour = 21;

  int get firstHour => _firstHour;
  int get lastHour => _lastHour;

  /// 档案工作时间 → 时间轴范围；两端各留 1 小时，至少显示 8 小时。
  void setHourRange(int startHour, int endHour) {
    final int start = (startHour - 1).clamp(0, 22);
    final int end = (endHour + 1).clamp(start + 8, 24);
    if (start == _firstHour && end == _lastHour) return;
    _firstHour = start;
    _lastHour = end;
    if (!_disposed) notifyListeners();
  }

  late DateTime _focus;
  CalendarView _view = CalendarView.day;

  /// 提醒过「已锁定本周」的周（周一日期），避免重复提示。
  bool _weekLocked = false;

  bool get loading => _tasks?.loading ?? false;
  bool get loaded => _tasks?.loaded ?? false;
  String? get error => _tasks?.error;

  /// 墙上时间：接了带档案时区的任务仓就按档案时区走，否则用本页时钟。
  DateTime get now {
    final TaskStore? store = _tasks;
    if (store != null && store.timeZone != null) return store.nowInZone;
    return _clock();
  }

  DateTime get today => dayOnly(now);
  DateTime get focusDate => _focus;
  CalendarView get view => _view;
  bool get weekLocked => _weekLocked;

  /// 页面拿到 [TaskStore] 后调用；日历不自己发请求，完全复用任务仓。
  void attach(TaskStore? store) {
    if (identical(_tasks, store)) return;
    _tasks?.removeListener(_onTasksChanged);
    _tasks = store;
    store?.addListener(_onTasksChanged);
    // 首次接入时如果还停在「设备今天」，就对齐到档案时区的今天。
    _alignFocusToZone();
    if (store != null && !store.loaded) unawaited(store.load());
    if (!_disposed) notifyListeners();
  }

  /// 档案时区决定「今天」：页面还停在设备今天时，跟着档案时区对齐。
  void _alignFocusToZone() {
    final TaskStore? store = _tasks;
    if (store == null || store.timeZone == null) return;
    if (!isSameDay(_focus, dayOnly(_clock()))) return;
    _focus = dayOnly(store.nowInZone);
  }

  void _onTasksChanged() {
    _alignFocusToZone();
    if (!_disposed) notifyListeners();
  }

  /// 让所有依赖「现在」的 UI 重算：真机由内部心跳每分钟自动调用。
  void refreshNow() {
    final int minute = _minuteIndex(_clock());
    if (minute == _lastMinute) return;
    _lastMinute = minute;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _tasks?.removeListener(_onTasksChanged);
    _clockTimer?.cancel();
    _clockTimer = null;
    super.dispose();
  }

  List<TaskData> get _source => _tasks?.allTasks ?? const <TaskData>[];

  List<CalendarEntry> get entries => <CalendarEntry>[
    for (final TaskData task in _source)
      if (task.scheduledOn != null) _entryFromTask(task),
  ];

  /// 待安排 = 未完成、没有日期的任务。
  List<CalendarEntry> get backlog => <CalendarEntry>[
    for (final TaskData task in _source)
      if (!task.doneOn(today) && task.scheduledOn == null) _backlogEntry(task),
  ];

  CalendarEntry? byId(String id) {
    final int separator = id.lastIndexOf('@');
    final String taskId = separator < 0 ? id : id.substring(0, separator);
    final DateTime? day = separator < 0
        ? null
        : parseApiDate(id.substring(separator + 1));
    final TaskData? task = _tasks?.taskById(taskId);
    if (task == null) return null;
    return task.scheduledOn == null
        ? _backlogEntry(task)
        : _entryFromTask(task, day: day ?? task.scheduledOn);
  }

  (TaskData, DateTime?)? _taskForEntry(String id) {
    final int separator = id.lastIndexOf('@');
    final String taskId = separator < 0 ? id : id.substring(0, separator);
    final TaskData? task = _tasks?.taskById(taskId);
    if (task == null) return null;
    return (
      task,
      separator < 0 ? null : parseApiDate(id.substring(separator + 1)),
    );
  }

  /// 某天带具体时间的块，按开始时间排序。
  List<CalendarEntry> entriesOn(DateTime day) {
    final List<CalendarEntry> list = <CalendarEntry>[
      for (final TaskData task in _source)
        if (task.scheduledAt != null && task.coversDay(day))
          _entryFromTask(task, day: day),
    ]..sort((CalendarEntry a, CalendarEntry b) => a.start.compareTo(b.start));
    return list;
  }

  /// 某天只有日期、没有时间的任务。
  List<CalendarEntry> allDayOn(DateTime day) {
    final List<CalendarEntry> list = <CalendarEntry>[
      for (final TaskData task in _source)
        if (task.scheduledAt == null && task.coversDay(day))
          _entryFromTask(task, day: day),
    ]..sort((CalendarEntry a, CalendarEntry b) => a.title.compareTo(b.title));
    return list;
  }

  /// 某天的全部块：全天任务在前，带时间的按时间排序。
  List<CalendarEntry> dayEntries(DateTime day) => <CalendarEntry>[
    ...allDayOn(day),
    ...entriesOn(day),
  ];

  int countOn(DateTime day) => dayEntries(day).length;

  /// 周条 / 月网格上的小圆点：当天出现的来源色，最多三个。
  List<CalendarTone> tonesOn(DateTime day, {int limit = 3}) {
    final List<CalendarTone> tones = <CalendarTone>[];
    for (final CalendarEntry e in dayEntries(day)) {
      if (!tones.contains(e.tone)) tones.add(e.tone);
      if (tones.length >= limit) break;
    }
    return tones;
  }

  void select(DateTime day) {
    _focus = dayOnly(day);
    notifyListeners();
  }

  void setView(CalendarView v) {
    if (_view == v) return;
    _view = v;
    notifyListeners();
  }

  void goToday() {
    _focus = today;
    notifyListeners();
  }

  /// 前后翻页：日 ±1 天、周 ±7 天、月 ±1 月。
  void shift(int direction) {
    switch (_view) {
      case CalendarView.day:
        _focus = addDays(_focus, direction);
      case CalendarView.week:
        _focus = addDays(_focus, direction * 7);
      case CalendarView.month:
        _focus = addMonths(_focus, direction);
    }
    notifyListeners();
  }

  /// 拖拽落位时用：这一格是否空着（与已有块重叠就不收）。
  bool slotFree(DateTime start, int minutes, {String? ignoreId}) {
    final DateTime end = start.add(Duration(minutes: minutes));
    for (final CalendarEntry e in entriesOn(start)) {
      if (e.id == ignoreId) continue;
      if (start.isBefore(e.end) && e.start.isBefore(end)) return false;
    }
    return true;
  }

  /// 把待安排的任务放到 `start`：写回日期与时间。
  Future<bool> scheduleAt(String id, DateTime start) async {
    final TaskStore? store = _tasks;
    final TaskData? task = store?.taskById(id);
    if (store == null || task == null || task.scheduledOn != null) return false;
    if (!slotFree(start, task.durationMinutes ?? 30)) return false;
    await store.updateTask(id, <String, dynamic>{
      'scheduled_on': formatApiDate(start),
      'scheduled_time': formatApiTime(TimeOfDay.fromDateTime(start)),
    });
    return true;
  }

  /// 点一下就排：找当天第一个放得下的空闲整点。
  Future<DateTime?> scheduleNextFree(String id) async {
    final TaskData? task = _tasks?.taskById(id);
    if (task == null || task.scheduledOn != null) return null;
    for (int hour = firstHour; hour < lastHour; hour++) {
      final DateTime slot = DateTime(
        _focus.year,
        _focus.month,
        _focus.day,
        hour,
      );
      if (slot.isBefore(now)) continue;
      if (await scheduleAt(id, slot)) return slot;
    }
    return null;
  }

  /// 时间轴上已有的块改时间：全天任务只换日期，带时间的任务换日期 + 时刻。
  Future<bool> moveEntry(String id, DateTime start) async {
    final TaskStore? store = _tasks;
    final (TaskData, DateTime?)? match = _taskForEntry(id);
    final TaskData? task = match?.$1;
    if (store == null ||
        task == null ||
        task.scheduledOn == null ||
        task.isRecurring) {
      return false;
    }
    final bool allDay = task.scheduledAt == null;
    if (!allDay && !slotFree(start, task.durationMinutes ?? 30, ignoreId: id)) {
      return false;
    }
    await store.updateTask(id, <String, dynamic>{
      'scheduled_on': formatApiDate(start),
      if (!allDay)
        'scheduled_time': formatApiTime(TimeOfDay.fromDateTime(start)),
    });
    return true;
  }

  Future<void> toggleTask(String id) async {
    final TaskStore? store = _tasks;
    final (TaskData, DateTime?)? match = _taskForEntry(id);
    final TaskData? task = match?.$1;
    if (store == null || task == null) return;
    final DateTime day = match?.$2 ?? task.scheduledOn ?? store.today;
    await store.setDone(task.id, !task.doneOn(day), on: day);
  }

  /// E06 的「本周前三」：以 `top3_on` 为唯一口径，按天读当天的 Top 3 记录。
  ///
  /// 历史数据回退：本次发版前没有 `top3_on` 的日期不会有记录，这类**过去**
  /// 的日期仍按旧口径（高亮优先、再按优先级补齐）取当天未完成任务，避免旧
  /// 周的前三凭空变成 0 条。今天及以后不再用优先级补齐：没选就是没选。
  List<CalendarEntry> weekGoals() {
    final DateTime start = weekStart(_focus);
    final DateTime today = dayOnly(now);
    final List<CalendarEntry> goals = <CalendarEntry>[];
    for (int offset = 0; offset < 7; offset++) {
      final DateTime day = addDays(start, offset);
      final List<TaskData> picks = _tasks?.top3For(day) ?? const <TaskData>[];
      if (picks.isNotEmpty) {
        // 记录里可能包含已完成的（画删除线），保持当天的真实选择。
        goals.addAll(
          picks.map((TaskData task) => _entryFromTask(task, day: day)),
        );
      } else if (day.isBefore(today)) {
        goals.addAll(_legacyGoalsOn(day));
      }
    }
    return goals.take(3).toList();
  }

  /// 没有 Top 3 记录的过去日期：沿用「高亮优先 + 优先级」的旧口径。
  List<CalendarEntry> _legacyGoalsOn(DateTime day) {
    final List<CalendarEntry> candidates = <CalendarEntry>[
      for (final TaskData task in _source)
        if (!task.doneOn(day) &&
            task.scheduledOn != null &&
            isSameDay(task.scheduledOn!, day))
          _entryFromTask(task, day: day),
    ];
    final List<CalendarEntry> highlighted = candidates
        .where((CalendarEntry e) => e.isHighlighted)
        .toList();
    final List<CalendarEntry> rest =
        candidates.where((CalendarEntry e) => !e.isHighlighted).toList()
          ..sort((CalendarEntry a, CalendarEntry b) {
            final int byPriority = a.priorityValue.compareTo(b.priorityValue);
            return byPriority != 0 ? byPriority : a.start.compareTo(b.start);
          });
    return <CalendarEntry>[...highlighted, ...rest];
  }

  // ── E06 规划下周 ──────────────────────────────────────────────────────────

  /// 本周（周一到周五）的负载：任务时长一起算，Fix 挪走后柱子会真的降下来。
  WeekPlan planWeek() {
    final List<DateTime> week = weekDays(_focus);
    final List<DayLoad> loads = <DayLoad>[];
    for (final DateTime day in week.take(5)) {
      final int minutes = dayEntries(day)
          .fold<int>(0, (int sum, CalendarEntry e) => sum + e.minutes);
      loads.add(DayLoad(date: day, minutes: minutes));
    }
    final int total = loads.fold<int>(0, (int s, DayLoad l) => s + l.minutes);
    // 只排了半小时站会的一周，平均值会低到 0.5h，任何任务都显得「偏重」；
    // 用一个 4 小时的日常基准兜底，和设计稿「通常每天 4 小时」的口径一致。
    final int usual = math.max(240, ((total / 5) / 30).round() * 30);

    DayLoad? heaviest;
    for (final DayLoad l in loads) {
      if (heaviest == null || l.minutes > heaviest.minutes) heaviest = l;
    }

    List<CalendarEntry> movable = <CalendarEntry>[];
    DateTime? target;
    // 超过「通常每天 + 1 小时」才算偏重，避免 Fix 完立刻指向下一天。
    const int slackMinutes = 60;
    if (heaviest != null && heaviest.minutes > usual + slackMinutes) {
      movable =
          dayEntries(heaviest.date).where((CalendarEntry e) => !e.done).toList()
            // 先挪最长的任务：用最少的改动把峰值压下来。
            ..sort(
              (CalendarEntry a, CalendarEntry b) =>
                  b.minutes.compareTo(a.minutes),
            );
      if (movable.isNotEmpty) {
        // 挪去这一周里最空的工作日，而不是固定的前一天：
        // 前一天可能已经快满了，挪过去只是把「偏重」换一天。
        DayLoad? lightest;
        for (final DayLoad load in loads) {
          if (isSameDay(load.date, heaviest.date)) continue;
          if (lightest == null || load.minutes < lightest.minutes) {
            lightest = load;
          }
        }
        target = lightest?.date;
      }
    }

    return WeekPlan(
      loads: loads,
      totalMinutes: total,
      usualMinutes: usual,
      heaviest: heaviest,
      fixTarget: target,
      movableTasks: movable,
    );
  }

  /// E06 的 `Fix`：把最重那天的 2 个任务挪到相邻工作日。
  ///
  /// 带时间的任务保留原时刻，目标时刻被占用就往后找半小时；全天任务只换日期。
  /// 返回实际挪走的条数（0 表示没动）。
  Future<int> applyPlanFix() async {
    final WeekPlan plan = planWeek();
    final DateTime? target = plan.fixTarget;
    if (target == null) return 0;
    int moved = 0;
    for (final CalendarEntry task in plan.movableTasks.take(2)) {
      if (task.allDay) {
        if (await moveEntry(task.id, dayOnly(target))) moved++;
        continue;
      }
      DateTime slot = DateTime(
        target.year,
        target.month,
        target.day,
        task.start.hour,
        task.start.minute,
      );
      for (int attempt = 0; attempt < 12; attempt++) {
        if (!slotFree(slot, task.minutes, ignoreId: task.id)) {
          slot = slot.add(const Duration(minutes: 30));
          continue;
        }
        if (await moveEntry(task.id, slot)) moved++;
        break;
      }
    }
    return moved;
  }

  /// E06 的 `Lock in the week`：先补上 Fix（如果还没做），再记一笔已锁定。
  Future<int> lockInWeek() async {
    final int moved = planWeek().balanced ? 0 : await applyPlanFix();
    _weekLocked = true;
    notifyListeners();
    return moved;
  }

  CalendarEntry _entryFromTask(TaskData task, {DateTime? day}) {
    final DateTime shownDay = day ?? task.scheduledOn!;
    final TimeOfDay? time = task.scheduledAt;
    final bool allDay = time == null;
    return CalendarEntry(
      id: task.isRecurring ? '${task.id}@${formatApiDate(shownDay)}' : task.id,
      taskId: task.id,
      date: shownDay,
      title: task.title,
      start: DateTime(
        shownDay.year,
        shownDay.month,
        shownDay.day,
        time?.hour ?? 0,
        time?.minute ?? 0,
      ),
      minutes: task.durationMinutes ?? 30,
      allDay: allDay,
      tone: _toneFor(task),
      projectKey: task.projectName,
      priority: 'P${task.priority.clamp(1, 4)}',
      priorityValue: task.priority,
      done: task.doneOn(shownDay),
      reminder: task.reminder != 'none',
      isHighlighted: task.isHighlighted,
    );
  }

  CalendarEntry _backlogEntry(TaskData task) => CalendarEntry(
    id: task.id,
    taskId: task.id,
    date: today,
    title: task.title,
    start: today,
    minutes: task.durationMinutes ?? 30,
    allDay: true,
    tone: _toneFor(task),
    projectKey: task.projectName,
    priority: 'P${task.priority.clamp(1, 4)}',
    priorityValue: task.priority,
    done: task.done,
    reminder: task.reminder != 'none',
    isHighlighted: task.isHighlighted,
  );

  static CalendarTone _toneFor(TaskData task) => switch (task.projectColor) {
    'red' || 'orange' || 'pink' => CalendarTone.orange,
    'purple' || 'indigo' => CalendarTone.purple,
    'green' || 'teal' => CalendarTone.green,
    'blue' => CalendarTone.sky,
    _ => switch (task.priority) {
      1 => CalendarTone.orange,
      2 => CalendarTone.purple,
      3 => CalendarTone.sky,
      _ => CalendarTone.ink,
    },
  };
}
