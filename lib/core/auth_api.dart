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
  const ApiException({this.statusCode, this.detail, this.code, this.feature});

  final int? statusCode;
  final String? detail;

  /// 结构化错误码，例如协作接口返回的 `pro_required`。
  final String? code;

  /// 结构化错误涉及的功能名，例如 `collaboration`。
  final String? feature;

  bool get isUnauthorized => statusCode == 401;

  /// 需要开通 HostBox Pro 才能使用该功能。
  bool get isProRequired => code == 'pro_required' || statusCode == 402;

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
    this.cohort = 'standard',
  });

  final String id;
  final String? email;
  final String? phone;
  final String displayName;
  final String? avatarUrl;
  final DateTime? createdAt;
  final String cohort;

  String get identifier => email ?? phone ?? '';

  /// 内测分组才开放 AI 入口与 AI 点数。
  bool get isBeta => cohort == 'beta';

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as String,
    email: json['email'] as String?,
    phone: json['phone'] as String?,
    displayName: (json['display_name'] as String?)?.trim().isNotEmpty == true
        ? (json['display_name'] as String).trim()
        : 'HostBox',
    avatarUrl: json['avatar_url'] as String?,
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    cohort: json['cohort'] as String? ?? 'standard',
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'email': email,
    'phone': phone,
    'display_name': displayName,
    'avatar_url': avatarUrl,
    'created_at': createdAt?.toIso8601String(),
    'cohort': cohort,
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
    this.mentionsEnabled = true,
    this.commentsEnabled = false,
    this.assignedToMeEnabled = true,
    this.quietHoursEnabled = false,
    this.quietHoursStart = '22:00',
    this.quietHoursEnd = '08:00',
    this.morningBriefEnabled = true,
    this.morningBriefTime = '07:45',
    this.eveningReviewEnabled = false,
    this.eveningReviewTime = '18:30',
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
  final bool mentionsEnabled;
  final bool commentsEnabled;
  final bool assignedToMeEnabled;
  final bool quietHoursEnabled;
  final String quietHoursStart;
  final String quietHoursEnd;
  final bool morningBriefEnabled;
  final String morningBriefTime;
  final bool eveningReviewEnabled;
  final String eveningReviewTime;

  AppProfile copyWith({
    bool? taskRemindersEnabled,
    bool? habitRemindersEnabled,
    bool? projectActivityEnabled,
    bool? mentionsEnabled,
    bool? commentsEnabled,
    bool? assignedToMeEnabled,
    bool? quietHoursEnabled,
    String? quietHoursStart,
    String? quietHoursEnd,
    bool? morningBriefEnabled,
    String? morningBriefTime,
    bool? eveningReviewEnabled,
    String? eveningReviewTime,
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
    mentionsEnabled: mentionsEnabled ?? this.mentionsEnabled,
    commentsEnabled: commentsEnabled ?? this.commentsEnabled,
    assignedToMeEnabled: assignedToMeEnabled ?? this.assignedToMeEnabled,
    quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
    quietHoursStart: quietHoursStart ?? this.quietHoursStart,
    quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
    morningBriefEnabled: morningBriefEnabled ?? this.morningBriefEnabled,
    morningBriefTime: morningBriefTime ?? this.morningBriefTime,
    eveningReviewEnabled: eveningReviewEnabled ?? this.eveningReviewEnabled,
    eveningReviewTime: eveningReviewTime ?? this.eveningReviewTime,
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
    mentionsEnabled: json['mentions_enabled'] as bool? ?? true,
    commentsEnabled: json['comments_enabled'] as bool? ?? false,
    assignedToMeEnabled: json['assigned_to_me_enabled'] as bool? ?? true,
    quietHoursEnabled: json['quiet_hours_enabled'] as bool? ?? false,
    quietHoursStart: json['quiet_hours_start'] as String? ?? '22:00',
    quietHoursEnd: json['quiet_hours_end'] as String? ?? '08:00',
    morningBriefEnabled: json['morning_brief_enabled'] as bool? ?? true,
    morningBriefTime: json['morning_brief_time'] as String? ?? '07:45',
    eveningReviewEnabled: json['evening_review_enabled'] as bool? ?? false,
    eveningReviewTime: json['evening_review_time'] as String? ?? '18:30',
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
    'mentions_enabled': mentionsEnabled,
    'comments_enabled': commentsEnabled,
    'assigned_to_me_enabled': assignedToMeEnabled,
    'quiet_hours_enabled': quietHoursEnabled,
    'quiet_hours_start': quietHoursStart,
    'quiet_hours_end': quietHoursEnd,
    'morning_brief_enabled': morningBriefEnabled,
    'morning_brief_time': morningBriefTime,
    'evening_review_enabled': eveningReviewEnabled,
    'evening_review_time': eveningReviewTime,
  };
}

