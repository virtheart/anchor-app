import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/today/today_task.dart';

/// C06 的四档优先级。设计稿 P4 的说明就是 `None`，所以它不是「第 4 档」，
/// 而是「没有优先级」；新建任务时默认落到 P4。
enum TaskPriority { p1, p2, p3, p4 }

extension TaskPriorityX on TaskPriority {
  String get label => switch (this) {
    TaskPriority.p1 => 'P1',
    TaskPriority.p2 => 'P2',
    TaskPriority.p3 => 'P3',
    TaskPriority.p4 => 'P4',
  };

  /// C06 卡片下方的说明（Urgent / High / Medium / None）。
  String get nameKey => switch (this) {
    TaskPriority.p1 => 'priority_urgent',
    TaskPriority.p2 => 'priority_high',
    TaskPriority.p3 => 'priority_medium',
    TaskPriority.p4 => 'priority_none',
  };

  bool get filled => this != TaskPriority.p4;

  /// C06 每档优先级的主色：P1 红、P2 橙、P3 蓝、P4 中性灰。
  Color colorOf(AppSemanticColors c) => switch (this) {
    TaskPriority.p1 => c.accentRed,
    TaskPriority.p2 => c.accentOrange,
    TaskPriority.p3 => c.accentSky,
    TaskPriority.p4 => c.textTertiary,
  };

  /// 未选中时的浅色底。
  Color softColorOf(AppSemanticColors c) => switch (this) {
    TaskPriority.p1 => c.accentRedSubtle,
    TaskPriority.p2 => c.accentOrangeSubtle,
    TaskPriority.p3 => c.accentSkySubtle,
    TaskPriority.p4 => c.bgSubtle,
  };
}

/// C04 的三个提醒选项。
enum ReminderOption { atTime, tenMinutesBefore, oneHourBefore }

/// C05 的重复方式。
enum RepeatKind { never, daily, weekdays, weekly, monthly, custom }

/// C05 的结束条件。设计稿只画了 `Never` 选中态，另外两个保留可切换。
enum RepeatEnd { never, onDate, afterCount }

/// 重复设置：方式 + 自定义星期 + 结束条件。
class RepeatSetting {
  const RepeatSetting({
    this.kind = RepeatKind.never,
    this.weekdays = const <int>{1, 2, 3, 4, 5},
    this.end = RepeatEnd.never,
    this.endOn,
    this.count = 10,
  });

  final RepeatKind kind;

  /// 1 = 周一 … 7 = 周日；仅 [RepeatKind.custom] 使用。
  final Set<int> weekdays;
  final RepeatEnd end;
  final DateTime? endOn;
  final int count;

  RepeatSetting copyWith({
    RepeatKind? kind,
    Set<int>? weekdays,
    RepeatEnd? end,
    DateTime? endOn,
    int? count,
  }) => RepeatSetting(
    kind: kind ?? this.kind,
    weekdays: weekdays ?? this.weekdays,
    end: end ?? this.end,
    endOn: endOn ?? this.endOn,
    count: count ?? this.count,
  );

  String get apiEnd => switch (end) {
    RepeatEnd.onDate => 'on_date',
    RepeatEnd.afterCount => 'after_count',
    RepeatEnd.never => 'never',
  };

  List<int> get apiWeekdays => kind == RepeatKind.custom
      ? (weekdays.toList()..sort())
      : const <int>[];

  DateTime? get apiEndOn => end == RepeatEnd.onDate ? endOn : null;

  int? get apiCount => end == RepeatEnd.afterCount ? count : null;

  /// C03 的 `Never` / `Every weekday` 短摘要。
  String summaryKey() => switch (kind) {
    RepeatKind.never => 'repeat_never',
    RepeatKind.daily => 'repeat_every_day',
    RepeatKind.weekdays => 'repeat_every_weekday',
    RepeatKind.weekly => 'repeat_every_week',
    RepeatKind.monthly => 'repeat_every_month',
    RepeatKind.custom => 'repeat_custom',
  };
}

/// C07/C08 的一条子任务。文案存 key，切语言时由 AppStrings 现场解析。
class TaskSubtask {
  const TaskSubtask({this.id, required this.key, this.done = false});

