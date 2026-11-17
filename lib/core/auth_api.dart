import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:anchor_app/core/device_label.dart';
import 'package:anchor_app/core/login_identifier.dart';

enum LoginChannel {
  email('email'),
  phone('phone');

  const LoginChannel(this.wire);

  final String wire;

  static LoginChannel fromIdentifier(String identifier) =>
      identifier.contains('@') ? LoginChannel.email : LoginChannel.phone;

  String normalize(String identifier) => this == LoginChannel.email
      ? identifier.trim()
      : LoginIdentifier.normalize(identifier);
}

enum ResetChannel {
  email('email'),
  sms('sms');

  const ResetChannel(this.wire);

  final String wire;
}

class ApiException implements Exception {
  const ApiException({this.statusCode, this.detail});

  final int? statusCode;
  final String? detail;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => 'ApiException($statusCode, $detail)';
}

class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final AppUser user;

  factory AuthTokens.fromJson(Map<String, dynamic> json) => AuthTokens(
    accessToken: json['access_token'] as String,
    refreshToken: json['refresh_token'] as String,
    user: AppUser.fromJson(json['user'] as Map<String, dynamic>),
  );
}

class AppUser {
  const AppUser({
    required this.id,
    this.email,
    this.phone,
    required this.displayName,
    this.avatarUrl,
    this.createdAt,
  });

  final String id;
  final String? email;
  final String? phone;
  final String displayName;
  final String? avatarUrl;
  final DateTime? createdAt;

  String get identifier => email ?? phone ?? '';

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as String,
    email: json['email'] as String?,
    phone: json['phone'] as String?,
    displayName: (json['display_name'] as String?)?.trim().isNotEmpty == true
        ? (json['display_name'] as String).trim()
        : 'Anchor',
    avatarUrl: json['avatar_url'] as String?,
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'email': email,
    'phone': phone,
    'display_name': displayName,
    'avatar_url': avatarUrl,
    'created_at': createdAt?.toIso8601String(),
  };
}

class AppProfile {
  const AppProfile({
    required this.age,
    required this.gender,
    required this.focusAreas,
    required this.workStart,
    required this.workEnd,
    required this.energyPeak,
    required this.timezone,
    required this.notificationsOptIn,
    this.taskRemindersEnabled = true,
    this.habitRemindersEnabled = true,
    this.projectActivityEnabled = true,
  });

  final int age;
  final String gender;
  final List<String> focusAreas;
  final String workStart;
  final String workEnd;
  final String energyPeak;
  final String timezone;
  final bool notificationsOptIn;
  final bool taskRemindersEnabled;
  final bool habitRemindersEnabled;
  final bool projectActivityEnabled;

  AppProfile copyWith({
    bool? taskRemindersEnabled,
    bool? habitRemindersEnabled,
    bool? projectActivityEnabled,
  }) => AppProfile(
    age: age,
    gender: gender,
    focusAreas: focusAreas,
    workStart: workStart,
    workEnd: workEnd,
    energyPeak: energyPeak,
    timezone: timezone,
    notificationsOptIn: notificationsOptIn,
    taskRemindersEnabled: taskRemindersEnabled ?? this.taskRemindersEnabled,
    habitRemindersEnabled: habitRemindersEnabled ?? this.habitRemindersEnabled,
    projectActivityEnabled:
        projectActivityEnabled ?? this.projectActivityEnabled,
  );

  factory AppProfile.fromJson(Map<String, dynamic> json) => AppProfile(
    age: json['age'] as int,
    gender: json['gender'] as String,
    focusAreas: (json['focus_areas'] as List<dynamic>).cast<String>(),
    workStart: json['work_start'] as String,
    workEnd: json['work_end'] as String,
    energyPeak: json['energy_peak'] as String,
    timezone: json['timezone'] as String,
    notificationsOptIn: json['notifications_opt_in'] as bool,
    taskRemindersEnabled: json['task_reminders_enabled'] as bool? ?? true,
    habitRemindersEnabled: json['habit_reminders_enabled'] as bool? ?? true,
    projectActivityEnabled: json['project_activity_enabled'] as bool? ?? true,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'age': age,
    'gender': gender,
    'focus_areas': focusAreas,
    'work_start': workStart,
    'work_end': workEnd,
    'energy_peak': energyPeak,
    'timezone': timezone,
    'notifications_opt_in': notificationsOptIn,
    'task_reminders_enabled': taskRemindersEnabled,
    'habit_reminders_enabled': habitRemindersEnabled,
    'project_activity_enabled': projectActivityEnabled,
  };
}

class MeData {
  const MeData({
    required this.user,
    required this.hasPassword,
    required this.profile,
    required this.onboardingCompleted,
  });

  final AppUser user;
  final bool hasPassword;
  final AppProfile? profile;
  final bool onboardingCompleted;

