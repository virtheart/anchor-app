import 'package:flutter/material.dart';

/// G · Habits 的数据层（本地内存 + 示例数据，交互真实）。
///
/// 与 Inbox 一样：文案存 key、状态存值，切语言只影响显示。
/// 习惯分两种形态：
///   - 计数型（喝水 5/8、阅读 20 页、走 8000 步）—— 点右侧圆环进入打卡弹层累加
///   - 布尔型（晨跑、睡前不看屏幕）—— 点一下直接完成/取消
/// 这个区别决定 G04 打卡弹层的形态，所以模型里用 [Habit.counted] 显式区分。

enum HabitSection { morning, evening }

enum HabitCadence { everyDay, weekdays, threePerWeek }

/// 习惯图标。覆盖运动 / 身心 / 学习 / 生活四类，新建时的模板都从这里取。
enum HabitIcon {
  run,
  walk,
  bike,
  swim,
  dumbbell,
  stretch,
  meditate,
  book,
  language,
  journal,
  music,
  water,
  food,
  coffee,
  pills,
  sleep,
  sun,
  clean,
  phone,
  heart,
}

extension HabitIconX on HabitIcon {
  IconData get data => switch (this) {
    HabitIcon.run => Icons.bolt_outlined,
    HabitIcon.walk => Icons.directions_walk,
    HabitIcon.bike => Icons.directions_bike,
    HabitIcon.swim => Icons.pool_outlined,
    HabitIcon.dumbbell => Icons.fitness_center,
    HabitIcon.stretch => Icons.accessibility_new,
    HabitIcon.meditate => Icons.self_improvement,
    HabitIcon.book => Icons.menu_book_outlined,
    HabitIcon.language => Icons.translate,
    HabitIcon.journal => Icons.edit_note,
    HabitIcon.music => Icons.music_note_outlined,
    HabitIcon.water => Icons.water_drop_outlined,
    HabitIcon.food => Icons.restaurant_outlined,
    HabitIcon.coffee => Icons.coffee_outlined,
    HabitIcon.pills => Icons.medication_outlined,
    HabitIcon.sleep => Icons.nightlight_outlined,
    HabitIcon.sun => Icons.wb_sunny_outlined,
    HabitIcon.clean => Icons.cleaning_services_outlined,
    HabitIcon.phone => Icons.phone_outlined,
    HabitIcon.heart => Icons.favorite_border,
  };
}

/// 计数单位，页面用 `AppStrings.habitUnit` 翻译。
///
/// 每种单位自带步长与上下限：分钟一次加 5 分钟、步数一次加 500 步，
/// 不能像「杯」那样一个格一个格点 —— 否则从 0 加到 8000 要点 8000 次，
/// 打卡弹层因此分「画格子点选」和「只给加减器」两套形态（见 [showsGrid]）。
enum HabitUnit {
  none,
  glasses,
  pages,
  mi,
  minutes,
  reps,
  steps,
  kcal,
  servings,
}

extension HabitUnitX on HabitUnit {
  /// 翻译用的 key，交给 `AppStrings.habitUnit` 处理。
  String get key => switch (this) {
    HabitUnit.none => '',
    HabitUnit.glasses => 'glasses',
    HabitUnit.pages => 'pages',
    HabitUnit.mi => 'mi',
    HabitUnit.minutes => 'minutes',
    HabitUnit.reps => 'reps',
    HabitUnit.steps => 'steps',
    HabitUnit.kcal => 'kcal',
    HabitUnit.servings => 'servings',
  };

  /// 加减器一次跳多少。
  int get step => switch (this) {
    HabitUnit.minutes => 5,
    HabitUnit.pages => 5,
    HabitUnit.steps => 500,
    HabitUnit.kcal => 50,
    _ => 1,
  };

  int get minGoal => switch (this) {
    HabitUnit.minutes => 5,
    HabitUnit.pages => 5,
    HabitUnit.steps => 500,
    HabitUnit.kcal => 50,
    _ => 1,
  };

