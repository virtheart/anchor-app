import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// I · Insights 的示例数据（设计稿 I01/I02/I03）。
///
/// 三个页面都不依赖 InboxStore：洞察是「历史统计」，当前 store 只保存
/// 未完成任务，没有完成时间戳；等真实统计接口接进来时替换这里即可。
/// 所有文案仍走 AppStrings 的 key，中文界面不会漏翻。
class InsightsWeek {
  const InsightsWeek({
    required this.offset,
    required this.tasksDone,
    required this.tasksDelta,
    required this.focus,
    required this.focusDelta,
    required this.top3,
    required this.habits,
    required this.habitsDelta,
    required this.habitsUp,
    required this.bars,
    required this.bestDay,
    required this.insightKey,
  });

  /// 0 = 本周，1 = 上周，依次往前。
  final int offset;
  final int tasksDone;

  /// 带符号的差值，例如 `+4` / `-1`；单位由页面补「vs last week」。
  final String tasksDelta;
  final String focus;
  final String focusDelta;
  final String top3;
  final String habits;
  final String habitsDelta;
  final bool habitsUp;

  /// 周一到周日的任务数（像素高度，设计稿柱高 6–88）。
  final List<int> bars;

  /// 周几最高（1 = 周一）。
  final int bestDay;

  /// 洞察卡文案 key（I01 每周换一条建议）。
  final String insightKey;
}

const List<InsightsWeek> insightsWeeks = <InsightsWeek>[
  InsightsWeek(
    offset: 0,
    tasksDone: 26,
    tasksDelta: '+4',
    focus: '9h 40m',
    focusDelta: '+1h 15m',
    top3: '4/5',
    habits: '82%',
    habitsDelta: '-3%',
    habitsUp: false,
    bars: <int>[64, 88, 56, 6, 6, 6, 6],
    bestDay: DateTime.tuesday,
    insightKey: 'noon',
  ),
  InsightsWeek(
    offset: 1,
    tasksDone: 22,
    tasksDelta: '-1',
    focus: '8h 25m',
    focusDelta: '+35m',
    top3: '3/5',
    habits: '85%',
    habitsDelta: '+2%',
    habitsUp: true,
    bars: <int>[48, 56, 72, 40, 64, 6, 6],
    bestDay: DateTime.wednesday,
    insightKey: 'morning',
  ),
  InsightsWeek(
    offset: 2,
    tasksDone: 19,
    tasksDelta: '+2',
    focus: '7h 50m',
    focusDelta: '-20m',
    top3: '2/5',
    habits: '78%',
    habitsDelta: '+4%',
    habitsUp: true,
    bars: <int>[40, 64, 32, 48, 24, 6, 6],
    bestDay: DateTime.tuesday,
    insightKey: 'batching',
  ),
  InsightsWeek(
    offset: 3,
    tasksDone: 24,
    tasksDelta: '+3',
    focus: '8h 55m',
    focusDelta: '+1h',
    top3: '3/5',
    habits: '80%',
    habitsDelta: '-1%',
    habitsUp: false,
    bars: <int>[56, 40, 64, 72, 32, 6, 6],
    bestDay: DateTime.thursday,
    insightKey: 'focus',
  ),
];

/// 本周往前翻 [offset] 周的周一（0 点）。
DateTime insightsWeekStart(DateTime today, int offset) {
  final DateTime day = DateTime(today.year, today.month, today.day);
  final DateTime monday = day.subtract(
    Duration(days: day.weekday - DateTime.monday),
  );
  return monday.subtract(Duration(days: offset * 7));
}

InsightsWeek insightsWeekAt(int offset) =>
    insightsWeeks[offset.clamp(0, insightsWeeks.length - 1)];

/// I02 的统计周期。
enum InsightsPeriod { fourWeeks, threeMonths, year }

class InsightsPeriodData {
  const InsightsPeriodData({
    required this.average,
    required this.change,
    required this.points,
    required this.heat,
  });

  /// 折线卡上的大数字（`34`）。
  final String average;

  /// 与上一周期相比的增长百分比（设计稿只有增长态）。
  final int change;

  /// 折线各点的纵向比例（0 = 贴底，1 = 贴顶）。
  final List<double> points;

  /// 5 个工作日 × 8 个时段的完成热度：0 = bgSubtle，1 = bgMuted，
  /// 2 = chartMid，3 = chartHigh。
  final List<List<int>> heat;
}

