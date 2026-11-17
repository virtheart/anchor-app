import 'package:dio/dio.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/task_api.dart';

/// 一次已完成的专注会话。今日的会话用于 Today 的「你的一天」时间条。
class FocusSessionData {
  const FocusSessionData({
    required this.id,
    required this.minutes,
    required this.completedAt,
    this.taskId,
  });

  final String id;
  final String? taskId;
  final int minutes;
  final DateTime completedAt;

  factory FocusSessionData.fromJson(Map<String, dynamic> json) =>
      FocusSessionData(
        id: json['id'] as String,
        taskId: json['task_id'] as String?,
        minutes: (json['minutes'] as num?)?.toInt() ?? 0,
        completedAt:
            DateTime.tryParse(json['completed_at'] as String? ?? '')?.toLocal() ??
            DateTime.now(),
      );
}

/// L01 三项统计 + F 分区「今天」目标进度共用的实时汇总。
class FocusSummaryData {
  const FocusSummaryData({
    required this.timezone,
    required this.tasksDone,
    required this.dayStreak,
    required this.focusMinutesToday,
    required this.focusMinutesTotal,
    required this.focusSessionsTotal,
    this.todaySessions = const <FocusSessionData>[],
  });

  final String timezone;
  final int tasksDone;
  final int dayStreak;
  final int focusMinutesToday;
  final int focusMinutesTotal;
  final int focusSessionsTotal;
  final List<FocusSessionData> todaySessions;

  factory FocusSummaryData.fromJson(Map<String, dynamic> json) =>
      FocusSummaryData(
        timezone: json['timezone'] as String? ?? 'Asia/Shanghai',
        tasksDone: (json['tasks_done'] as num?)?.toInt() ?? 0,
        dayStreak: (json['day_streak'] as num?)?.toInt() ?? 0,
        focusMinutesToday: (json['focus_minutes_today'] as num?)?.toInt() ?? 0,
        focusMinutesTotal: (json['focus_minutes_total'] as num?)?.toInt() ?? 0,
        focusSessionsTotal:
            (json['focus_sessions_total'] as num?)?.toInt() ?? 0,
        todaySessions: <FocusSessionData>[
          for (final dynamic item
              in json['today_sessions'] as List<dynamic>? ??
                  const <dynamic>[])
            FocusSessionData.fromJson(item as Map<String, dynamic>),
        ],
      );
}

abstract interface class FocusApi {
  Future<FocusSummaryData> summary();

  Future<FocusSummaryData> recordSession({
    String? taskId,
    required int minutes,
  });
}

class DioFocusApi implements FocusApi {
  DioFocusApi(this._session, {String? baseUrl, Dio? dio})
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
  Future<FocusSummaryData> summary() async {
    final Response<dynamic> response = await _authorized(
      (String token) =>
          _dio.get<dynamic>('/app/focus/summary', options: _auth(token)),
    );
    return FocusSummaryData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<FocusSummaryData> recordSession({
    String? taskId,
    required int minutes,
  }) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/focus/sessions',
        data: <String, dynamic>{'task_id': ?taskId, 'minutes': minutes},
        options: _auth(token),
      ),
    );
    final Map<String, dynamic> body = response.data as Map<String, dynamic>;
    return FocusSummaryData.fromJson(
      body['summary'] as Map<String, dynamic>? ?? const <String, dynamic>{},
    );
  }
}
