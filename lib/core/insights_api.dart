import 'package:dio/dio.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/task_api.dart';

/// I01 的统计周期：4 周 / 3 个月 / 全年。
enum InsightsPeriod { fourWeeks, threeMonths, year }

class InsightsWeekData {
  const InsightsWeekData({
    required this.weekStart,
    required this.weekEnd,
    required this.tasksDone,
    required this.previousTasksDone,
    required this.days,
    required this.bestDay,
    required this.activeDays,
    required this.previousActiveDays,
    required this.top3Days,
    required this.top3Target,
    required this.peakStartHour,
    required this.peakEndHour,
    required this.peakCount,
    required this.insightKey,
  });

  final DateTime weekStart;
  final DateTime weekEnd;
  final int tasksDone;
  final int previousTasksDone;

  /// 周一到周日的完成数，长度固定 7。
  final List<int> days;

  /// 1 = 周一；0 = 本周没有完成记录。
  final int bestDay;
  final int activeDays;
  final int previousActiveDays;
  final int top3Days;
  final int top3Target;
  final int? peakStartHour;
  final int? peakEndHour;
  final int peakCount;
  final String insightKey;

  int get tasksDelta => tasksDone - previousTasksDone;
  int get activeDaysDelta => activeDays - previousActiveDays;

  factory InsightsWeekData.fromJson(
    Map<String, dynamic> json,
  ) => InsightsWeekData(
    weekStart: parseApiDate(json['week_start'] as String?) ?? DateTime.now(),
    weekEnd: parseApiDate(json['week_end'] as String?) ?? DateTime.now(),
    tasksDone: (json['tasks_done'] as num?)?.toInt() ?? 0,
    previousTasksDone: (json['previous_tasks_done'] as num?)?.toInt() ?? 0,
    days: (json['days'] as List<dynamic>? ?? const <dynamic>[])
        .map((dynamic value) => (value as num).toInt())
        .toList(growable: false),
    bestDay: (json['best_day'] as num?)?.toInt() ?? 0,
    activeDays: (json['active_days'] as num?)?.toInt() ?? 0,
    previousActiveDays: (json['previous_active_days'] as num?)?.toInt() ?? 0,
    top3Days: (json['top3_days'] as num?)?.toInt() ?? 0,
    top3Target: (json['top3_target'] as num?)?.toInt() ?? 0,
    peakStartHour: (json['peak_start_hour'] as num?)?.toInt(),
    peakEndHour: (json['peak_end_hour'] as num?)?.toInt(),
    peakCount: (json['peak_count'] as num?)?.toInt() ?? 0,
    insightKey: json['insight_key'] as String? ?? 'focus',
  );
}

class InsightsTrendPeriodData {
  const InsightsTrendPeriodData({
    required this.average,
    required this.changePct,
    required this.counts,
    required this.starts,
    required this.heat,
  });

  final int average;
  final int changePct;

  /// 每个桶的完成数，旧 → 新。
  final List<int> counts;
  final List<DateTime> starts;

  /// 5 个工作日 × 8 个三小时时段的完成数。
  final List<List<int>> heat;

  factory InsightsTrendPeriodData.fromJson(Map<String, dynamic> json) {
    final List<dynamic> buckets =
        json['buckets'] as List<dynamic>? ?? const <dynamic>[];
    return InsightsTrendPeriodData(
      average: (json['average'] as num?)?.toInt() ?? 0,
      changePct: (json['change_pct'] as num?)?.toInt() ?? 0,
      counts: <int>[
        for (final dynamic bucket in buckets)
          ((bucket as Map<String, dynamic>)['count'] as num?)?.toInt() ?? 0,
      ],
      starts: <DateTime>[
        for (final dynamic bucket in buckets)
          parseApiDate((bucket as Map<String, dynamic>)['start'] as String?) ??
              DateTime.now(),
      ],
      heat: <List<int>>[
        for (final dynamic row
            in json['heat'] as List<dynamic>? ?? const <dynamic>[])
          <int>[
            for (final dynamic cell in row as List<dynamic>)
              (cell as num).toInt(),
          ],
      ],
    );
  }
}

class InsightsTrendsData {
  const InsightsTrendsData({required this.periods});

  final Map<InsightsPeriod, InsightsTrendPeriodData> periods;

  InsightsTrendPeriodData period(InsightsPeriod period) => periods[period]!;