/// 审核中的变更。提交后昵称/头像不会立刻改变，通过才生效。
class PendingReview {
  const PendingReview({
    required this.target,
    required this.stage,
    required this.submittedAt,
  });

  final String target;
  final String stage;
  final DateTime submittedAt;

  factory PendingReview.fromJson(Map<String, dynamic> json) => PendingReview(
    target: json['target'] as String,
    stage: json['stage'] as String,
    submittedAt:
        DateTime.tryParse(json['submitted_at'] as String? ?? '')?.toLocal() ??
        DateTime.now(),
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'target': target,
    'stage': stage,
    'submitted_at': submittedAt.toUtc().toIso8601String(),
  };
}

/// 本月还能改几次。limit 为 0 表示不限。
class ModerationQuota {
  const ModerationQuota({
    required this.target,
    required this.limit,
    required this.used,
    required this.remaining,
    required this.resetsAt,
  });

  final String target;
  final int limit;
  final int used;
  final int? remaining;
  final DateTime resetsAt;

  bool get unlimited => limit <= 0;

  factory ModerationQuota.fromJson(Map<String, dynamic> json) =>
      ModerationQuota(
        target: json['target'] as String,
        limit: json['limit'] as int,
        used: json['used'] as int,
        remaining: json['remaining'] as int?,
        resetsAt:
            DateTime.tryParse(json['resets_at'] as String? ?? '')?.toLocal() ??
            DateTime.now(),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'target': target,
    'limit': limit,
    'used': used,
    'remaining': remaining,
    'resets_at': resetsAt.toUtc().toIso8601String(),
  };
}

class MeData {
  const MeData({
    required this.user,
    required this.hasPassword,
    required this.profile,
    required this.onboardingCompleted,
    this.pendingReviews = const <PendingReview>[],
    this.moderationQuota = const <ModerationQuota>[],
  });

  final AppUser user;
  final bool hasPassword;
  final AppProfile? profile;
  final bool onboardingCompleted;
  final List<PendingReview> pendingReviews;
  final List<ModerationQuota> moderationQuota;

