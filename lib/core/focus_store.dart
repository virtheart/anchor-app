import 'package:flutter/widgets.dart';

import 'package:anchor_app/core/focus_api.dart';

/// L01 统计与 F04「今天」进度共用；会话上报成功后直接用服务端回传的汇总覆盖。
class FocusStore extends ChangeNotifier {
  FocusStore({required this.api});

  final FocusApi api;
  String? _userId;
  FocusSummaryData? _summary;
  bool _loading = false;
  bool _failed = false;
  bool _recording = false;

  FocusSummaryData? get summary => _summary;
  List<FocusSessionData> get todaySessions =>
      _summary?.todaySessions ?? const <FocusSessionData>[];
  bool get loaded => _summary != null;
  bool get loading => _loading;
  bool get failed => _failed;
  bool get recording => _recording;

  void bindUser(String? userId) {
    if (_userId == userId) return;
    _userId = userId;
    _summary = null;
    _loading = false;
    _failed = false;
    _recording = false;
    notifyListeners();
  }

  Future<void> ensureLoaded({bool force = false}) async {
    if (_userId == null || _loading) return;
    if (_summary != null && !force) return;
    await refresh();
  }

  Future<void> refresh() async {
    if (_userId == null || _loading) return;
    _loading = true;
    _failed = false;
    notifyListeners();
    try {
      _summary = await api.summary();
    } catch (_) {
      _failed = true;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// 上报一次完成的专注块；失败时抛出，由页面提示用户。
  Future<void> recordSession({String? taskId, required int minutes}) async {
    if (_userId == null) return;
    _recording = true;
    notifyListeners();
    try {
      _summary = await api.recordSession(taskId: taskId, minutes: minutes);
      _failed = false;
    } finally {
      _recording = false;
      notifyListeners();
    }
  }
}

class FocusStoreScope extends InheritedNotifier<FocusStore> {
  const FocusStoreScope({
    super.key,
    required FocusStore store,
    required super.child,
  }) : super(notifier: store);

  static FocusStore of(BuildContext context) {
    final FocusStoreScope? scope = context
        .dependOnInheritedWidgetOfExactType<FocusStoreScope>();
    assert(scope != null, 'FocusStoreScope.of() 找不到 FocusStoreScope');
    return scope!.notifier!;
  }

  static FocusStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FocusStoreScope>()?.notifier;
}
