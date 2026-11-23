import 'package:dio/dio.dart';

import 'package:anchor_app/core/auth_api.dart' show ApiConfig, ApiException;
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/task_api.dart'
    show TaskAccessTokenSource, formatApiDate, parseApiDate;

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

class AssistantChatMessage {
  const AssistantChatMessage.user(this.content) : role = 'user';

  const AssistantChatMessage.assistant(this.content) : role = 'assistant';

  final String role;
  final String content;
}

class AssistantActionData {
  const AssistantActionData({
    required this.type,
    this.taskId,
    this.title,
    this.scheduledOn,
    this.scheduledTime,
    this.priority,
    this.projectId,
  });

  factory AssistantActionData.fromJson(Map<String, dynamic> json) =>
      AssistantActionData(
        type: json['type'] as String,
        taskId: json['task_id'] as String?,
        title: json['title'] as String?,
        scheduledOn: parseApiDate(json['scheduled_on'] as String?),
        scheduledTime: json['scheduled_time'] as String?,
        priority: (json['priority'] as num?)?.toInt(),
        projectId: json['project_id'] as String?,
      );

  final String type;
  final String? taskId;
  final String? title;
  final DateTime? scheduledOn;
  final String? scheduledTime;
  final int? priority;
  final String? projectId;
}

class AssistantChatData {
  const AssistantChatData({
    required this.reply,
    required this.actions,
    required this.source,
  });

  factory AssistantChatData.fromJson(Map<String, dynamic> json) =>
      AssistantChatData(
        reply: json['reply'] as String,
        actions: <AssistantActionData>[
          for (final dynamic item in json['actions'] as List<dynamic>)
            AssistantActionData.fromJson(item as Map<String, dynamic>),
        ],
        source: json['source'] as String,
      );

  final String reply;
  final List<AssistantActionData> actions;
  final String source;
}

class AssistantStepData {
  const AssistantStepData({required this.title, required this.minutes});

  factory AssistantStepData.fromJson(Map<String, dynamic> json) =>
      AssistantStepData(
        title: json['title'] as String,
        minutes: (json['minutes'] as num).toInt(),
      );

  final String title;
  final int minutes;
}

class AssistantBreakdownData {
  const AssistantBreakdownData({
    required this.summary,
    required this.steps,
    required this.source,
    this.taskId,
  });

  factory AssistantBreakdownData.fromJson(Map<String, dynamic> json) =>
      AssistantBreakdownData(
        taskId: json['task_id'] as String?,
        summary: json['summary'] as String,
        steps: <AssistantStepData>[
          for (final dynamic item in json['steps'] as List<dynamic>)
            AssistantStepData.fromJson(item as Map<String, dynamic>),
        ],
        source: json['source'] as String,
      );

  final String? taskId;
  final String summary;
  final List<AssistantStepData> steps;
  final String source;
}

class AssistantDumpTaskData {
  const AssistantDumpTaskData({
    required this.title,
    required this.priority,
    this.scheduledOn,
    this.scheduledTime,
    this.projectId,
  });

  factory AssistantDumpTaskData.fromJson(Map<String, dynamic> json) =>
      AssistantDumpTaskData(
        title: json['title'] as String,
        scheduledOn: parseApiDate(json['scheduled_on'] as String?),
        scheduledTime: json['scheduled_time'] as String?,
        priority: (json['priority'] as num?)?.toInt() ?? 4,
        projectId: json['project_id'] as String?,
      );

  final String title;
  final DateTime? scheduledOn;
  final String? scheduledTime;
  final int priority;
  final String? projectId;
}

class AssistantBrainDumpData {
  const AssistantBrainDumpData({required this.tasks, required this.source});

  factory AssistantBrainDumpData.fromJson(Map<String, dynamic> json) =>
      AssistantBrainDumpData(
        tasks: <AssistantDumpTaskData>[
          for (final dynamic item in json['tasks'] as List<dynamic>)
            AssistantDumpTaskData.fromJson(item as Map<String, dynamic>),
        ],
        source: json['source'] as String,
      );

  final List<AssistantDumpTaskData> tasks;
  final String source;
}

class AssistantMoveData {
  const AssistantMoveData({
    required this.taskId,
    required this.title,
    required this.fromOn,
    required this.toOn,
    this.scheduledTime,
  });

  factory AssistantMoveData.fromJson(Map<String, dynamic> json) =>
      AssistantMoveData(
        taskId: json['task_id'] as String,
        title: json['title'] as String,
        fromOn: DateTime.parse(json['from_on'] as String),
        toOn: DateTime.parse(json['to_on'] as String),
        scheduledTime: json['scheduled_time'] as String?,
      );

  final String taskId;
  final String title;
  final DateTime fromOn;
  final DateTime toOn;
  final String? scheduledTime;
}

class AssistantRebalanceData {
  const AssistantRebalanceData({
    required this.summary,
    required this.moves,
    required this.source,
  });