  /// 后端子任务 UUID；本地新建的还没有 id，保存时由 PATCH 创建。
  final String? id;
  final String key;
  final bool done;

  TaskSubtask copyWith({bool? done}) =>
      TaskSubtask(id: id, key: key, done: done ?? this.done);
}

enum TaskFileKind { docs, pdf, link }

/// C08 `Files & links` 的一行。
///
/// 示例数据只存 key；用户自己选的本地文件 / 粘贴的链接没有多语言文案，
/// 直接存字面量，读取时优先使用 [name] / [meta]。
class TaskFileItem {
  const TaskFileItem({
    this.nameKey = '',
    this.metaKey = '',
    this.name,
    this.meta,
    required this.kind,
  });

  final String nameKey;
  final String metaKey;
  final String? name;
  final String? meta;
  final TaskFileKind kind;
}

/// C09 活动流：系统事件与评论混排。
enum TaskActivityKind { event, comment }

class TaskActivityEntry {
  TaskActivityEntry({
    required this.kind,
    required this.textKey,
    required this.timeKey,
    this.author,
    this.likes = 0,
    this.liked = false,
    this.mine = false,
  });

  final TaskActivityKind kind;

  /// 事件文案 / 评论正文。
  final String textKey;
  final String timeKey;

  /// 评论作者；事件为 null。
  final String? author;
  int likes;
  bool liked;

  /// 当前用户刚发的评论：头像与气泡用强调色。
  final bool mine;

  TaskActivityEntry copyWith({int? likes, bool? liked}) => TaskActivityEntry(
    kind: kind,
    textKey: textKey,
    timeKey: timeKey,
    author: author,
    likes: likes ?? this.likes,
    liked: liked ?? this.liked,
    mine: mine,
  );
}

/// C07–C09 共同的任务详情。设计稿只给了 `Draft Q4 launch brief` 的完整内容，
/// 其他任务由 [taskDetailFor] 按 Today 卡片字段生成空骨架。
class TaskDetail {
  const TaskDetail({
    required this.id,
    required this.titleKey,
    this.descriptionKey = '',
    this.date,
    this.time,
    this.durationMinutes = 60,
    this.reminder = ReminderOption.tenMinutesBefore,
    this.remindAtPlace = false,
    this.priority = TaskPriority.p4,
    this.labels = const <String>[],
    this.subtasks = const <TaskSubtask>[],
    this.suggestions = const <TaskSubtask>[],
    this.files = const <TaskFileItem>[],
    this.activity = const <TaskActivityEntry>[],
    this.repeat = const RepeatSetting(),
    this.done = false,
  });

  final String id;
  final String titleKey;
  final String descriptionKey;
  final DateTime? date;
  final TimeOfDay? time;
  final int durationMinutes;
  final ReminderOption reminder;
  final bool remindAtPlace;
  final TaskPriority priority;
  final List<String> labels;
  final List<TaskSubtask> subtasks;

  /// C08 `Suggested by Docket` 的两条建议；点 Add 后移进 [subtasks]。
  final List<TaskSubtask> suggestions;
  final List<TaskFileItem> files;
  final List<TaskActivityEntry> activity;
  final RepeatSetting repeat;
  final bool done;

  int get doneSubtasks => subtasks.where((TaskSubtask s) => s.done).length;

  TaskDetail copyWith({
    String? descriptionKey,
    DateTime? date,
    bool replaceDate = false,
    TimeOfDay? time,
    int? durationMinutes,
    ReminderOption? reminder,
    bool? remindAtPlace,
    TaskPriority? priority,
    List<String>? labels,
    List<TaskSubtask>? subtasks,
    List<TaskSubtask>? suggestions,
    List<TaskFileItem>? files,
    List<TaskActivityEntry>? activity,
    RepeatSetting? repeat,
    bool? done,
  }) => TaskDetail(
    id: id,
    titleKey: titleKey,
    descriptionKey: descriptionKey ?? this.descriptionKey,
    date: replaceDate ? date : (date ?? this.date),
    time: time ?? this.time,
    durationMinutes: durationMinutes ?? this.durationMinutes,
    reminder: reminder ?? this.reminder,
    remindAtPlace: remindAtPlace ?? this.remindAtPlace,
    priority: priority ?? this.priority,
    labels: labels ?? this.labels,
    subtasks: subtasks ?? this.subtasks,
    suggestions: suggestions ?? this.suggestions,
    files: files ?? this.files,
    activity: activity ?? this.activity,
    repeat: repeat ?? this.repeat,
    done: done ?? this.done,
  );
}