  factory MeData.fromJson(Map<String, dynamic> json) => MeData(
    user: AppUser.fromJson(json['user'] as Map<String, dynamic>),
    hasPassword: json['has_password'] as bool,
    profile: json['profile'] == null
        ? null
        : AppProfile.fromJson(json['profile'] as Map<String, dynamic>),
    onboardingCompleted: json['onboarding_completed'] as bool,
    pendingReviews: (json['pending_reviews'] as List<dynamic>? ?? <dynamic>[])
        .map((item) => PendingReview.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    moderationQuota: (json['moderation_quota'] as List<dynamic>? ?? <dynamic>[])
        .map((item) => ModerationQuota.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'user': user.toJson(),
    'has_password': hasPassword,
    'profile': profile?.toJson(),
    'onboarding_completed': onboardingCompleted,
    'pending_reviews': pendingReviews
        .map((item) => item.toJson())
        .toList(growable: false),
    'moderation_quota': moderationQuota
        .map((item) => item.toJson())
        .toList(growable: false),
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

/// 服务端当前可用的第三方登录渠道。
class OAuthProviderAvailability {
  const OAuthProviderAvailability({
    required this.xiaomi,
    required this.alipay,
    required this.douyin,
    required this.wechat,
  });

  final bool xiaomi;
  final bool alipay;
  final bool douyin;
  final bool wechat;

  factory OAuthProviderAvailability.fromJson(Map<String, dynamic> json) =>
      OAuthProviderAvailability(
        xiaomi: json['xiaomi'] as bool? ?? false,
        alipay: json['alipay'] as bool? ?? false,
        douyin: json['douyin'] as bool? ?? false,
        wechat: json['wechat'] as bool? ?? false,
      );
}

/// 客户端注册微信 SDK 需要的公开参数；AppSecret 只在服务端使用。
class WechatClientConfig {
  const WechatClientConfig({required this.appId, this.universalLink});

  final String appId;

  /// iOS 注册微信 SDK 必需；Android 会忽略。
  final String? universalLink;

  factory WechatClientConfig.fromJson(Map<String, dynamic> json) {
    final String? link = json['universal_link'] as String?;
    return WechatClientConfig(
      appId: json['app_id'] as String? ?? '',
      universalLink: link == null || link.isEmpty ? null : link,
    );
  }
}

/// 第三方登录结果：已关联直接给 tokens；未关联只给一次性 ticket，等用户选择。
class OAuthLoginResult {
  const OAuthLoginResult({this.tokens, this.ticket});

  final AuthTokens? tokens;
  final String? ticket;

  bool get accountRequired => ticket != null;

  factory OAuthLoginResult.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic>? tokens =
        json['tokens'] as Map<String, dynamic>?;
    return OAuthLoginResult(
      tokens: tokens == null ? null : AuthTokens.fromJson(tokens),
      ticket: json['ticket'] as String?,
    );
  }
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
    this.displayName,
    this.workStart,
    this.workEnd,
    this.energyPeak,
    this.timezone,
    this.focusAreas,
    this.age,
    this.gender,
  });

  /// 昵称存在账号上，和档案字段分开，没完成引导也能改。
  final String? displayName;
  final String? workStart;
  final String? workEnd;
  final String? energyPeak;
  final String? timezone;
  final List<String>? focusAreas;
  final int? age;
  final String? gender;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'display_name': ?displayName,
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
    bool? mentionsEnabled,
    bool? commentsEnabled,
    bool? assignedToMeEnabled,
    bool? quietHoursEnabled,
    String? quietHoursStart,
    String? quietHoursEnd,
    bool? morningBriefEnabled,
    String? morningBriefTime,
    bool? eveningReviewEnabled,
    String? eveningReviewTime,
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

  Future<OAuthProviderAvailability> oauthProviders();

  Future<AuthTokens> loginWithXiaomi({required String authCode});

  Future<String> alipayAuthInfo();

  Future<OAuthLoginResult> loginWithAlipay({required String authCode});

  Future<AuthTokens> registerWithAlipay({required String ticket});

  Future<AuthTokens> bindAlipay({
    required String ticket,
    required LoginChannel channel,
    required String target,
    required String code,
  });

  Future<String> douyinClientKey();

  Future<OAuthLoginResult> loginWithDouyin({required String authCode});

  Future<AuthTokens> registerWithDouyin({required String ticket});

  Future<AuthTokens> bindDouyin({
    required String ticket,
    required LoginChannel channel,
    required String target,
    required String code,
  });

  Future<WechatClientConfig> wechatClientConfig();

  Future<OAuthLoginResult> loginWithWechat({required String authCode});

  Future<AuthTokens> registerWithWechat({required String ticket});

  Future<AuthTokens> bindWithWechat({
    required String ticket,
    required LoginChannel channel,
    required String target,
    required String code,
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
      return 'https://hostbox.virtheart.com/api';
    }
    // 桌面端没有「模拟器访问宿主机」的问题，debug 也默认连线上；
    // 要连本地后端就显式传 --dart-define=ANCHOR_API_BASE_URL=http://127.0.0.1:8000/api。
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.macOS ||
            defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.linux)) {
      return 'https://hostbox.virtheart.com/api';
    }
    if (kReleaseMode) return 'https://hostbox.virtheart.com/api';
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
    bool? mentionsEnabled,
    bool? commentsEnabled,
    bool? assignedToMeEnabled,
    bool? quietHoursEnabled,
    String? quietHoursStart,
    String? quietHoursEnd,
    bool? morningBriefEnabled,
    String? morningBriefTime,
    bool? eveningReviewEnabled,
    String? eveningReviewTime,
  }) async {
    final Response<dynamic> response = await _guard(
      _dio.patch<dynamic>(
        '/app/profile/notifications',
        data: <String, dynamic>{
          'task_reminders_enabled': ?taskRemindersEnabled,
          'habit_reminders_enabled': ?habitRemindersEnabled,
          'project_activity_enabled': ?projectActivityEnabled,
          'mentions_enabled': ?mentionsEnabled,
          'comments_enabled': ?commentsEnabled,
          'assigned_to_me_enabled': ?assignedToMeEnabled,
          'quiet_hours_enabled': ?quietHoursEnabled,
          'quiet_hours_start': ?quietHoursStart,
          'quiet_hours_end': ?quietHoursEnd,
          'morning_brief_enabled': ?morningBriefEnabled,
          'morning_brief_time': ?morningBriefTime,
          'evening_review_enabled': ?eveningReviewEnabled,
          'evening_review_time': ?eveningReviewTime,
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
  Future<OAuthProviderAvailability> oauthProviders() async {
    final Response<dynamic> response = await _guard(
      _dio.get<dynamic>('/auth/oauth/providers'),
    );
    return OAuthProviderAvailability.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  @override
  Future<AuthTokens> loginWithXiaomi({required String authCode}) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/auth/oauth/xiaomi/one-click',
        data: await _loginBody(<String, dynamic>{'code': authCode}),
      ),
    );
    return AuthTokens.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<String> alipayAuthInfo() async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>('/auth/oauth/alipay/auth-info'),
    );
    final Map<String, dynamic> data = response.data as Map<String, dynamic>;
    return data['auth_info'] as String;
  }

  @override
  Future<OAuthLoginResult> loginWithAlipay({required String authCode}) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/auth/oauth/alipay/login',
        data: await _loginBody(<String, dynamic>{'auth_code': authCode}),
      ),
    );
    return OAuthLoginResult.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AuthTokens> registerWithAlipay({required String ticket}) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/auth/oauth/alipay/register',
        data: await _loginBody(<String, dynamic>{'ticket': ticket}),
      ),
    );
    return AuthTokens.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AuthTokens> bindAlipay({
    required String ticket,
    required LoginChannel channel,
    required String target,
    required String code,
  }) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/auth/oauth/alipay/bind',
        data: await _loginBody(<String, dynamic>{
          'ticket': ticket,
          'channel': channel.wire,
          'target': channel.normalize(target),
          'code': code,
        }),
      ),
    );
    return AuthTokens.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<String> douyinClientKey() async {
    final Response<dynamic> response = await _guard(
      _dio.get<dynamic>('/auth/oauth/douyin/config'),
    );
    final Map<String, dynamic> data = response.data as Map<String, dynamic>;
    return data['client_key'] as String;
  }

  @override
  Future<OAuthLoginResult> loginWithDouyin({required String authCode}) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/auth/oauth/douyin/login',
        data: await _loginBody(<String, dynamic>{'auth_code': authCode}),
      ),
    );
    return OAuthLoginResult.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AuthTokens> registerWithDouyin({required String ticket}) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/auth/oauth/douyin/register',
        data: await _loginBody(<String, dynamic>{'ticket': ticket}),
      ),
    );
    return AuthTokens.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AuthTokens> bindDouyin({
    required String ticket,
    required LoginChannel channel,
    required String target,
    required String code,
  }) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/auth/oauth/douyin/bind',
        data: await _loginBody(<String, dynamic>{
          'ticket': ticket,
          'channel': channel.wire,
          'target': channel.normalize(target),
          'code': code,
        }),
      ),
    );
    return AuthTokens.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<WechatClientConfig> wechatClientConfig() async {
    final Response<dynamic> response = await _guard(
      _dio.get<dynamic>('/auth/oauth/wechat/config'),
    );
    return WechatClientConfig.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<OAuthLoginResult> loginWithWechat({required String authCode}) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/auth/oauth/wechat/login',
        data: await _loginBody(<String, dynamic>{'auth_code': authCode}),
      ),
    );
    return OAuthLoginResult.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AuthTokens> registerWithWechat({required String ticket}) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/auth/oauth/wechat/register',
        data: await _loginBody(<String, dynamic>{'ticket': ticket}),
      ),
    );
    return AuthTokens.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AuthTokens> bindWithWechat({
    required String ticket,
    required LoginChannel channel,
    required String target,
    required String code,
  }) async {
    final Response<dynamic> response = await _guard(
      _dio.post<dynamic>(
        '/auth/oauth/wechat/bind',
        data: await _loginBody(<String, dynamic>{
          'ticket': ticket,
          'channel': channel.wire,
          'target': channel.normalize(target),
          'code': code,
        }),
      ),
    );
    return AuthTokens.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> logout(String accessToken) async {
    await _guard(
      _dio.post<dynamic>('/auth/logout', options: _auth(accessToken)),
    );
  }
}
