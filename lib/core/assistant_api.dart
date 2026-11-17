import 'package:dio/dio.dart';

import 'package:anchor_app/core/auth_api.dart' show ApiConfig, ApiException;
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/task_api.dart'
    show TaskAccessTokenSource, formatApiDate;

class AssistantPlanBlockData {
  const AssistantPlanBlockData({
    required this.start,
    required this.durationMinutes,
    required this.kind,
    required this.title,
    this.taskId,
  });

  factory AssistantPlanBlockData.fromJson(Map<String, dynamic> json) =>
      AssistantPlanBlockData(
        start: json['start'] as String,
        durationMinutes: (json['duration_minutes'] as num).toInt(),
        kind: json['kind'] as String,
        title: json['title'] as String,
        taskId: json['task_id'] as String?,
      );

  /// `HH:MM`，服务端已按用户工作时间排好。
  final String start;
  final int durationMinutes;
  final String kind;
  final String title;
  final String? taskId;
}

class AssistantPlanData {
  const AssistantPlanData({
    required this.date,
    required this.summary,
    required this.source,
    required this.blocks,
  });

  factory AssistantPlanData.fromJson(Map<String, dynamic> json) =>
      AssistantPlanData(
        date: DateTime.parse(json['date'] as String),
        summary: json['summary'] as String,
        source: json['source'] as String,
        blocks: <AssistantPlanBlockData>[
          for (final dynamic item in json['blocks'] as List<dynamic>)
            AssistantPlanBlockData.fromJson(item as Map<String, dynamic>),
        ],
      );

  final DateTime date;
  final String summary;

  /// `deepseek` / `heuristic`：模型失败时后端会自动退回规则排序。
  final String source;
  final List<AssistantPlanBlockData> blocks;

  AssistantPlanData withBlocks(List<AssistantPlanBlockData> next) =>
      AssistantPlanData(
        date: date,
        summary: summary,
        source: source,
        blocks: next,
      );
}

abstract interface class AssistantApi {
  Future<AssistantPlanData> planFor(DateTime day);
}

class DioAssistantApi implements AssistantApi {
  DioAssistantApi(this._session, {String? baseUrl, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl ?? ApiConfig.baseUrl,
              connectTimeout: const Duration(seconds: 15),
              // 模型生成比普通接口慢，留出 60 秒。
              receiveTimeout: const Duration(seconds: 60),
              headers: const <String, String>{'Accept': 'application/json'},
            ),
          );

  final TaskAccessTokenSource _session;
  final Dio _dio;

  @override
  Future<AssistantPlanData> planFor(DateTime day) async {
    try {
      final Response<dynamic> response = await _session.withAccessToken(
        (String token) => _dio.post<dynamic>(
          '/app/assistant/plan',
          data: <String, dynamic>{'date': formatApiDate(day)},
          options: Options(
            headers: <String, String>{'Authorization': 'Bearer $token'},
          ),
        ),
      );
      return AssistantPlanData.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (error) {
      final dynamic data = error.response?.data;
      String? detail;
      if (data is Map<String, dynamic>) {
        final dynamic raw = data['detail'];
        if (raw is String) detail = raw;
      }
      throw ApiException(
        statusCode: error.response?.statusCode,
        detail: detail ?? '网络连接失败，请稍后重试',
      );
    }
  }
}

extension AssistantApiAuth on AuthRepository {
  AssistantApi get assistantApi => DioAssistantApi(this);
}
