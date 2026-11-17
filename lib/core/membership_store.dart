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