  int get maxGoal => switch (this) {
    HabitUnit.steps => 20000,
    HabitUnit.kcal => 1500,
    HabitUnit.pages => 100,
    HabitUnit.minutes => 180,
    HabitUnit.mi => 15,
    HabitUnit.glasses => 20,
    HabitUnit.reps => 50,
    HabitUnit.servings => 20,
    _ => 99,
  };

  /// 目标不大时，弹层顶部画一排格子直接点选（设计稿的「杯子」）。
  ///
  /// 三个条件：单位本身适合画格子（杯 / 次 / 份）、目标够多（≥ 3，一到两格画出来
  /// 就是个宽色块，还不如加减器直观）、也别太多（≤ 12，再多就挤成竖线）。
  /// 页 / 分钟 / 步 / 千卡动辄几十上百，只给滑块与加减器。
  bool showsGrid(int goal) =>
      goal >= 3 &&
      goal <= 12 &&
      (this == HabitUnit.glasses ||
          this == HabitUnit.reps ||
          this == HabitUnit.servings);

  /// 杯型格子画成「水杯灌蓝」，其余画成实心小格。
  bool get gridIsCup => this == HabitUnit.glasses;

  /// 计数型（有单位）的单位上限跨度大，用滑块比连点加号快得多。
  bool get isCountable => this != HabitUnit.none;
}

extension HabitCadenceX on HabitCadence {
  /// 翻译用的 key，交给 `AppStrings.habitCadence` 处理。
  String get key => switch (this) {
    HabitCadence.everyDay => 'every_day',
    HabitCadence.weekdays => 'weekdays',
    HabitCadence.threePerWeek => 'three_per_week',
  };
}

class Habit {
  const Habit({
    required this.id,
    required this.nameKey,
    required this.icon,
    required this.section,
    required this.cadence,
    this.goal = 0,
    this.unit = HabitUnit.none,
    this.progress = 0,
    this.done = false,
    this.streak = 0,
    this.best = 0,
    this.rate = 0,
    this.goalText,
    this.subtitleUsesStreak = false,
    this.detailTime,
  });

  final String id;
  final String nameKey;
  final HabitIcon icon;
  final HabitSection section;
  final HabitCadence cadence;

  /// 0 = 布尔型习惯；>0 = 每天要达成的量。
  final int goal;
  final HabitUnit unit;
  final int progress;
  final bool done;
  final int streak;
  final int best;

  /// G05 `By habit` 的完成率（0–100）。
  final int rate;

  /// 布尔型习惯的副标题前半段，例如晨跑的 `3 mi`；null 则用频率文案。
  final String? goalText;

  /// 布尔型习惯是否在副标题里带上连续天数（晨跑有、睡前不看屏幕没有）。
  final bool subtitleUsesStreak;

  /// G03 头部里那个「之前几点」的时刻，例如晨跑的 `8:30 AM`；没有就不写。
  final String? detailTime;

  bool get counted => goal > 0;

  double get ratio =>
      counted ? (goal == 0 ? 0 : progress / goal) : (done ? 1 : 0);

  Habit copyWith({
    int? progress,
    bool? done,
    int? streak,
    int? best,
    String? nameKey,
    int? goal,
    HabitCadence? cadence,
  }) => Habit(
    id: id,
    nameKey: nameKey ?? this.nameKey,
    icon: icon,
    section: section,
    cadence: cadence ?? this.cadence,
    goal: goal ?? this.goal,
    unit: unit,
    progress: progress ?? this.progress,
    done: done ?? this.done,
    streak: streak ?? this.streak,
    best: best ?? this.best,
    rate: rate,
    goalText: goalText,
    subtitleUsesStreak: subtitleUsesStreak,
    detailTime: detailTime,
  );
}

/// G01 的日期条：本周 7 天 + 每天的完成情况。
///
/// 日期用真实时间生成（周一起），「今天」按系统日期判断；设计稿画的是
/// 10–16 号、今天 12 号，真机上显示当前这一周更合理。
class HabitWeek {
  HabitWeek._(this.days);

