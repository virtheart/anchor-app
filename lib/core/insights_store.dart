import 'package:flutter/widgets.dart';

import 'package:anchor_app/core/insights_api.dart';

/// I01/I02/I03 共用一份缓存：切页不重复请求，30 秒后再次进入会刷新。
class InsightsStore extends ChangeNotifier {
  InsightsStore({required this.api});

  static const Duration _freshFor = Duration(seconds: 30);

  final InsightsApi api;
  String? _userId;

  List<InsightsWeekData> _weeks = const <InsightsWeekData>[];
  InsightsTrendsData? _trends;
  List<InsightsCompletionData> _completions = const <InsightsCompletionData>[];

  bool _weeksLoading = false;
  bool _trendsLoading = false;
  bool _completionsLoading = false;
  bool _weeksFailed = false;
  bool _trendsFailed = false;
  bool _completionsFailed = false;
  DateTime? _weeksLoadedAt;
  DateTime? _trendsLoadedAt;
  DateTime? _completionsLoadedAt;

  List<InsightsWeekData> get weeks => _weeks;
  InsightsTrendsData? get trends => _trends;
  List<InsightsCompletionData> get completions => _completions;
  bool get weeksLoading => _weeksLoading;
  bool get trendsLoading => _trendsLoading;
  bool get completionsLoading => _completionsLoading;
  bool get weeksFailed => _weeksFailed;
  bool get trendsFailed => _trendsFailed;
  bool get completionsFailed => _completionsFailed;
  bool get hasUser => _userId != null;

  /// 切换账号时清空，避免把上一个用户的统计展示出来。
  void bindUser(String? userId) {
    if (_userId == userId) return;
    _userId = userId;
    _weeks = const <InsightsWeekData>[];
    _trends = null;
    _completions = const <InsightsCompletionData>[];
    _weeksLoadedAt = null;
    _trendsLoadedAt = null;
    _completionsLoadedAt = null;
    _weeksFailed = false;
    _trendsFailed = false;
    _completionsFailed = false;
    notifyListeners();
  }

  bool _fresh(DateTime? loadedAt) =>
      loadedAt != null && DateTime.now().difference(loadedAt) < _freshFor;

  Future<void> ensureWeeks({bool force = false}) async {
    if (_userId == null || _weeksLoading) return;
    if (!force && _weeks.isNotEmpty && _fresh(_weeksLoadedAt)) return;
    await refreshWeeks();
  }

  Future<void> refreshWeeks() async {
    if (_userId == null || _weeksLoading) return;
    _weeksLoading = true;
    _weeksFailed = false;
    notifyListeners();
    try {
      _weeks = await api.weeks();
      _weeksLoadedAt = DateTime.now();
    } catch (_) {
      _weeksFailed = true;
    } finally {
      _weeksLoading = false;
      notifyListeners();
    }
  }

  Future<void> ensureTrends({bool force = false}) async {
    if (_userId == null || _trendsLoading) return;
    if (!force && _trends != null && _fresh(_trendsLoadedAt)) return;
    await refreshTrends();
  }

  Future<void> refreshTrends() async {
    if (_userId == null || _trendsLoading) return;
    _trendsLoading = true;
    _trendsFailed = false;
    notifyListeners();
    try {
      _trends = await api.trends();
      _trendsLoadedAt = DateTime.now();
    } catch (_) {
      _trendsFailed = true;
    } finally {
      _trendsLoading = false;
      notifyListeners();
    }
  }

  Future<void> ensureCompletions({bool force = false}) async {
    if (_userId == null || _completionsLoading) return;
    if (_completions.isNotEmpty && _fresh(_completionsLoadedAt)) return;
    await refreshCompletions();
  }

  Future<void> refreshCompletions() async {
    if (_userId == null || _completionsLoading) return;
    _completionsLoading = true;
    _completionsFailed = false;
    notifyListeners();
    try {
      _completions = await api.completions();
      _completionsLoadedAt = DateTime.now();
    } catch (_) {
      _completionsFailed = true;
    } finally {
      _completionsLoading = false;
      notifyListeners();
    }
  }
}

class InsightsScope extends InheritedNotifier<InsightsStore> {
  const InsightsScope({
    super.key,
    required InsightsStore store,
    required super.child,
  }) : super(notifier: store);

  static InsightsStore of(BuildContext context) {
    final InsightsScope? scope = context
        .dependOnInheritedWidgetOfExactType<InsightsScope>();
    assert(scope != null, 'InsightsScope.of() 找不到 InsightsScope');
    return scope!.notifier!;
  }

  static InsightsStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<InsightsScope>()?.notifier;
}
