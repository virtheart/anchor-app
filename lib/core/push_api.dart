import 'package:dio/dio.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/task_api.dart';

/// 个推客户端配置；仅在后端启用并配置完整时返回 enabled=true。
class PushConfig {
  const PushConfig({
    required this.enabled,
    this.appId,
    this.appKey,
    this.appSecret,
    this.xiaomiChannelId,
  });

  final bool enabled;
  final String? appId;
  final String? appKey;
  final String? appSecret;
  final String? xiaomiChannelId;

  factory PushConfig.fromJson(Map<String, dynamic> json) => PushConfig(
    enabled: json['enabled'] as bool? ?? false,
    appId: json['app_id'] as String?,
    appKey: json['app_key'] as String?,
    appSecret: json['app_secret'] as String?,
    xiaomiChannelId: json['xiaomi_channel_id'] as String?,
  );
}

abstract interface class PushApi {
  Future<PushConfig> config();

  Future<void> registerDevice({
    required String clientId,
    required String platform,
    required String? deviceName,
    bool pushEnabled = true,
  });

  Future<void> unregisterDevice(String clientId);
}

class DioPushApi implements PushApi {
  DioPushApi(this._session, {String? baseUrl, Dio? dio})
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

  Options _auth(String token) =>
      Options(headers: <String, String>{'Authorization': 'Bearer $token'});

  Future<Response<dynamic>> _authorized(
    Future<Response<dynamic>> Function(String token) send,
  ) => _session.withAccessToken((String token) async {
    try {
      return await send(token);
    } on DioException catch (error) {
      throw _fail(error);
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

  @override
  Future<PushConfig> config() async {
    final Response<dynamic> response = await _authorized(
      (String token) =>
          _dio.get<dynamic>('/app/push/config', options: _auth(token)),
    );
    return PushConfig.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> registerDevice({
    required String clientId,
    required String platform,
    required String? deviceName,
    bool pushEnabled = true,
  }) async {
    await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/push/devices',
        data: <String, dynamic>{
          'client_id': clientId,
          'platform': platform,
          'device_name': deviceName,
          'push_enabled': pushEnabled,
        },
        options: _auth(token),
      ),
    );
  }

  @override
  Future<void> unregisterDevice(String clientId) async {
    await _authorized(
      (String token) => _dio.delete<dynamic>(
        '/app/push/devices/${Uri.encodeComponent(clientId)}',
        options: _auth(token),
      ),
    );
  }
}