  factory HabitWeek.of(DateTime now) {
    final DateTime monday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - DateTime.monday));
    return HabitWeek._(<HabitDay>[
      for (int i = 0; i < 7; i++)
        HabitDay(
          date: monday.add(Duration(days: i)),
          isToday: _sameDay(monday.add(Duration(days: i)), now),
        ),
    ]);
  }

  final List<HabitDay> days;

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class HabitDay {
  const HabitDay({required this.date, required this.isToday});

  final DateTime date;
  final bool isToday;

  /// 前几天默认算「已完成」（画实心环），今天与未来不画。
  bool get hasRing => !isToday && date.isBefore(DateTime.now());
}

class HabitsStore extends ChangeNotifier {
  HabitsStore({List<Habit>? habits}) : _habits = habits ?? habitsSample();

  List<Habit> _habits;

  List<Habit> get habits => List<Habit>.unmodifiable(_habits);

  List<Habit> section(HabitSection section) => <Habit>[
    for (final Habit h in _habits)
      if (h.section == section) h,
  ];

  int get total => _habits.length;

  int get doneCount => _habits.where((Habit h) => h.done).length;

  /// G01 黑色汇总条右侧的 `12 day streak`：取所有习惯里最长的一条。
  int get longestStreak =>
      _habits.fold<int>(0, (int m, Habit h) => h.streak > m ? h.streak : m);

  Habit? byId(String id) {
    for (final Habit h in _habits) {
      if (h.id == id) return h;
    }
    return null;
  }

  /// 布尔型习惯点一下直接完成；计数型点一下进入打卡弹层（由页面决定）。
  void toggle(String id) {
    _habits = <Habit>[
      for (final Habit h in _habits)
        if (h.id == id)
          h.copyWith(
            done: !h.done,
            streak: !h.done ? h.streak + 1 : (h.streak - 1).clamp(0, 999),
          )
        else
          h,
    ];
    notifyListeners();
  }

  /// G04 保存打卡：写成 [progress]，达标即完成并推连续天数。
  void checkIn(String id, int value, {String? note}) {
    _habits = <Habit>[
      for (final Habit h in _habits)
        if (h.id == id) _applyCheckIn(h, value) else h,
    ];
    notifyListeners();
  }

  static Habit _applyCheckIn(Habit h, int value) {
    final int progress = value.clamp(0, h.goal == 0 ? value : h.goal);
    final bool done = h.goal > 0 && progress >= h.goal;
    final int streak = done && !h.done
        ? h.streak + 1
        : (!done && h.done ? (h.streak - 1).clamp(0, 999) : h.streak);
    return h.copyWith(
      progress: progress,
      done: done,
      streak: streak,
      best: streak > h.best ? streak : h.best,
    );
  }

  /// G02 新建习惯：加到对应分组末尾（模板决定早上 / 晚上），立刻出现在 G01。
  void addHabit({
    required String name,
    required HabitIcon icon,
    required HabitCadence cadence,
    required int goal,
    required HabitUnit unit,
    HabitSection section = HabitSection.morning,
  }) {
    _habits = <Habit>[
      ..._habits,
      Habit(
        id: 'h${DateTime.now().microsecondsSinceEpoch}',
        nameKey: name,
        icon: icon,
        section: section,
        cadence: cadence,
        goal: goal,
        unit: unit,
      ),
    ];
    notifyListeners();
  }

  /// G03 铅笔按钮：改名称 / 频率 / 每日目标（复用 G02 的表单）。
  void updateHabit(
    String id, {
    required String name,
    required HabitCadence cadence,
    required int goal,
  }) {
    _habits = <Habit>[
      for (final Habit h in _habits)
        if (h.id == id)
          h.copyWith(nameKey: name, cadence: cadence, goal: goal)
        else
          h,
    ];
    notifyListeners();
  }

  /// G03 右上角「…」→ 删除习惯。
  void removeHabit(String id) {
    _habits = <Habit>[
      for (final Habit h in _habits)
        if (h.id != id) h,
    ];
    notifyListeners();
  }

