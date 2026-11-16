import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// E · Calendar 的数据层（本地内存 + 示例数据，交互真实）。
///
/// 与 D / G / K 一致：文案存 key、状态存值，切语言只影响显示。
/// 日历本身按真实 [DateTime] 计算 —— 周一为一周起点、月网格的空格从相邻月份
/// 取真实日期、跨月 / 跨年 / 闰年都走 Dart 的日期构造函数，不写死 28/30/31。
///
/// 时间轴上的东西分三类（决定块的形态与点击行为）：
///   - [CalendarKind.event] 日程 —— 灰底 + 左侧竖条，点进 E04 详情
///   - [CalendarKind.focus] 专注 —— 黄底（`highlight/marker`），点进 E04
///   - [CalendarKind.task]  任务 —— 白卡 + 勾选圆点，点一下完成 / 取消
/// 另有 [backlog]（待安排）：还没排进时间轴的任务，从 E05 的抽屉拖到空闲时段。

/// 日历的三个视图（E01 / E02 / E03）。
enum CalendarView { day, week, month }

/// 块的种类。
enum CalendarKind { event, focus, task }

/// 块的配色来源。设计稿里周条上的小圆点按来源区分（蓝 / 紫 / 绿 / 橙 / 黑）。
enum CalendarTone { ink, sky, purple, green, orange, yellow }

/// 参与者回执。`you` 是当前用户自己（设计稿里显示 `You`，不写 `Going`）。
enum CalendarRsvp { organizer, you, yes, maybe, no }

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
DateTime weekStart(DateTime d) => addDays(dayOnly(d), -(d.weekday - DateTime.monday));

/// 一周七天（周一起）。
List<DateTime> weekDays(DateTime d) {
  final DateTime start = weekStart(d);
  return <DateTime>[for (int i = 0; i < 7; i++) addDays(start, i)];
}

/// 月视图网格：从「1 号所在周的周一」到「月末所在周的周日」，始终 7 的倍数。
///
/// 不固定 42 格 —— 5 行能放下就只给 5 行（2026 年 11 月正好 6 行），
/// 多出来的一整行会让月视图无谓地变高。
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

/// 会前任务（E04 的 `Prep tasks`）。
class PrepTask {
  const PrepTask({required this.key, this.done = false});

  final String key;
  final bool done;

  PrepTask copyWith({bool? done}) => PrepTask(key: key, done: done ?? this.done);
}

/// 参与者（E04 的 `Guests`）。
class CalendarGuest {
  const CalendarGuest({required this.nameKey, required this.rsvp});

  final String nameKey;
  final CalendarRsvp rsvp;
}

/// 时间轴上的一个块。
class CalendarEntry {
  const CalendarEntry({
    required this.id,
    required this.titleKey,
    required this.kind,
    required this.start,
    required this.minutes,
    this.tone = CalendarTone.ink,
    this.placeKey,
    this.projectKey,
    this.priority,
    this.done = false,
    this.reminder = true,
    this.meetUrl,
    this.sourceKey,
    this.guests = const <CalendarGuest>[],
    this.prep = const <PrepTask>[],
  });

  final String id;

  /// 标题的翻译 key，见 `AppStrings.calendarEntryTitle`。
  final String titleKey;
  final CalendarKind kind;
  final DateTime start;

  /// 时长（分钟）。时间轴块高 = 时长 / 60 × 每小时高度。
  final int minutes;
  final CalendarTone tone;

  /// 地点 key（`tusk` / `zoom`），显示在副标题第一位。
  final String? placeKey;

  /// 关联项目 key（`studio`），任务块的副标题写「项目 · 优先级」。
  final String? projectKey;
  final String? priority;

  /// 任务块是否已完成。
  final bool done;

  /// 是否设了提醒（E04 的铃铛）。
  final bool reminder;

  /// 视频会议地址；为空时 E04 不画视频卡、主按钮改成「编辑时间」。
  final String? meetUrl;

  /// 日历来源（`google_work`），显示在 E04 顶部的胶囊里。
  final String? sourceKey;

  final List<CalendarGuest> guests;
  final List<PrepTask> prep;

  DateTime get end => start.add(Duration(minutes: minutes));

