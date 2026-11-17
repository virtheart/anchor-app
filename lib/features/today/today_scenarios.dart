import 'package:anchor_app/features/today/today_task.dart';

/// Today 场景入口与 B03 / B05 / B07 / B08 之间传的真实数据。

class OverdueTaskItem {
  const OverdueTaskItem({
    required this.id,
    required this.title,
    required this.daysLate,
    this.projectName,
    this.minutes = 30,
  });

  final String id;
  final String title;
  final int daysLate;
  final String? projectName;
  final int minutes;
}

class MorningBriefData {
  const MorningBriefData({
    required this.dateTimeLabel,
    required this.headline,
    required this.startTask,
    required this.overdueCount,
    required this.remainingCount,
    required this.focusStreak,
  });

  final String dateTimeLabel;
  final String headline;
  final TodayTask startTask;
  final int overdueCount;
  final int remainingCount;
  final int focusStreak;
}

class AllDoneData {
  const AllDoneData({
    required this.completedTitles,
    required this.total,
    required this.focusMinutes,
    required this.topThreeDone,
    required this.topThreeTotal,
    required this.streak,
    required this.tomorrowCount,
    this.tomorrowFirst,
  });

  final List<String> completedTitles;
  final int total;
  final int focusMinutes;
  final int topThreeDone;
  final int topThreeTotal;
  final int streak;
  final int tomorrowCount;
  final String? tomorrowFirst;
}

class CarryTaskItem {
  const CarryTaskItem({
    required this.id,
    required this.title,
    required this.detail,
  });

  final String id;
  final String title;
  final String detail;
}

class TomorrowPickItem {
  const TomorrowPickItem({
    required this.id,
    required this.title,
    required this.detail,
  });

  final String id;
  final String title;
  final String detail;
}

class EveningReviewData {
  const EveningReviewData({
    required this.timeLabel,
    required this.wins,
    required this.doneCount,
    required this.carry,
    required this.leftCount,
    required this.tomorrow,
    required this.focusMinutes,
    required this.topThreeDone,
    required this.topThreeTotal,
    required this.streak,
  });

  final String timeLabel;
  final List<String> wins;
  final int doneCount;
  final List<CarryTaskItem> carry;
  final int leftCount;
  final List<TomorrowPickItem> tomorrow;
  final int focusMinutes;
  final int topThreeDone;
  final int topThreeTotal;
  final int streak;
}

class EveningReviewResult {
  const EveningReviewResult({
    this.carryTaskIds = const <String>[],
    this.topThreeTaskIds = const <String>[],
  });

  final List<String> carryTaskIds;
  final List<String> topThreeTaskIds;
}
