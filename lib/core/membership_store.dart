import 'package:flutter/widgets.dart';

import 'package:anchor_app/core/membership_api.dart';

class MembershipStore extends ChangeNotifier {
  MembershipStore({required this.api});

  final MembershipApi api;
  String? _userId;
  MembershipData? _data;
  bool _loading = false;
  bool _redeeming = false;
  bool _failed = false;

  MembershipData? get data => _data;
  bool get isPro => _data?.isPro ?? false;
  bool get loading => _loading;
  bool get redeeming => _redeeming;
  bool get failed => _failed;

  void bindUser(String? userId) {
    if (_userId == userId) return;
    _userId = userId;
    _data = null;
    _loading = false;
    _redeeming = false;
    _failed = false;
    notifyListeners();
  }

  Future<void> ensureLoaded({bool force = false}) async {
    if (_userId == null || _loading) return;
    if (_data != null && !force) return;
    await refresh();
  }

  Future<void> refresh() async {
    if (_userId == null || _loading) return;
    _loading = true;
    _failed = false;
    notifyListeners();
    try {
      _data = await api.fetch();
    } catch (_) {
      _failed = true;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// 收到服务端的账号快照（WebSocket `type=account`）后覆盖本地会员状态。
  ///
  /// 推送里只有关键字段，没有兑换记录与今日用量，所以缺省项沿用当前值，
  /// 免得实时更新把「今天已经用掉的次数」清成 0。
  void applyRemote(Map<String, dynamic> json) {
    if (_userId == null) return;
    final MembershipData incoming = MembershipData.fromJson(json);
    final MembershipData? current = _data;
    _data = current == null
        ? incoming
        : MembershipData(
            plan: incoming.plan,
            planName: incoming.planName,
            active: incoming.active,
            expiresAt: incoming.expiresAt,
            lifetime: incoming.lifetime,
            assistantDailyLimit: incoming.assistantDailyLimit,
            assistantUsedToday: json.containsKey('assistant_used_today')
                ? incoming.assistantUsedToday
                : current.assistantUsedToday,
            proDailyLimit: incoming.proDailyLimit,
            aiCredits: json.containsKey('ai_credits')
                ? incoming.aiCredits
                : current.aiCredits,
            freeDailyPoints:
                (json['free_daily_points'] as num?)?.toInt() ??
                current.freeDailyPoints,
            freePointsUsed:
                (json['free_points_used'] as num?)?.toInt() ??
                current.freePointsUsed,
            freePointsRemaining:
                (json['free_points_remaining'] as num?)?.toInt() ??
                current.freePointsRemaining,
            redemptions: incoming.redemptions.isEmpty
                ? current.redemptions
                : incoming.redemptions,
          );
    _loading = false;
    _failed = false;
    notifyListeners();
  }

  Future<String> redeem(String code) async {
    if (_userId == null) return '请先登录';
    _redeeming = true;
    notifyListeners();
    try {
      final MembershipRedeemResult result = await api.redeem(code);
      _data = result.membership;
      _failed = false;
      return result.message;
    } finally {
      _redeeming = false;
      notifyListeners();
    }
  }
}

class MembershipStoreScope extends InheritedNotifier<MembershipStore> {
  const MembershipStoreScope({
    super.key,
    required MembershipStore store,
    required super.child,
  }) : super(notifier: store);

  static MembershipStore of(BuildContext context) {
    final MembershipStoreScope? scope = context
        .dependOnInheritedWidgetOfExactType<MembershipStoreScope>();
    assert(scope != null, 'MembershipStoreScope.of() 找不到 MembershipStoreScope');
    return scope!.notifier!;
  }

  static MembershipStore? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<MembershipStoreScope>()
      ?.notifier;
}