  /// 副标题：地点 / 平台 → 项目 · 优先级 → 专注时长。
  String? subtitleKey() {
    if (placeKey != null) return placeKey;
    if (projectKey != null) return projectKey;
    if (kind == CalendarKind.focus) return 'focus_duration';
    return null;
  }

  CalendarEntry copyWith({
    String? titleKey,
    DateTime? start,
    int? minutes,
    bool? done,
    bool? reminder,
    List<PrepTask>? prep,
  }) => CalendarEntry(
    id: id,
    titleKey: titleKey ?? this.titleKey,
    kind: kind,
    start: start ?? this.start,
    minutes: minutes ?? this.minutes,
    tone: tone,
    placeKey: placeKey,
    projectKey: projectKey,
    priority: priority,
    done: done ?? this.done,
    reminder: reminder ?? this.reminder,
    meetUrl: meetUrl,
    sourceKey: sourceKey,
    guests: guests,
    prep: prep ?? this.prep,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// 示例数据
// ─────────────────────────────────────────────────────────────────────────────

/// 本周示例数据：锚定「今天所在周的周一」，所以任何一天打开都能看到内容。
///
/// 时间刻意排成「周四最重」（E06 的洞察条要据此生成「周四偏重」），
/// 周一那天的形状与设计稿 E01 对齐（9:00 站会、10:30 深度工作、12:00 午餐…）。
List<CalendarEntry> calendarSampleEntries(DateTime now) {
  final DateTime mon = weekStart(now);
  DateTime at(int dayOffset, int hour, [int minute = 0]) =>
      DateTime(mon.year, mon.month, mon.day + dayOffset, hour, minute);

  return <CalendarEntry>[
    // 周一
    CalendarEntry(
      id: 'c-mon-standup',
      titleKey: 'standup',
      kind: CalendarKind.event,
      start: at(0, 9),
      minutes: 30,
      tone: CalendarTone.sky,
      placeKey: 'zoom',
      sourceKey: 'google_work',
    ),
    CalendarEntry(
      id: 'c-mon-deep',
      titleKey: 'deep_work',
      kind: CalendarKind.focus,
      start: at(0, 10, 30),
      minutes: 90,
      tone: CalendarTone.yellow,
    ),
    CalendarEntry(
      id: 'c-mon-lunch',
      titleKey: 'lunch_sam',
      kind: CalendarKind.event,
      start: at(0, 12),
      minutes: 60,
      tone: CalendarTone.green,
      placeKey: 'tusk',
    ),
    CalendarEntry(
      id: 'c-mon-review',
      titleKey: 'review_copy',
      kind: CalendarKind.task,
      start: at(0, 13),
      minutes: 60,
      tone: CalendarTone.sky,
      projectKey: 'studio',
      priority: 'P2',
    ),
    CalendarEntry(
      id: 'c-mon-planning',
      titleKey: 'weekly_planning',
      kind: CalendarKind.event,
      start: at(0, 14, 30),
      minutes: 60,
      tone: CalendarTone.purple,
      placeKey: 'zoom',
      sourceKey: 'google_work',
    ),
    CalendarEntry(
      id: 'c-mon-invoice',
      titleKey: 'send_invoice',
      kind: CalendarKind.task,
      start: at(0, 16, 30),
      minutes: 30,
      tone: CalendarTone.orange,
      projectKey: 'studio',
      priority: 'P1',
    ),

    // 周二
    CalendarEntry(
      id: 'c-tue-standup',
      titleKey: 'standup',
      kind: CalendarKind.event,
      start: at(1, 9),
      minutes: 30,
      tone: CalendarTone.sky,
      placeKey: 'zoom',
      sourceKey: 'google_work',
    ),
    CalendarEntry(
      id: 'c-tue-wiki',
      titleKey: 'wiki_sync',
      kind: CalendarKind.event,
      start: at(1, 10),
      minutes: 60,
      tone: CalendarTone.sky,
      placeKey: 'zoom',
      sourceKey: 'google_work',
    ),
    CalendarEntry(
      id: 'c-tue-1on1',
      titleKey: 'one_on_one',
      kind: CalendarKind.event,
      start: at(1, 11),
      minutes: 30,
      tone: CalendarTone.purple,
      placeKey: 'office',
      sourceKey: 'google_work',
    ),
    CalendarEntry(
      id: 'c-tue-focus',
      titleKey: 'focus_copy',
      kind: CalendarKind.focus,
      start: at(1, 13),
      minutes: 120,
      tone: CalendarTone.yellow,
    ),
    CalendarEntry(
      id: 'c-tue-retro',
      titleKey: 'retro',
      kind: CalendarKind.event,
      start: at(1, 15),
      minutes: 45,
      tone: CalendarTone.green,
      placeKey: 'zoom',
      sourceKey: 'google_work',
    ),

    // 周三
    CalendarEntry(
      id: 'c-wed-standup',
      titleKey: 'standup',
      kind: CalendarKind.event,
      start: at(2, 9),
      minutes: 30,
      tone: CalendarTone.sky,
      placeKey: 'zoom',
      sourceKey: 'google_work',
    ),
    CalendarEntry(
      id: 'c-wed-focus',
      titleKey: 'focus_brief',
      kind: CalendarKind.focus,
      start: at(2, 10),
      minutes: 120,
      tone: CalendarTone.yellow,
    ),
    CalendarEntry(
      id: 'c-wed-lunch',
      titleKey: 'team_lunch',
      kind: CalendarKind.event,
      start: at(2, 12),
      minutes: 60,
      tone: CalendarTone.green,
      placeKey: 'cafe',
    ),
    CalendarEntry(
      id: 'c-wed-design',
      titleKey: 'design_review',
      kind: CalendarKind.event,
      start: at(2, 15, 30),
      minutes: 60,
      tone: CalendarTone.ink,
      placeKey: 'zoom_people',
      sourceKey: 'google_work',
      meetUrl: 'zoom.us/j/88241937',
      guests: const <CalendarGuest>[
        CalendarGuest(nameKey: 'maya', rsvp: CalendarRsvp.organizer),
        CalendarGuest(nameKey: 'riley', rsvp: CalendarRsvp.you),
        CalendarGuest(nameKey: 'jonah', rsvp: CalendarRsvp.yes),
        CalendarGuest(nameKey: 'diego', rsvp: CalendarRsvp.maybe),
        CalendarGuest(nameKey: 'ana', rsvp: CalendarRsvp.maybe),
      ],
      prep: const <PrepTask>[
        PrepTask(key: 'review_copy'),
        PrepTask(key: 'send_slide', done: true),
      ],
    ),

    // 周四（最重的一天，E06 的 Fix 从这天挪任务出去）
    CalendarEntry(
      id: 'c-thu-standup',
      titleKey: 'standup',
      kind: CalendarKind.event,
      start: at(3, 9),
      minutes: 30,
      tone: CalendarTone.sky,
      placeKey: 'zoom',
      sourceKey: 'google_work',
    ),
    CalendarEntry(
      id: 'c-thu-workshop',
      titleKey: 'client_workshop',
      kind: CalendarKind.event,
      start: at(3, 10),
      minutes: 210,
      tone: CalendarTone.ink,
      placeKey: 'office',
      sourceKey: 'google_work',
    ),
    CalendarEntry(
      id: 'c-thu-review',
      titleKey: 'review_copy',
      kind: CalendarKind.task,
      start: at(3, 13, 30),
      minutes: 60,
      tone: CalendarTone.sky,
      projectKey: 'studio',
      priority: 'P2',
    ),
    CalendarEntry(
      id: 'c-thu-prep',
      titleKey: 'prep_brief',
      kind: CalendarKind.focus,
      start: at(3, 14, 30),
      minutes: 90,
      tone: CalendarTone.yellow,
    ),
    CalendarEntry(
      id: 'c-thu-sync',
      titleKey: 'sync_jonah',
      kind: CalendarKind.event,
      start: at(3, 16, 30),
      minutes: 30,
      tone: CalendarTone.purple,
      placeKey: 'zoom',
      sourceKey: 'google_work',
    ),
    CalendarEntry(
      id: 'c-thu-invoice',
      titleKey: 'send_invoice',
      kind: CalendarKind.task,
      start: at(3, 17),
      minutes: 30,
      tone: CalendarTone.orange,
      projectKey: 'studio',
      priority: 'P1',
    ),

    // 周五
    CalendarEntry(
      id: 'c-fri-standup',
      titleKey: 'standup',
      kind: CalendarKind.event,
      start: at(4, 9),
      minutes: 30,
      tone: CalendarTone.sky,
      placeKey: 'zoom',
      sourceKey: 'google_work',
    ),
    CalendarEntry(
      id: 'c-fri-1on1',
      titleKey: 'one_on_one_riley',
      kind: CalendarKind.event,
      start: at(4, 10),
      minutes: 30,
      tone: CalendarTone.purple,
      placeKey: 'office',
      sourceKey: 'google_work',
    ),
    CalendarEntry(
      id: 'c-fri-review',
      titleKey: 'weekly_review',
      kind: CalendarKind.event,
      start: at(4, 11),
      minutes: 60,
      tone: CalendarTone.sky,
      placeKey: 'zoom',
      sourceKey: 'google_work',
    ),
    CalendarEntry(
      id: 'c-fri-admin',
      titleKey: 'focus_admin',
      kind: CalendarKind.focus,
      start: at(4, 14),
      minutes: 60,
      tone: CalendarTone.yellow,
    ),
  ];
}

/// E05 的待安排任务（还没落到时间轴上的）。
List<CalendarEntry> calendarSampleBacklog(DateTime now) {
  final DateTime today = dayOnly(now);
  return <CalendarEntry>[
    CalendarEntry(
      id: 'b-landlord',
      titleKey: 'call_landlord',
      kind: CalendarKind.task,
      start: today,
      minutes: 10,
      tone: CalendarTone.orange,
    ),
    CalendarEntry(
      id: 'b-vet',
      titleKey: 'book_vet',
      kind: CalendarKind.task,
      start: today,
      minutes: 15,
      tone: CalendarTone.green,
    ),
    CalendarEntry(
      id: 'b-filters',
      titleKey: 'buy_filters',
      kind: CalendarKind.task,
      start: today,
      minutes: 5,
      tone: CalendarTone.sky,
    ),
  ];
}

/// E06 的「本周前三」。
List<String> calendarWeekGoals() =>
    const <String>['ship_brief', 'finish_copy', 'run_three'];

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

  bool get balanced => heaviest == null || movableTasks.isEmpty;
}

class CalendarStore extends ChangeNotifier {
  CalendarStore({
    List<CalendarEntry>? entries,
    List<CalendarEntry>? backlog,
    DateTime Function()? clock,
    this.firstHour = 8,
    this.lastHour = 21,
  }) : _clock = clock ?? DateTime.now {
    final DateTime now = _clock();
    _entries = entries ?? calendarSampleEntries(now);
    _backlog = backlog ?? calendarSampleBacklog(now);
    _focus = dayOnly(now);
    _lastMinute = _minuteIndex(now);
    // 真机（没有注入时钟）每秒读一次手机时间，跨过分钟边界就通知一次。
    // 这样 E01 / E02 的红色「现在」线和时刻胶囊会自己跟着时间走，
    // 不需要手动刷新，也不会每秒重建整页。测试注入固定时钟时不启动 Timer，
    // 避免干扰 fake async；需要模拟时间流逝就手动调 [refreshNow]。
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

  /// 只精确到分钟：红线一分钟走 64/60 ≈ 1.07px，分钟级刷新已经足够平滑。
  static int _minuteIndex(DateTime d) =>
      d.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute;

  /// 时间轴显示范围（含首不含尾的小时）。默认 8:00–21:00，与设计稿 E01 对齐。
  final int firstHour;
  final int lastHour;

  late List<CalendarEntry> _entries;
  late List<CalendarEntry> _backlog;
  late DateTime _focus;
  CalendarView _view = CalendarView.day;

  /// 提醒过「已锁定本周」的周（周一日期），避免重复提示。
  bool _weekLocked = false;

  /// 当前时间。每次都读手机时钟（默认 `DateTime.now`），不是启动时缓存的那一刻；
  /// 页面重建由 [refreshNow] 驱动，所以红线显示的时间永远与状态栏一致。
  DateTime get now => _clock();
  DateTime get today => dayOnly(now);
  DateTime get focusDate => _focus;
  CalendarView get view => _view;
  List<CalendarEntry> get entries => List<CalendarEntry>.unmodifiable(_entries);
  List<CalendarEntry> get backlog => List<CalendarEntry>.unmodifiable(_backlog);
  bool get weekLocked => _weekLocked;

  /// 让所有依赖「现在」的 UI 重算：真机由内部心跳每分钟自动调用，
  /// 测试里注入可变时钟后手动调它就能模拟时间流逝。
  void refreshNow() {
    final int minute = _minuteIndex(_clock());
    if (minute == _lastMinute) return;
    _lastMinute = minute;
    notifyListeners();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _clockTimer = null;
    super.dispose();
  }

  CalendarEntry? byId(String id) {
    for (final CalendarEntry e in _entries) {
      if (e.id == id) return e;
    }
    for (final CalendarEntry e in _backlog) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// 某天的块，按开始时间排序。
  List<CalendarEntry> entriesOn(DateTime day) {
    final List<CalendarEntry> list = _entries
        .where((CalendarEntry e) => isSameDay(e.start, day))
        .toList()
      ..sort((CalendarEntry a, CalendarEntry b) => a.start.compareTo(b.start));
    return list;
  }

  int countOn(DateTime day, CalendarKind kind) => _entries
      .where((CalendarEntry e) => isSameDay(e.start, day) && e.kind == kind)
      .length;

  /// 周条 / 月网格上的小圆点：当天出现的来源色，最多三个。
  List<CalendarTone> tonesOn(DateTime day, {int limit = 3}) {
    final List<CalendarTone> tones = <CalendarTone>[];
    for (final CalendarEntry e in entriesOn(day)) {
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
  ///
  /// 翻完把焦点落在「同一个月内尽量同一天」上；跨月时 [addMonths] 会把
  /// 31 号收成月末，不会跳到下下个月。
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

  /// 把待安排的任务放到 `start`（会从 backlog 移进时间轴）。
  bool scheduleAt(String id, DateTime start) {
    final int index = _backlog.indexWhere((CalendarEntry e) => e.id == id);
    if (index < 0) return false;
    final CalendarEntry entry = _backlog[index];
    if (!slotFree(start, entry.minutes)) return false;
    _backlog = <CalendarEntry>[..._backlog]..removeAt(index);
    _entries = <CalendarEntry>[..._entries, entry.copyWith(start: start)]
      ..sort((CalendarEntry a, CalendarEntry b) => a.start.compareTo(b.start));
    notifyListeners();
    return true;
  }

  /// 点一下就排：找当天第一个放得下的空闲整点（给不方便拖拽的场景兜底）。
  /// 返回排到的时间，没位置时返回 null。
  DateTime? scheduleNextFree(String id) {
    if (!_backlog.any((CalendarEntry e) => e.id == id)) return null;
    for (int hour = firstHour; hour < lastHour; hour++) {
      final DateTime slot = DateTime(
        _focus.year,
        _focus.month,
        _focus.day,
        hour,
      );
      if (slot.isBefore(now)) continue;
      if (scheduleAt(id, slot)) return slot;
    }
    return null;
  }

  /// 时间轴上已有的块改时间。
  bool moveEntry(String id, DateTime start) {
    final int index = _entries.indexWhere((CalendarEntry e) => e.id == id);
    if (index < 0) return false;
    final CalendarEntry entry = _entries[index];
    if (!slotFree(start, entry.minutes, ignoreId: id)) return false;
    _entries = <CalendarEntry>[..._entries]
      ..[index] = entry.copyWith(start: start)
      ..sort((CalendarEntry a, CalendarEntry b) => a.start.compareTo(b.start));
    notifyListeners();
    return true;
  }

  void toggleTask(String id) {
    _entries = <CalendarEntry>[
      for (final CalendarEntry e in _entries)
        if (e.id == id && e.kind == CalendarKind.task)
          e.copyWith(done: !e.done)
        else
          e,
    ];
    notifyListeners();
  }

  void toggleReminder(String id) {
    _entries = <CalendarEntry>[
      for (final CalendarEntry e in _entries)
        if (e.id == id) e.copyWith(reminder: !e.reminder) else e,
    ];
    notifyListeners();
  }

  void togglePrep(String entryId, String prepKey) {
    _entries = <CalendarEntry>[
      for (final CalendarEntry e in _entries)
        if (e.id == entryId)
          e.copyWith(
            prep: <PrepTask>[
              for (final PrepTask p in e.prep)
                if (p.key == prepKey) p.copyWith(done: !p.done) else p,
            ],
          )
        else
          e,
    ];
    notifyListeners();
  }

  void updateEntry(String id, {String? titleKey, int? minutes}) {
    _entries = <CalendarEntry>[
      for (final CalendarEntry e in _entries)
        if (e.id == id)
          e.copyWith(titleKey: titleKey, minutes: minutes)
        else
          e,
    ];
    notifyListeners();
  }

  void deleteEntry(String id) {
    _entries = <CalendarEntry>[
      for (final CalendarEntry e in _entries)
        if (e.id != id) e,
    ];
    notifyListeners();
  }

  // ── E06 规划下周 ──────────────────────────────────────────────────────────

  /// 本周（周一到周五）的负载：日程、专注、任务都算，因为任务也要占时间。
  ///
  /// 任务一起算，`Fix` 挪走两条任务后最重那天的柱子才会真的降下来。
  WeekPlan planWeek() {
    final List<DateTime> week = weekDays(_focus);
    final List<DayLoad> loads = <DayLoad>[];
    for (final DateTime day in week.take(5)) {
      final int minutes = entriesOn(day).fold<int>(
        0,
        (int sum, CalendarEntry e) => sum + e.minutes,
      );
      loads.add(DayLoad(date: day, minutes: minutes));
    }
    final int total = loads.fold<int>(0, (int s, DayLoad l) => s + l.minutes);
    final int usual = ((total / 5) / 30).round() * 30;

    DayLoad? heaviest;
    for (final DayLoad l in loads) {
      if (heaviest == null || l.minutes > heaviest.minutes) heaviest = l;
    }

    List<CalendarEntry> movable = <CalendarEntry>[];
    DateTime? target;
    // 超过「通常每天 + 1 小时」才算偏重。留这 1 小时浮动是必要的：任务只是
    // 被挪走、总量没变，如果门槛贴得太近，Fix 完会立刻指向下一天，用户点几次
    // 就一直在两三天之间来回搬。
    const int slackMinutes = 60;
    if (heaviest != null && heaviest.minutes > usual + slackMinutes) {
      movable = entriesOn(heaviest.date)
          .where((CalendarEntry e) => e.kind == CalendarKind.task && !e.done)
          .toList();
      if (movable.isNotEmpty) {
        // 挪到前一天；周一最重就挪到周二，避免落到上周日。
        final int idx = week.indexWhere(
          (DateTime d) => isSameDay(d, heaviest!.date),
        );
        final DateTime candidate = addDays(heaviest.date, idx == 0 ? 1 : -1);
        if (candidate.weekday <= DateTime.friday) target = candidate;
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

  /// E06 的 `Fix`：把最重那天的 2 个任务挪到相邻的工作日，时间不变。
  ///
  /// 目标日那个时刻若已被占用，就往后找半小时的空位；找不到就留在原地，
  /// 返回实际挪走的条数（0 表示没动）。
  int applyPlanFix() {
    final WeekPlan plan = planWeek();
    final DateTime? target = plan.fixTarget;
    if (target == null) return 0;
    int moved = 0;
    for (final CalendarEntry task in plan.movableTasks.take(2)) {
      DateTime slot = DateTime(
        target.year,
        target.month,
        target.day,
        task.start.hour,
        task.start.minute,
      );
      for (int attempt = 0; attempt < 12; attempt++) {
        if (slotFree(slot, task.minutes, ignoreId: task.id)) {
          moveEntry(task.id, slot);
          moved++;
          break;
        }
        slot = slot.add(const Duration(minutes: 30));
      }
    }
    return moved;
  }

  /// E06 的 `Lock in the week`：先补上 Fix（如果还没做），再记一笔已锁定。
  int lockInWeek() {
    final int moved = planWeek().balanced ? 0 : applyPlanFix();
    _weekLocked = true;
    notifyListeners();
    return moved;
  }
}