  /// G02 的快捷模板，点一下预填整张表单（名称 / 图标 / 单位 / 目标 / 频率 / 分组）。
  ///
  /// 设计稿只画了 Water / Stretch / Read / Sleep 四个，这里按「健康 · 身心 · 学习 ·
  /// 生活」四组补到 14 个，把计数型（杯 / 英里 / 步 / 页 / 分钟 / 次）与布尔型
  /// 都覆盖到 —— 否则用户想建「走 8000 步」「力量训练 30 分钟」只能自己拼。
  static const List<HabitTemplate> templates = <HabitTemplate>[
    // 健康
    HabitTemplate(
      key: 'water',
      icon: HabitIcon.water,
      nameKey: 'drink_water',
      goal: 8,
      unit: HabitUnit.glasses,
    ),
    HabitTemplate(
      key: 'run',
      icon: HabitIcon.run,
      nameKey: 'morning_run',
      goal: 3,
      unit: HabitUnit.mi,
    ),
    HabitTemplate(
      key: 'steps',
      icon: HabitIcon.walk,
      nameKey: 'walk_8k',
      goal: 8000,
      unit: HabitUnit.steps,
    ),
    HabitTemplate(
      key: 'workout',
      icon: HabitIcon.dumbbell,
      nameKey: 'strength_training',
      goal: 30,
      unit: HabitUnit.minutes,
      cadence: HabitCadence.threePerWeek,
    ),
    // 身心
    HabitTemplate(
      key: 'meditate',
      icon: HabitIcon.meditate,
      nameKey: 'meditate',
      goal: 10,
      unit: HabitUnit.minutes,
    ),
    HabitTemplate(
      key: 'stretch',
      icon: HabitIcon.stretch,
      nameKey: 'stretch',
      goal: 10,
      unit: HabitUnit.minutes,
    ),
    HabitTemplate(
      key: 'sleep',
      icon: HabitIcon.sleep,
      nameKey: 'no_screens',
      goal: 0,
      unit: HabitUnit.none,
      section: HabitSection.evening,
    ),
    HabitTemplate(
      key: 'vitamins',
      icon: HabitIcon.pills,
      nameKey: 'take_vitamins',
      goal: 0,
      unit: HabitUnit.none,
    ),
    // 学习
    HabitTemplate(
      key: 'read',
      icon: HabitIcon.book,
      nameKey: 'read_20',
      goal: 20,
      unit: HabitUnit.pages,
    ),
    HabitTemplate(
      key: 'language',
      icon: HabitIcon.language,
      nameKey: 'learn_language',
      goal: 20,
      unit: HabitUnit.minutes,
    ),
    HabitTemplate(
      key: 'journal',
      icon: HabitIcon.journal,
      nameKey: 'write_journal',
      goal: 0,
      unit: HabitUnit.none,
      section: HabitSection.evening,
    ),
    // 生活
    HabitTemplate(
      key: 'tidy',
      icon: HabitIcon.clean,
      nameKey: 'tidy_room',
      goal: 10,
      unit: HabitUnit.minutes,
      cadence: HabitCadence.threePerWeek,
      section: HabitSection.evening,
    ),
    HabitTemplate(
      key: 'call',
      icon: HabitIcon.phone,
      nameKey: 'call_family',
      goal: 1,
      unit: HabitUnit.reps,
      cadence: HabitCadence.threePerWeek,
      section: HabitSection.evening,
    ),
    HabitTemplate(
      key: 'sugar',
      icon: HabitIcon.food,
      nameKey: 'no_sugar',
      goal: 0,
      unit: HabitUnit.none,
      section: HabitSection.evening,
    ),
  ];

  /// 新建页默认停在「阅读」模板（设计稿首屏就是 Read 20 pages 预填好的样子）。
  static HabitTemplate get defaultTemplate => templates.firstWhere(
    (HabitTemplate t) => t.key == 'read',
  );
}

class HabitTemplate {
  const HabitTemplate({
    required this.key,
    required this.icon,
    required this.nameKey,
    required this.goal,
    required this.unit,
    this.cadence = HabitCadence.everyDay,
    this.section = HabitSection.morning,
  });

  final String key;
  final HabitIcon icon;
  final String nameKey;

  /// 0 = 布尔型模板，不显示「每日目标」。
  final int goal;
  final HabitUnit unit;
  final HabitCadence cadence;
  final HabitSection section;
}

