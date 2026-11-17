import 'package:dio/dio.dart';

import 'package:anchor_app/core/auth_api.dart' show ApiConfig, ApiException;
import 'package:anchor_app/core/auth_repository.dart';

class FeedbackData {
  const FeedbackData({
    required this.id,
    required this.category,
    required this.content,
    required this.status,
    required this.createdAt,
    this.adminNote,
    this.resolvedAt,
  });

  factory FeedbackData.fromJson(Map<String, dynamic> json) => FeedbackData(
    id: json['id'] as String,
    category: json['category'] as String? ?? 'other',
    content: json['content'] as String? ?? '',
    status: json['status'] as String? ?? 'open',
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    adminNote: json['admin_note'] as String?,
    resolvedAt: json['resolved_at'] == null
        ? null
        : DateTime.parse(json['resolved_at'] as String).toLocal(),
  );

  final String id;
  final String category;
  final String content;

  /// `open` / `in_progress` / `resolved` / `closed`。
  final String status;
  final DateTime createdAt;
  final String? adminNote;
  final DateTime? resolvedAt;

  bool get isActive => status == 'open' || status == 'in_progress';
}

abstract interface class FeedbackApi {
  Future<FeedbackData> submit({
    required String category,
    required String content,
    String? contact,
    String? page,
    String? appVersion,
    String? platform,
  });

  Future<List<FeedbackData>> listMine();
}

class DioFeedbackApi implements FeedbackApi {
  DioFeedbackApi(this._session, {String? baseUrl, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl ?? ApiConfig.baseUrl,
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 30),
              headers: const <String, String>{'Accept': 'application/json'},
            ),
          );

  final AuthRepository _session;
  final Dio _dio;

  @override
  Future<FeedbackData> submit({
    required String category,
    required String content,
    String? contact,
    String? page,
    String? appVersion,
    String? platform,
  }) async {
    try {
      final Response<dynamic> response = await _session.withAccessToken(
        (String token) => _dio.post<dynamic>(
          '/app/feedback',
          data: <String, dynamic>{
            'category': category,
            'content': content,
            if (contact != null && contact.isNotEmpty) 'contact': contact,
            'page': ?page,
            'app_version': ?appVersion,
            'platform': ?platform,
          },
          options: Options(
            headers: <String, String>{'Authorization': 'Bearer $token'},
          ),
        ),
      );
      return FeedbackData.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _toApiException(error);
    }
  }

  @override
  Future<List<FeedbackData>> listMine() async {
    try {
      final Response<dynamic> response = await _session.withAccessToken(
        (String token) => _dio.get<dynamic>(
          '/app/feedback',
          queryParameters: const <String, dynamic>{'limit': 10},
          options: Options(
            headers: <String, String>{'Authorization': 'Bearer $token'},
          ),
        ),
      );
      final Map<String, dynamic> data = response.data as Map<String, dynamic>;
      return <FeedbackData>[
        for (final dynamic item in data['items'] as List<dynamic>)
          FeedbackData.fromJson(item as Map<String, dynamic>),
      ];
    } on DioException catch (error) {
      throw _toApiException(error);
    }
  }

  ApiException _toApiException(DioException error) {
    final dynamic body = error.response?.data;
    String? detail;
    if (body is Map<String, dynamic>) {
      final dynamic raw = body['detail'];
      if (raw is String) detail = raw;
    }
    return ApiException(
      statusCode: error.response?.statusCode,
      detail: detail ?? '网络连接失败，请稍后重试',
    );
  }
}

extension FeedbackApiAuth on AuthRepository {
  FeedbackApi get feedbackApi => DioFeedbackApi(this);
}