  factory MeData.fromJson(Map<String, dynamic> json) => MeData(
    user: AppUser.fromJson(json['user'] as Map<String, dynamic>),
    hasPassword: json['has_password'] as bool,
    profile: json['profile'] == null
        ? null
        : AppProfile.fromJson(json['profile'] as Map<String, dynamic>),
    onboardingCompleted: json['onboarding_completed'] as bool,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'user': user.toJson(),
    'has_password': hasPassword,
    'profile': profile?.toJson(),
    'onboarding_completed': onboardingCompleted,
  };
}

class CodeDelivery {
  const CodeDelivery({
    required this.channel,
    required this.target,
    required this.retryAfter,
  });

  final String channel;
  final String target;
  final int retryAfter;

  factory CodeDelivery.fromJson(Map<String, dynamic> json) => CodeDelivery(
    channel: json['channel'] as String,
    target: json['target'] as String,
    retryAfter: (json['retry_after'] as num?)?.toInt() ?? 60,
  );
}

class OnboardingPayload {
  const OnboardingPayload({
    required this.nickname,
    required this.age,
    required this.gender,
    required this.focusAreas,
    required this.workStart,
    required this.workEnd,
    required this.energyPeak,
    required this.timezone,
    required this.notificationsOptIn,
  });

  final String nickname;
  final int age;
  final String gender;
  final List<String> focusAreas;
  final String workStart;
  final String workEnd;
  final String energyPeak;
  final String timezone;
  final bool notificationsOptIn;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'version': 1,
    'nickname': nickname,
    'age': age,
    'gender': gender,
    'focus_areas': focusAreas,
    'work_start': workStart,
    'work_end': workEnd,
    'energy_peak': energyPeak,
    'timezone': timezone,
    'notifications_opt_in': notificationsOptIn,
  };
}

/// 引导里采集的偏好可在设置页继续修改；只发送真正变化的字段。
class ProfilePreferencesUpdate {
  const ProfilePreferencesUpdate({
    this.workStart,
    this.workEnd,
    this.energyPeak,
    this.timezone,
    this.focusAreas,
    this.age,
    this.gender,
  });

  final String? workStart;
  final String? workEnd;
  final String? energyPeak;
  final String? timezone;
  final List<String>? focusAreas;
  final int? age;
  final String? gender;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'work_start': ?workStart,
    'work_end': ?workEnd,
    'energy_peak': ?energyPeak,
    'timezone': ?timezone,
    'focus_areas': ?focusAreas,
    'age': ?age,
    'gender': ?gender,
  };
}

abstract interface class AuthApi {
  Future<CodeDelivery> sendLoginCode({
    required String identifier,
    required LoginChannel channel,
  });

  Future<AuthTokens> verifyLoginCode({
    required String identifier,
    required LoginChannel channel,
    required String code,
  });

  Future<AuthTokens> loginWithPassword({
    required String identifier,
    required String password,
  });

  Future<AuthTokens> refresh(String refreshToken);

  Future<MeData> me(String accessToken);

  Future<MeData> submitOnboarding(
    String accessToken,
    OnboardingPayload payload,
  );

  Future<MeData> updateNotificationSettings(
    String accessToken, {
    bool? taskRemindersEnabled,
    bool? habitRemindersEnabled,
    bool? projectActivityEnabled,
  });

  Future<MeData> updateProfile(
    String accessToken,
    ProfilePreferencesUpdate update,
  );

  Future<MeData> uploadAvatar(
    String accessToken,
    Uint8List bytes, {
    required String filename,
  });

  Future<CodeDelivery> sendResetCode({
    required String identifier,
    required ResetChannel channel,
  });

  Future<void> resetPassword({
    required String identifier,
    required ResetChannel channel,
    required String code,
    required String newPassword,
  });

  Future<void> updatePassword({
    required String accessToken,
    required String newPassword,
    String? currentPassword,
  });

  Future<void> logout(String accessToken);
}

class ApiConfig {
  static const String _configured = String.fromEnvironment(
    'ANCHOR_API_BASE_URL',
    defaultValue: '',
  );

  static String get baseUrl {
    if (_configured.isNotEmpty) return _configured;
    // 真机 debug 包也走线上：README 之外没有构建脚本注入 dart-define，
    // Android 默认 10.0.2.2 只有模拟器能用，装到手机后会所有请求失败。
    // 模拟器调试时用 --dart-define=ANCHOR_API_BASE_URL=http://10.0.2.2:8000/api。
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'https://todo.virtheart.com/api';
    }
    if (kReleaseMode) return 'https://todo.virtheart.com/api';
    return 'http://127.0.0.1:8000/api';
  }
}

class DioAuthApi implements AuthApi {
  DioAuthApi({
    String? baseUrl,
    Dio? dio,
    Future<String?> Function()? deviceLabel,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: baseUrl ?? ApiConfig.baseUrl,
               connectTimeout: const Duration(seconds: 15),
               receiveTimeout: const Duration(seconds: 20),
               headers: const <String, String>{'Accept': 'application/json'},
             ),
           ),
       _deviceLabel = deviceLabel ?? currentDeviceLabel;

