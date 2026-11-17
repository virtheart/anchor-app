import 'package:dio/dio.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/task_api.dart';

/// 通知中心的一条记录，对应后端 `notifications` 表。
class NotificationData {
  const NotificationData({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.scheduledFor,
    required this.createdAt,
    this.taskId,
    this.data = const <String, dynamic>{},
    this.readAt,
  });

  final String id;
  final String kind;
  final String title;
  final String body;
  final String? taskId;

  /// 服务端附带的跳转上下文：`habit_id` / `project_id` 等。
  final Map<String, dynamic> data;
  final DateTime scheduledFor;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get unread => readAt == null;

  String? get habitId => data['habit_id'] as String?;

  String? get projectId => data['project_id'] as String?;

  factory NotificationData.fromJson(Map<String, dynamic> json) =>
      NotificationData(
        id: json['id'] as String,
        kind: json['kind'] as String? ?? 'task_reminder',
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        taskId: json['task_id'] as String?,
        data: json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : const <String, dynamic>{},
        scheduledFor:
            DateTime.tryParse(json['scheduled_for'] as String? ?? '') ??
            DateTime.now(),
        readAt: DateTime.tryParse(json['read_at'] as String? ?? ''),
        createdAt:
            DateTime.tryParse(json['created_at'] as String? ?? '') ??
            DateTime.now(),
      );
}

class NotificationFeed {
  const NotificationFeed({required this.items, required this.unreadCount});

  final List<NotificationData> items;
  final int unreadCount;

  factory NotificationFeed.fromJson(Map<String, dynamic> json) =>
      NotificationFeed(
        items: (json['items'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(NotificationData.fromJson)
            .toList(growable: false),
        unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
      );
}

abstract interface class NotificationApi {
  Future<NotificationFeed> list({int limit = 100});

  Future<void> markRead(String id);

  Future<void> markAllRead();

  Future<void> clear();
}

class DioNotificationApi implements NotificationApi {
  DioNotificationApi(this._session, {String? baseUrl, Dio? dio})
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
  Future<NotificationFeed> list({int limit = 100}) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.get<dynamic>(
        '/app/notifications',
        queryParameters: <String, dynamic>{'limit': limit},
        options: _auth(token),
      ),
    );
    return NotificationFeed.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> markRead(String id) async {
    await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/notifications/$id/read',
        options: _auth(token),
      ),
    );
  }

  @override
  Future<void> markAllRead() async {
    await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/notifications/read-all',
        options: _auth(token),
      ),
    );
  }

  @override
  Future<void> clear() async {
    await _authorized(
      (String token) =>
          _dio.delete<dynamic>('/app/notifications', options: _auth(token)),
    );
  }
}

/// 实时通知通道。REST 负责回放历史，这里只推「新通知 / 未读数变化」。
class NotificationSocketClient {
  NotificationSocketClient({
    required this.tokens,
    required this.refreshToken,
    String? baseUrl,
  }) : _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final TaskAccessTokenSource tokens;
  final Future<String?> Function() refreshToken;
  final String _baseUrl;

  String get url {
    final Uri base = Uri.parse(_baseUrl);
    return base
        .replace(
          scheme: base.scheme == 'https' ? 'wss' : 'ws',
          path: '${base.path}/app/notifications/ws',
        )
        .toString();
  }

  Future<WebSocketChannel> connect() => tokens.withAccessToken(
    (String token) async => IOWebSocketChannel.connect(
      Uri.parse(url),
      headers: <String, String>{'Authorization': 'Bearer $token'},
      pingInterval: const Duration(seconds: 25),
    ),
  );

  Future<void> refreshAccessToken() async {
    await refreshToken();
  }
}
