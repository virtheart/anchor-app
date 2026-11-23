import 'package:dio/dio.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/task_api.dart';

class MembershipRedemptionData {
  const MembershipRedemptionData({
    required this.id,
    required this.plan,
    required this.durationDays,
    required this.expiresAt,
    required this.source,
    required this.createdAt,
    this.code,
  });

  final String id;
  final String? code;
  final String plan;
  final int durationDays;
  final DateTime expiresAt;
  final String source;
  final DateTime createdAt;

  factory MembershipRedemptionData.fromJson(Map<String, dynamic> json) =>
      MembershipRedemptionData(
        id: json['id'] as String,
        code: json['code'] as String?,
        plan: json['plan'] as String? ?? 'pro',
        durationDays: (json['duration_days'] as num?)?.toInt() ?? 0,
        expiresAt:
            DateTime.tryParse(json['expires_at'] as String? ?? '')?.toLocal() ??
            DateTime.now(),
        source: json['source'] as String? ?? 'redeem',
        createdAt:
            DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal() ??
            DateTime.now(),
      );
}

class MembershipData {
  const MembershipData({
    required this.plan,
    required this.planName,
    required this.active,
    required this.assistantDailyLimit,
    required this.assistantUsedToday,
    this.proDailyLimit = 200,
    this.lifetime = false,
    this.aiCredits = 0,
    this.freeDailyPoints = 0,
    this.freePointsUsed = 0,
    this.freePointsRemaining = 0,
    this.expiresAt,
    this.redemptions = const <MembershipRedemptionData>[],
  });

  final String plan;
  final String planName;
  final bool active;
  final DateTime? expiresAt;
  final int assistantDailyLimit;
  final int assistantUsedToday;
  final int proDailyLimit;

  /// 一次买断的永久会员：到期时间仍然存在（用于兼容旧查询），但不生效。
  final bool lifetime;

  /// 购买得到的 AI 点数余额，永久有效。
  final int aiCredits;

  /// 每日免费 AI 点数与今日消耗。
  final int freeDailyPoints;
  final int freePointsUsed;
  final int freePointsRemaining;

  final List<MembershipRedemptionData> redemptions;

  bool get isPro => active && plan == 'pro';

  int get daysLeft {
    if (lifetime) return 0;
    final DateTime? expiry = expiresAt;
    if (!active || expiry == null) return 0;
    final Duration left = expiry.difference(DateTime.now());
    if (left.isNegative) return 0;
    // 不足一天按一天算，但整 7 天不能算成 8 天。
    final int minutes = left.inMinutes;
    if (minutes <= 0) return 1;
    return (minutes + Duration.minutesPerDay - 1) ~/ Duration.minutesPerDay;
  }

  factory MembershipData.fromJson(Map<String, dynamic> json) => MembershipData(
    plan: json['plan'] as String? ?? 'free',
    planName: json['plan_name'] as String? ?? 'HostBox Free',
    active: json['active'] as bool? ?? false,
    expiresAt: DateTime.tryParse(json['expires_at'] as String? ?? '')
        ?.toLocal(),
    assistantDailyLimit: (json['assistant_daily_limit'] as num?)?.toInt() ?? 0,
    assistantUsedToday: (json['assistant_used_today'] as num?)?.toInt() ?? 0,
    proDailyLimit: (json['pro_daily_limit'] as num?)?.toInt() ?? 200,
    lifetime: json['lifetime'] as bool? ?? false,
    aiCredits: (json['ai_credits'] as num?)?.toInt() ?? 0,
    freeDailyPoints:
        (json['free_daily_points'] as num?)?.toInt() ??
        (json['assistant_daily_limit'] as num?)?.toInt() ??
        0,
    freePointsUsed:
        (json['free_points_used'] as num?)?.toInt() ??
        (json['assistant_used_today'] as num?)?.toInt() ??
        0,
    freePointsRemaining:
        (json['free_points_remaining'] as num?)?.toInt() ??
        (((json['free_daily_points'] as num?)?.toInt() ?? 0) -
                ((json['free_points_used'] as num?)?.toInt() ?? 0))
            .clamp(0, 1 << 30)
            .toInt(),
    redemptions: <MembershipRedemptionData>[
      for (final dynamic item
          in json['redemptions'] as List<dynamic>? ?? const <dynamic>[])
        MembershipRedemptionData.fromJson(item as Map<String, dynamic>),
    ],
  );
}

class MembershipRedeemResult {
  const MembershipRedeemResult({
    required this.membership,
    required this.message,
  });

  final MembershipData membership;
  final String message;
}

abstract interface class MembershipApi {
  Future<MembershipData> fetch();

  Future<MembershipRedeemResult> redeem(String code);
}

class DioMembershipApi implements MembershipApi {
  DioMembershipApi(this._session, {String? baseUrl, Dio? dio})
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
  Future<MembershipData> fetch() async {
    final Response<dynamic> response = await _authorized(
      (String token) =>
          _dio.get<dynamic>('/app/membership', options: _auth(token)),
    );
    return MembershipData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<MembershipRedeemResult> redeem(String code) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/membership/redeem',
        data: <String, dynamic>{'code': code},
        options: _auth(token),
      ),
    );
    final Map<String, dynamic> body = response.data as Map<String, dynamic>;
    return MembershipRedeemResult(
      membership: MembershipData.fromJson(
        body['membership'] as Map<String, dynamic>? ??
            const <String, dynamic>{},
      ),
      message: body['message'] as String? ?? '兑换成功',
    );
  }
}
