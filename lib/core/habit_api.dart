import 'package:dio/dio.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/task_api.dart';

class HabitLogData {
  const HabitLogData({
    required this.date,
    required this.value,
    required this.note,
    required this.done,
  });

  final DateTime date;
  final int value;
  final String note;
  final bool done;

  factory HabitLogData.fromJson(Map<String, dynamic> json) => HabitLogData(
    date: parseApiDate(json['local_date'] as String?) ?? DateTime.now(),
    value: (json['value'] as num?)?.toInt() ?? 0,
    note: json['note'] as String? ?? '',
    done: json['done'] as bool? ?? false,
  );
}

class HabitData {
  const HabitData({
    required this.id,
    required this.name,
    required this.icon,
    required this.section,
    required this.cadence,
    required this.goal,
    required this.unit,
    required this.progress,
    required this.done,
    required this.streak,
    required this.best,
    required this.rate,
    required this.reminderTime,
    required this.onCalendar,
    required this.heatmap,
    required this.logs,
  });

  final String id;
  final String name;
  final String icon;
  final String section;
  final String cadence;
  final int goal;
  final String unit;
  final int progress;
  final bool done;
  final int streak;
  final int best;
  final int rate;

  /// `HH:mm:ss`；没设提醒时为 null。
  final String? reminderTime;
  final bool onCalendar;
  final List<int> heatmap;
  final List<HabitLogData> logs;

  factory HabitData.fromJson(Map<String, dynamic> json) => HabitData(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    icon: json['icon'] as String? ?? 'heart',
    section: json['section'] as String? ?? 'morning',
    cadence: json['cadence'] as String? ?? 'every_day',
    goal: (json['goal'] as num?)?.toInt() ?? 0,
    unit: json['unit'] as String? ?? 'none',
    progress: (json['progress'] as num?)?.toInt() ?? 0,
    done: json['done'] as bool? ?? false,
    streak: (json['streak'] as num?)?.toInt() ?? 0,
    best: (json['best'] as num?)?.toInt() ?? 0,
    rate: (json['rate'] as num?)?.toInt() ?? 0,
    reminderTime: json['reminder_time'] as String?,
    onCalendar: json['on_calendar'] as bool? ?? false,
    heatmap: <int>[
      for (final dynamic value in json['heatmap'] as List<dynamic>? ?? const [])
        (value as num).toInt(),
    ],
    logs: <HabitLogData>[
      for (final dynamic log in json['logs'] as List<dynamic>? ?? const [])
        HabitLogData.fromJson(log as Map<String, dynamic>),
    ],
  );
}

class HabitWeekDayData {
  const HabitWeekDayData({required this.date, required this.done});

  final DateTime date;
  final bool done;

  factory HabitWeekDayData.fromJson(Map<String, dynamic> json) =>
      HabitWeekDayData(
        date: parseApiDate(json['date'] as String?) ?? DateTime.now(),
        done: json['done'] as bool? ?? false,
      );
}

class HabitOverviewData {
  const HabitOverviewData({
    required this.timezone,
    required this.today,
    required this.todayIndex,
    required this.week,
    required this.habits,
  });

  final String timezone;
  final DateTime today;
  final int todayIndex;
  final List<HabitWeekDayData> week;
  final List<HabitData> habits;

  factory HabitOverviewData.fromJson(Map<String, dynamic> json) =>
      HabitOverviewData(
        timezone: json['timezone'] as String? ?? 'Asia/Shanghai',
        today: parseApiDate(json['today'] as String?) ?? DateTime.now(),
        todayIndex: (json['today_index'] as num?)?.toInt() ?? 30,
        week: <HabitWeekDayData>[
          for (final dynamic day in json['week'] as List<dynamic>? ?? const [])
            HabitWeekDayData.fromJson(day as Map<String, dynamic>),
        ],
        habits: <HabitData>[
          for (final dynamic habit
              in json['habits'] as List<dynamic>? ?? const [])
            HabitData.fromJson(habit as Map<String, dynamic>),
        ],
      );
}

class HabitStatsRangeData {
  const HabitStatsRangeData({
    required this.completion,
    required this.delta,
    required this.series,
  });

  final int completion;
  final int delta;
  final List<double> series;

  factory HabitStatsRangeData.fromJson(Map<String, dynamic> json) =>
      HabitStatsRangeData(
        completion: (json['completion'] as num?)?.toInt() ?? 0,
        delta: (json['delta'] as num?)?.toInt() ?? 0,
        series: <double>[
          for (final dynamic value
              in json['series'] as List<dynamic>? ?? const [])
            (value as num).toDouble(),
        ],
      );
}

/// `week` / `month` / `year` 三个键。
class HabitStatsData {
  const HabitStatsData({required this.ranges});

  final Map<String, HabitStatsRangeData> ranges;

  factory HabitStatsData.fromJson(Map<String, dynamic> json) => HabitStatsData(
    ranges: <String, HabitStatsRangeData>{
      for (final String key in const <String>['week', 'month', 'year'])
        if (json[key] is Map<String, dynamic>)
          key: HabitStatsRangeData.fromJson(json[key] as Map<String, dynamic>),
    },
  );
}

abstract interface class HabitApi {
  Future<HabitOverviewData> overview();

  Future<HabitStatsData> stats();

  Future<HabitData> createHabit({
    required String name,
    required String icon,
    required String section,
    required String cadence,
    required int goal,
    required String unit,
    String? reminderTime,
    bool onCalendar = false,
  });

  Future<HabitData> updateHabit(
    String id, {
    String? name,
    String? cadence,
    int? goal,
  });

  Future<void> deleteHabit(String id);

  Future<HabitData> checkInToday(
    String id, {
    required int value,
    String note = '',
  });
}

class DioHabitApi implements HabitApi {
  DioHabitApi(this._session, {String? baseUrl, Dio? dio})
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
  Future<HabitOverviewData> overview() async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.get<dynamic>('/app/habits', options: _auth(token)),
    );
    return HabitOverviewData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<HabitStatsData> stats() async {
    final Response<dynamic> response = await _authorized(
      (String token) =>
          _dio.get<dynamic>('/app/habits/stats', options: _auth(token)),
    );
    return HabitStatsData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<HabitData> createHabit({
    required String name,
    required String icon,
    required String section,
    required String cadence,
    required int goal,
    required String unit,
    String? reminderTime,
    bool onCalendar = false,
  }) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/habits',
        data: <String, dynamic>{
          'name': name,
          'icon': icon,
          'section': section,
          'cadence': cadence,
          'goal': goal,
          'unit': unit,
          'reminder_time': reminderTime,
          'on_calendar': onCalendar,
        },
        options: _auth(token),
      ),
    );
    return HabitData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<HabitData> updateHabit(
    String id, {
    String? name,
    String? cadence,
    int? goal,
  }) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.patch<dynamic>(
        '/app/habits/$id',
        data: <String, dynamic>{
          'name': ?name,
          'cadence': ?cadence,
          'goal': ?goal,
        },
        options: _auth(token),
      ),
    );
    return HabitData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> deleteHabit(String id) async {
    await _authorized(
      (String token) =>
          _dio.delete<dynamic>('/app/habits/$id', options: _auth(token)),
    );
  }

  @override
  Future<HabitData> checkInToday(
    String id, {
    required int value,
    String note = '',
  }) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.put<dynamic>(
        '/app/habits/$id/check-ins/today',
        data: <String, dynamic>{'value': value, 'note': note},
        options: _auth(token),
      ),
    );
    return HabitData.fromJson(response.data as Map<String, dynamic>);
  }
}