/// G01 的四条习惯（数字逐项来自设计稿）。
List<Habit> habitsSample() => const <Habit>[
  Habit(
    id: 'h-run',
    nameKey: 'morning_run',
    icon: HabitIcon.run,
    section: HabitSection.morning,
    cadence: HabitCadence.everyDay,
    goalText: '3 mi',
    subtitleUsesStreak: true,
    detailTime: '8:30 AM',
    done: true,
    streak: 12,
    best: 21,
    rate: 86,
  ),
  Habit(
    id: 'h-read',
    nameKey: 'read_20',
    icon: HabitIcon.book,
    section: HabitSection.morning,
    cadence: HabitCadence.everyDay,
    goal: 20,
    unit: HabitUnit.pages,
    progress: 20,
    done: true,
    streak: 21,
    best: 21,
    rate: 85,
  ),
  Habit(
    id: 'h-water',
    nameKey: 'drink_water',
    icon: HabitIcon.water,
    section: HabitSection.morning,
    cadence: HabitCadence.everyDay,
    goal: 8,
    unit: HabitUnit.glasses,
    progress: 5,
    streak: 4,
    best: 9,
    rate: 74,
  ),
  Habit(
    id: 'h-screens',
    nameKey: 'no_screens',
    icon: HabitIcon.sleep,
    section: HabitSection.evening,
    cadence: HabitCadence.everyDay,
    streak: 3,
    best: 11,
    rate: 58,
  ),
];

/// G03 热力图：5 周 × 7 天。`2` = 完成、`1` = 漏、`0` = 未来、今天单独标记。///
/// [todayIndex] 是网格线性序号（设计稿今天在最后一行第 3 格 = 4×7+2）。
/// 用习惯 id 与格子序号做确定性哈希，保证同一习惯每次进页面图案一致
/// （随机数会让热力图每次刷新都在变，看起来像 bug）。
List<List<int>> habitHeatmap(String id, {required int todayIndex}) {
  int seed = id.hashCode & 0x7fffffff;
  return <List<int>>[
    for (int week = 0; week < 5; week++)
      <int>[
        for (int day = 0; day < 7; day++)
          if (week * 7 + day > todayIndex)
            0
          else if (week * 7 + day == todayIndex)
            3 // 今天：黄色
          else
            _heatValue(seed, week * 7 + day),
      ],
  ];
}

int _heatValue(int seed, int index) {
  final int v = (seed + index * 2654435761) & 0x7fffffff;
  return (v % 10) < 8 ? 2 : 1;
}

/// G05 的柱状图：按周期生成柱高（0–1），最后一根高亮为「今天/本周」。
List<double> habitChartSeries(HabitStatsRange range, int seed) => <double>[
  for (int i = 0; i < (range == HabitStatsRange.week ? 7 : 12); i++)
    0.45 + (((seed + i * 37) % 60) / 100),
];

enum HabitStatsRange { week, month, year }

extension HabitStatsRangeX on HabitStatsRange {
  /// G05 顶部大数字与对比胶囊随周期变化（稿件 Month = 82% / +9% vs Oct）。
  int get completion => switch (this) {
    HabitStatsRange.week => 78,
    HabitStatsRange.month => 82,
    HabitStatsRange.year => 74,
  };

  int get delta => switch (this) {
    HabitStatsRange.week => 4,
    HabitStatsRange.month => 9,
    HabitStatsRange.year => 6,
  };
}

/// G03 底部三条打卡记录：`Today 3.1 mi · 26:40`。
///
/// 距离与用时分开存，展示时按语言拼（中文 `3.1 英里 · 26:40`）；
/// [daysAgo] 决定左侧标签是「今天」还是「周三」。
class HabitLog {
  const HabitLog({
    required this.daysAgo,
    required this.distance,
    required this.duration,
  });

  final int daysAgo;
  final String distance;
  final String duration;
}

List<HabitLog> habitLogSample() => const <HabitLog>[
  HabitLog(daysAgo: 0, distance: '3.1', duration: '26:40'),
  HabitLog(daysAgo: 1, distance: '3.0', duration: '27:12'),
  HabitLog(daysAgo: 2, distance: '3.2', duration: '27:58'),
];