const Map<InsightsPeriod, InsightsPeriodData> insightsTrendData =
    <InsightsPeriod, InsightsPeriodData>{
      InsightsPeriod.fourWeeks: InsightsPeriodData(
        average: '26',
        change: 9,
        points: <double>[0.38, 0.56, 0.44, 0.74],
        heat: <List<int>>[
          <int>[0, 2, 3, 2, 1, 0, 0, 0],
          <int>[1, 3, 3, 2, 1, 0, 0, 0],
          <int>[1, 2, 3, 3, 1, 0, 0, 0],
          <int>[0, 1, 2, 3, 2, 0, 0, 0],
          <int>[0, 1, 1, 0, 0, 0, 0, 0],
        ],
      ),
      InsightsPeriod.threeMonths: InsightsPeriodData(
        average: '34',
        change: 18,
        points: <double>[0.32, 0.55, 0.42, 0.7, 0.62, 0.86, 0.78],
        heat: <List<int>>[
          <int>[1, 2, 3, 3, 1, 0, 0, 0],
          <int>[1, 2, 3, 3, 1, 0, 0, 0],
          <int>[1, 2, 3, 3, 1, 0, 0, 0],
          <int>[0, 1, 2, 3, 1, 0, 0, 0],
          <int>[0, 0, 0, 0, 0, 0, 0, 0],
        ],
      ),
      InsightsPeriod.year: InsightsPeriodData(
        average: '29',
        change: 24,
        points: <double>[
          0.3,
          0.42,
          0.5,
          0.45,
          0.62,
          0.58,
          0.72,
          0.68,
          0.8,
          0.76,
          0.9,
          0.85,
        ],
        heat: <List<int>>[
          <int>[1, 2, 3, 2, 1, 0, 0, 0],
          <int>[1, 2, 3, 3, 2, 0, 0, 0],
          <int>[1, 2, 2, 3, 2, 1, 0, 0],
          <int>[0, 1, 2, 2, 1, 0, 0, 0],
          <int>[0, 0, 1, 1, 0, 0, 0, 0],
        ],
      ),
    };

/// I03 的一条完成记录。
class InsightsCompletion {
  const InsightsCompletion({
    required this.id,
    required this.titleKey,
    required this.projectKey,
    required this.at,
  });

  final String id;
  final String titleKey;
  final String projectKey;
  final DateTime at;
}

class InsightsDayLog {
  const InsightsDayLog({required this.date, required this.entries});

  final DateTime date;
  final List<InsightsCompletion> entries;
}

/// I03 的「今天 + 昨天」两段记录；日期跟着 [today] 走，真机上不会出现
/// 设计稿里的固定 11 月 12 日。
List<InsightsDayLog> insightsCompletionLog(DateTime today) {
  final DateTime day0 = DateTime(today.year, today.month, today.day);
  final DateTime day1 = DateTime(today.year, today.month, today.day - 1);

  DateTime at(DateTime day, int hour, int minute) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  return <InsightsDayLog>[
    InsightsDayLog(
      date: day0,
      entries: <InsightsCompletion>[
        InsightsCompletion(
          id: 'log_dentist',
          titleKey: 'book_dentist',
          projectKey: 'personal',
          at: at(day0, 9, 4),
        ),
        InsightsCompletion(
          id: 'log_maya',
          titleKey: 'reply_maya',
          projectKey: 'studio',
          at: at(day0, 10, 12),
        ),
        InsightsCompletion(
          id: 'log_stretch',
          titleKey: 'stretch',
          projectKey: 'health',
          at: at(day0, 11, 2),
        ),
      ],
    ),
    InsightsDayLog(
      date: day1,
      entries: <InsightsCompletion>[
        InsightsCompletion(
          id: 'log_portfolio',
          titleKey: 'portfolio',
          projectKey: 'studio',
          at: at(day1, 16, 40),
        ),
        InsightsCompletion(
          id: 'log_rent',
          titleKey: 'pay_rent',
          projectKey: 'home',
          at: at(day1, 14, 15),
        ),
        InsightsCompletion(
          id: 'log_mom',
          titleKey: 'call_mom',
          projectKey: 'personal',
          at: at(day1, 12, 30),
        ),
      ],
    ),
  ];
}

/// I03 顶部筛选胶囊（设计稿只有 All / Studio / Personal 三个）。
/// null = All projects；其余是 [AppStrings.projectName] 的 key。
const List<String?> insightsLogFilters = <String?>[null, 'studio', 'personal'];

/// 项目色点：与设计稿 Studio 紫 / Personal 绿 / Health 粉 / Home 橙一致。
Color insightsProjectColor(BuildContext context, String key) {
  final AppSemanticColors c = AppSemanticColors.of(context);
  return switch (key) {
    'studio' => c.accentPurple,
    'personal' => c.accentGreen,
    'health' => c.accentPink,
    'home' => c.accentOrange,
    _ => c.textSecondary,
  };
}