  final Dio _dio;
  final Future<String?> Function() _deviceLabel;

  Future<Map<String, dynamic>> _loginBody(Map<String, dynamic> body) async {
    final String? label = await _deviceLabel();
    return <String, dynamic>{
      ...body,
      if (label != null && label.isNotEmpty) 'device_name': label,
    };
  }

  Never _fail(DioException error) {
    final Response<dynamic>? response = error.response;
    final dynamic data = response?.data;
    String? detail;
    if (data is Map<String, dynamic>) {
      final dynamic raw = data['detail'];
      if (raw is String) {
        detail = raw;
      } else if (raw is List<dynamic>) {
        detail = raw
            .whereType<Map<String, dynamic>>()
            .map((Map<String, dynamic> item) => item['msg'])
            .whereType<String>()
            .join('；');
      }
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
  Future<CodeDelivery> sendLoginCode({
    required String identifier,
    required LoginChannel channel,
  }) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/auth/codes',
        data: <String, dynamic>{
          'channel': channel.wire,
          'target': channel.normalize(identifier),
        },
      ),
    );
    return CodeDelivery.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AuthTokens> verifyLoginCode({
    required String identifier,
    required LoginChannel channel,
    required String code,
  }) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/auth/login',
        data: await _loginBody(<String, dynamic>{
          'channel': channel.wire,
          'target': channel.normalize(identifier),
          'code': code,
        }),
      ),
    );
    return AuthTokens.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AuthTokens> loginWithPassword({
    required String identifier,
    required String password,
  }) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/auth/password/login',
        data: await _loginBody(<String, dynamic>{
          'identifier': LoginIdentifier.normalize(identifier),
          'password': password,
        }),
      ),
    );
    return AuthTokens.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AuthTokens> refresh(String refreshToken) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/auth/refresh',
        data: <String, dynamic>{'refresh_token': refreshToken},
      ),
    );
    return AuthTokens.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<MeData> me(String accessToken) async {
    final Response<dynamic> response = await _guard(
      _dio.get<dynamic>('/auth/me', options: _auth(accessToken)),
    );
    return MeData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<MeData> submitOnboarding(
    String accessToken,
    OnboardingPayload payload,
  ) async {
    final Response<dynamic> response = await _guard(
      _dio.put<dynamic>(
        '/app/onboarding',
        data: payload.toJson(),
        options: _auth(accessToken),
      ),
    );
    return MeData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<MeData> updateNotificationSettings(
    String accessToken, {
    bool? taskRemindersEnabled,
    bool? habitRemindersEnabled,
    bool? projectActivityEnabled,
  }) async {
    final Response<dynamic> response = await _guard(
      _dio.patch<dynamic>(
        '/app/profile/notifications',
        data: <String, dynamic>{
          'task_reminders_enabled': ?taskRemindersEnabled,
          'habit_reminders_enabled': ?habitRemindersEnabled,
          'project_activity_enabled': ?projectActivityEnabled,
        },
        options: _auth(accessToken),
      ),
    );
    return MeData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<MeData> updateProfile(
    String accessToken,
    ProfilePreferencesUpdate update,
  ) async {
    final Response<dynamic> response = await _guard(
      _dio.patch<dynamic>(
        '/app/profile',
        data: update.toJson(),
        options: _auth(accessToken),
      ),
    );
    return MeData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<MeData> uploadAvatar(
    String accessToken,
    Uint8List bytes, {
    required String filename,
  }) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/app/profile/avatar',
        data: FormData.fromMap(<String, dynamic>{
          'file': MultipartFile.fromBytes(bytes, filename: filename),
        }),
        options: _auth(accessToken),
      ),
    );
    return MeData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<CodeDelivery> sendResetCode({
    required String identifier,
    required ResetChannel channel,
  }) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/auth/password/codes',
        data: <String, dynamic>{
          'identifier': LoginIdentifier.normalize(identifier),
          'channel': channel.wire,
        },
      ),
    );
    return CodeDelivery.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> resetPassword({
    required String identifier,
    required ResetChannel channel,
    required String code,
    required String newPassword,
  }) async {
    await _guard(
      _dio.post<dynamic>(
        '/auth/password/reset',
        data: <String, dynamic>{
          'identifier': LoginIdentifier.normalize(identifier),
          'channel': channel.wire,
          'code': code,
          'new_password': newPassword,
        },
      ),
    );
  }

  @override
  Future<void> updatePassword({
    required String accessToken,
    required String newPassword,
    String? currentPassword,
  }) async {
    await _guard(
      _dio.put<dynamic>(
        '/auth/password',
        data: <String, dynamic>{
          'new_password': newPassword,
          'current_password': ?currentPassword,
        },
        options: _auth(accessToken),
      ),
    );
  }

  @override
  Future<void> logout(String accessToken) async {
    await _guard(
      _dio.post<dynamic>('/auth/logout', options: _auth(accessToken)),
    );
  }
}