/// 任务详情的内存缓存：Today 列表只关心标题 / 时间 / 完成态，而 C07 的
/// 描述、标签、子任务、评论不属于 Today 模型，所以另存一份，按任务 id 复用。
class TaskDetailStore {
  TaskDetailStore({this.now});

  final DateTime? now;
  final Map<String, TaskDetail> _items = <String, TaskDetail>{};

  TaskDetail detailFor(TodayTask task) =>
      _items.putIfAbsent(task.id, () => taskDetailFor(task, now: now));

  void save(TaskDetail detail) => _items[detail.id] = detail;

  bool hasDetails(String id) => _items.containsKey(id);

  /// 只给没有完整设计稿内容的普通任务用：日期跟着 Today 卡片的时间走。
  static TaskDetail taskDetailFor(TodayTask task, {DateTime? now}) {
    final DateTime base = now ?? DateTime.now();
    final DateTime day = DateTime(base.year, base.month, base.day);
    final bool isQ4 = task.id == 'draft_q4';
    return TaskDetail(
      id: task.id,
      titleKey: task.titleKey,
      descriptionKey: isQ4 ? 'q4_description' : '',
      date: day,
      time: task.time,
      durationMinutes: 60,
      reminder: ReminderOption.tenMinutesBefore,
      priority: task.priority == TodayPriority.p1
          ? TaskPriority.p1
          : TaskPriority.p2,
      labels: isQ4 ? const <String>['deep-work', 'writing'] : const <String>[],
      subtasks: isQ4
          ? const <TaskSubtask>[
              TaskSubtask(key: 'q4_sub_collect', done: true),
              TaskSubtask(key: 'q4_sub_outline', done: true),
              TaskSubtask(key: 'q4_sub_audience'),
              TaskSubtask(key: 'q4_sub_share'),
            ]
          : const <TaskSubtask>[],
      suggestions: isQ4
          ? const <TaskSubtask>[
              TaskSubtask(key: 'q4_suggest_timeline'),
              TaskSubtask(key: 'q4_suggest_legal'),
            ]
          : const <TaskSubtask>[],
      files: isQ4
          ? const <TaskFileItem>[
              TaskFileItem(
                nameKey: 'q4_file_docs',
                metaKey: 'q4_file_docs_meta',
                kind: TaskFileKind.docs,
              ),
              TaskFileItem(
                nameKey: 'q4_file_pdf',
                metaKey: 'q4_file_pdf_meta',
                kind: TaskFileKind.pdf,
              ),
            ]
          : const <TaskFileItem>[],
      activity: isQ4
          ? <TaskActivityEntry>[
              TaskActivityEntry(
                kind: TaskActivityKind.event,
                textKey: 'q4_event_priority',
                timeKey: 'day_mon',
              ),
              TaskActivityEntry(
                kind: TaskActivityKind.comment,
                textKey: 'q4_comment_goals',
                timeKey: 'time_0912',
                author: 'Jonah Price',
                likes: 2,
              ),
              TaskActivityEntry(
                kind: TaskActivityKind.event,
                textKey: 'q4_event_subtasks',
                timeKey: 'time_1004',
              ),
              TaskActivityEntry(
                kind: TaskActivityKind.comment,
                textKey: 'q4_comment_pricing',
                timeKey: 'time_1020',
                author: 'Riley Carter',
              ),
              TaskActivityEntry(
                kind: TaskActivityKind.comment,
                textKey: 'q4_comment_timeline',
                timeKey: 'time_1031',
                author: 'Maya Lin',
              ),
            ]
          : const <TaskActivityEntry>[],
      done: task.done,
    );
  }
}