  factory AssistantRebalanceData.fromJson(Map<String, dynamic> json) =>
      AssistantRebalanceData(
        summary: json['summary'] as String,
        moves: <AssistantMoveData>[
          for (final dynamic item in json['moves'] as List<dynamic>)
            AssistantMoveData.fromJson(item as Map<String, dynamic>),
        ],
        source: json['source'] as String,
      );

  final String summary;
  final List<AssistantMoveData> moves;
  final String source;
}

class AssistantQuotaData {
  const AssistantQuotaData({
    required this.plan,
    required this.lifetime,
    required this.freeDailyPoints,
    required this.freePointsUsed,
    required this.freePointsRemaining,
    required this.aiCredits,
  });

  factory AssistantQuotaData.fromJson(Map<String, dynamic> json) =>
      AssistantQuotaData(
        plan: json['plan'] as String? ?? 'free',
        lifetime: json['lifetime'] as bool? ?? false,
        freeDailyPoints: (json['free_daily_points'] as num?)?.toInt() ?? 0,
        freePointsUsed: (json['free_points_used'] as num?)?.toInt() ?? 0,
        freePointsRemaining:
            (json['free_points_remaining'] as num?)?.toInt() ?? 0,
        aiCredits: (json['ai_credits'] as num?)?.toInt() ?? 0,
      );

  final String plan;
  final bool lifetime;
  final int freeDailyPoints;
  final int freePointsUsed;
  final int freePointsRemaining;
  final int aiCredits;

  bool get exhausted => freePointsRemaining <= 0 && aiCredits <= 0;
}

abstract interface class AssistantApi {
  Future<AssistantQuotaData> fetchQuota();

  Future<AssistantPlanData> planFor(DateTime day);

  Future<AssistantChatData> chat(List<AssistantChatMessage> messages);

  Future<AssistantBreakdownData> breakdown({
    String? taskId,
    String? title,
    String? description,
  });

  Future<AssistantBrainDumpData> brainDump(String text);

  Future<AssistantRebalanceData> rebalance();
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
  Future<AssistantQuotaData> fetchQuota() async {
    try {
      final Response<dynamic> response = await _session.withAccessToken(
        (String token) => _dio.get<dynamic>(
          '/app/assistant/quota',
          options: Options(
            headers: <String, String>{'Authorization': 'Bearer $token'},
          ),
        ),
      );
      return AssistantQuotaData.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _exception(error);
    }
  }

  @override
  Future<AssistantPlanData> planFor(DateTime day) async {
    final Map<String, dynamic> data = await _post(
      '/app/assistant/plan',
      <String, dynamic>{'date': formatApiDate(day)},
    );
    return AssistantPlanData.fromJson(data);
  }

  @override
  Future<AssistantChatData> chat(List<AssistantChatMessage> messages) async {
    final Map<String, dynamic> data = await _post(
      '/app/assistant/chat',
      <String, dynamic>{
        'messages': <Map<String, String>>[
          for (final AssistantChatMessage message in messages)
            <String, String>{'role': message.role, 'content': message.content},
        ],
      },
    );
    return AssistantChatData.fromJson(data);
  }

  @override
  Future<AssistantBreakdownData> breakdown({
    String? taskId,
    String? title,
    String? description,
  }) async {
    final Map<String, dynamic> data = await _post(
      '/app/assistant/breakdown',
      <String, dynamic>{
        'task_id': ?taskId,
        'title': ?title,
        'description': ?description,
      },
    );
    return AssistantBreakdownData.fromJson(data);
  }

  @override
  Future<AssistantBrainDumpData> brainDump(String text) async {
    final Map<String, dynamic> data = await _post(
      '/app/assistant/brain-dump',
      <String, dynamic>{'text': text},
    );
    return AssistantBrainDumpData.fromJson(data);
  }

  @override
  Future<AssistantRebalanceData> rebalance() async {
    final Map<String, dynamic> data = await _post(
      '/app/assistant/rebalance',
      const <String, dynamic>{},
    );
    return AssistantRebalanceData.fromJson(data);
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> data,
  ) async {
    try {
      final Response<dynamic> response = await _session.withAccessToken(
        (String token) => _dio.post<dynamic>(
          path,
          data: data,
          options: Options(
            headers: <String, String>{'Authorization': 'Bearer $token'},
          ),
        ),
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (error) {
      throw _exception(error);
    }
  }

  ApiException _exception(DioException error) {
    final dynamic body = error.response?.data;
    String? detail;
    if (body is Map<String, dynamic>) {
      final dynamic raw = body['detail'];
      if (raw is String) {
        detail = raw;
      } else if (raw is Map<String, dynamic> && raw['message'] is String) {
        detail = raw['message'] as String;
      }
    }
    return ApiException(
      statusCode: error.response?.statusCode,
      detail: detail ?? '网络连接失败，请稍后重试',
    );
  }
}

extension AssistantApiAuth on AuthRepository {
  AssistantApi get assistantApi => DioAssistantApi(this);
}