  factory InsightsTrendsData.fromJson(Map<String, dynamic> json) =>
      InsightsTrendsData(
        periods: <InsightsPeriod, InsightsTrendPeriodData>{
          InsightsPeriod.fourWeeks: InsightsTrendPeriodData.fromJson(
            json['four_weeks'] as Map<String, dynamic>? ??
                const <String, dynamic>{},
          ),
          InsightsPeriod.threeMonths: InsightsTrendPeriodData.fromJson(
            json['three_months'] as Map<String, dynamic>? ??
                const <String, dynamic>{},
          ),
          InsightsPeriod.year: InsightsTrendPeriodData.fromJson(
            json['year'] as Map<String, dynamic>? ?? const <String, dynamic>{},
          ),
        },
      );
}

class InsightsCompletionData {
  const InsightsCompletionData({
    required this.id,
    required this.title,
    required this.priority,
    required this.projectId,
    required this.projectName,
    required this.projectColor,
    required this.completedAt,
  });

  final String id;
  final String title;
  final int priority;
  final String? projectId;
  final String? projectName;
  final String? projectColor;
  final DateTime completedAt;

  factory InsightsCompletionData.fromJson(Map<String, dynamic> json) =>
      InsightsCompletionData(
        id: json['id'] as String,
        title: json['title'] as String? ?? '',
        priority: (json['priority'] as num?)?.toInt() ?? 4,
        projectId: json['project_id'] as String?,
        projectName: json['project_name'] as String?,
        projectColor: json['project_color'] as String?,
        completedAt:
            DateTime.tryParse(json['completed_at'] as String? ?? '') ??
            DateTime.now(),
      );
}

abstract interface class InsightsApi {
  Future<List<InsightsWeekData>> weeks({int count = 4});

  Future<InsightsTrendsData> trends();

  Future<List<InsightsCompletionData>> completions({
    int days = 30,
    int limit = 200,
  });
}

class DioInsightsApi implements InsightsApi {
  DioInsightsApi(this._session, {String? baseUrl, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl ?? ApiConfig.baseUrl,
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 20),
              headers: const <String, String>{'Accept': 'application/json'},
            ),
          );

  final TaskAccessTokenSource _session;
  final Dio _dio;

  Future<Response<dynamic>> _authorized(
    Future<Response<dynamic>> Function(String token) send,
  ) => _session.withAccessToken((String token) async {
    try {
      return await send(token);
    } on DioException catch (error) {
      _fail(error);
    }
  });

  Never _fail(DioException error) {
    final Response<dynamic>? response = error.response;
    final dynamic data = response?.data;
    String? detail;
    if (data is Map<String, dynamic>) {
      final dynamic raw = data['detail'];
      if (raw is String) detail = raw;
    }
    if (detail == null && error.type != DioExceptionType.badResponse) {
      detail = '网络连接失败，请稍后重试';
    }
    throw ApiException(statusCode: response?.statusCode, detail: detail);
  }

  Options _auth(String token) =>
      Options(headers: <String, String>{'Authorization': 'Bearer $token'});

  @override
  Future<List<InsightsWeekData>> weeks({int count = 4}) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.get<dynamic>(
        '/app/insights/weeks',
        queryParameters: <String, dynamic>{'count': count},
        options: _auth(token),
      ),
    );
    final List<dynamic> items =
        (response.data as Map<String, dynamic>)['weeks'] as List<dynamic>? ??
        const <dynamic>[];
    return items
        .whereType<Map<String, dynamic>>()
        .map(InsightsWeekData.fromJson)
        .toList(growable: false);
  }

  @override
  Future<InsightsTrendsData> trends() async {
    final Response<dynamic> response = await _authorized(
      (String token) =>
          _dio.get<dynamic>('/app/insights/trends', options: _auth(token)),
    );
    return InsightsTrendsData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<List<InsightsCompletionData>> completions({
    int days = 30,
    int limit = 200,
  }) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.get<dynamic>(
        '/app/insights/completions',
        queryParameters: <String, dynamic>{'days': days, 'limit': limit},
        options: _auth(token),
      ),
    );
    final List<dynamic> items =
        (response.data as Map<String, dynamic>)['items'] as List<dynamic>? ??
        const <dynamic>[];
    return items
        .whereType<Map<String, dynamic>>()
        .map(InsightsCompletionData.fromJson)
        .toList(growable: false);
  }
}
