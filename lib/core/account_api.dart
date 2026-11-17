import 'package:dio/dio.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/login_identifier.dart';

enum ContactChannel {
  phone('phone'),
  email('email');

  const ContactChannel(this.wire);

  final String wire;

  String normalize(String value) => this == ContactChannel.phone
      ? LoginIdentifier.normalize(value)
      : value.trim().toLowerCase();
}

class AccountSession {
  const AccountSession({
    required this.id,
    required this.deviceName,
    required this.createdAt,
    required this.lastSeenAt,
    required this.current,
  });

  final String id;
  final String? deviceName;
  final DateTime createdAt;
  final DateTime lastSeenAt;
  final bool current;

  factory AccountSession.fromJson(Map<String, dynamic> json) => AccountSession(
    id: json['id'] as String,
    deviceName: json['device_name'] as String?,
    createdAt:
        DateTime.tryParse(json['created_at'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    lastSeenAt:
        DateTime.tryParse(json['last_seen_at'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    current: json['current'] as bool? ?? false,
  );
}

class AccountExport {
  const AccountExport({required this.filename, required this.bytes});

  final String filename;
  final List<int> bytes;
  String get text => String.fromCharCodes(bytes);
}

abstract interface class AccountApi {
  Future<List<AccountSession>> sessions(String accessToken);

  Future<void> revokeSession(String accessToken, String sessionId);

  Future<void> revokeOtherSessions(String accessToken);

  Future<CodeDelivery> sendContactCode(
    String accessToken, {
    required ContactChannel channel,
    required String target,
  });

  Future<MeData> updateContact(
    String accessToken, {
    required ContactChannel channel,
    required String target,
    required String code,
  });

  Future<void> deleteAccount(
    String accessToken, {
    String? password,
    ContactChannel? channel,
    String? code,
  });

  Future<AccountExport> exportData(String accessToken);
}

class DioAccountApi implements AccountApi {
  DioAccountApi({String? baseUrl, Dio? dio})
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

  final Dio _dio;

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

  Future<Response<dynamic>> _guard(Future<Response<dynamic>> request) async {
    try {
      return await request;
    } on DioException catch (error) {
      _fail(error);
    }
  }

  Options _auth(String token) =>
      Options(headers: <String, String>{'Authorization': 'Bearer $token'});

  @override
  Future<List<AccountSession>> sessions(String accessToken) async {
    final Response<dynamic> response = await _guard(
      _dio.get<dynamic>('/app/account/sessions', options: _auth(accessToken)),
    );
    final List<dynamic> items =
        (response.data as Map<String, dynamic>)['items'] as List<dynamic>? ??
        const <dynamic>[];
    return items
        .whereType<Map<String, dynamic>>()
        .map(AccountSession.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> revokeSession(String accessToken, String sessionId) async {
    await _guard(
      _dio.delete<dynamic>(
        '/app/account/sessions/$sessionId',
        options: _auth(accessToken),
      ),
    );
  }

  @override
  Future<void> revokeOtherSessions(String accessToken) async {
    await _guard(
      _dio.delete<dynamic>(
        '/app/account/sessions',
        options: _auth(accessToken),
      ),
    );
  }

  @override
  Future<CodeDelivery> sendContactCode(
    String accessToken, {
    required ContactChannel channel,
    required String target,
  }) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/app/account/contact/codes',
        data: <String, dynamic>{
          'channel': channel.wire,
          'target': channel.normalize(target),
        },
        options: _auth(accessToken),
      ),
    );
    return CodeDelivery.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<MeData> updateContact(
    String accessToken, {
    required ContactChannel channel,
    required String target,
    required String code,
  }) async {
    final Response<dynamic> response = await _guard(
      _dio.put<dynamic>(
        '/app/account/contact',
        data: <String, dynamic>{
          'channel': channel.wire,
          'target': channel.normalize(target),
          'code': code,
        },
        options: _auth(accessToken),
      ),
    );
    return MeData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> deleteAccount(
    String accessToken, {
    String? password,
    ContactChannel? channel,
    String? code,
  }) async {
    await _guard(
      _dio.post<dynamic>(
        '/app/account/delete',
        data: <String, dynamic>{
          'password': ?password,
          'channel': ?channel?.wire,
          'code': ?code,
        },
        options: _auth(accessToken),
      ),
    );
  }

  @override
  Future<AccountExport> exportData(String accessToken) async {
    final Response<dynamic> response = await _guard(
      _dio.get<dynamic>(
        '/app/account/export',
        options: _auth(
          accessToken,
        ).copyWith(responseType: ResponseType.bytes),
      ),
    );
    final DateTime now = DateTime.now();
    String filename = 'anchor-export-${now.millisecondsSinceEpoch}.json';
    final String? disposition = response.headers.value(
      'content-disposition',
    );
    if (disposition != null) {
      final RegExpMatch? match = RegExp(
        'filename="?([^";]+)"?',
      ).firstMatch(disposition);
      if (match != null) filename = match.group(1)!;
    }
    final dynamic data = response.data;
    final List<int> bytes = data is List<int>
        ? data.cast<int>()
        : <int>[]; // 服务端异常时不让下载流程崩溃。
    return AccountExport(filename: filename, bytes: bytes);
  }
}
