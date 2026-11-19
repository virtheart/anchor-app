import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// 全局网络可达性。
///
/// 只做一件事：把系统给到的「有没有网络接口」翻译成一个可监听的状态，并在
/// 「离线 → 在线」时递增 [restoreCount]。重连 WebSocket、补拉数据这类动作由
/// 上层订阅这个状态完成，这里不直接碰任何业务。
///
/// 注意 connectivity 只能说明网卡状态，不代表服务器一定连得上（例如连上了
/// 没有出口的 Wi-Fi）。真正判断能不能用仍然以接口是否成功为准，所以这里只是
/// 「大概离线」的提示来源。
class ConnectivityMonitor extends ChangeNotifier {
  ConnectivityMonitor({
    Future<List<ConnectivityResult>> Function()? check,
    Stream<List<ConnectivityResult>> Function()? changes,
    this.settle = const Duration(milliseconds: 250),
  }) : _check = check ?? Connectivity().checkConnectivity,
       _changes = changes ?? (() => Connectivity().onConnectivityChanged);

  final Future<List<ConnectivityResult>> Function() _check;
  final Stream<List<ConnectivityResult>> Function() _changes;

  /// 系统在切换 Wi-Fi / 蜂窝时会连发几条事件，等它稳定一下再翻转状态，
  /// 免得横幅闪一下又消失。
  final Duration settle;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _timer;
  bool _online = true;
  bool _started = false;
  bool _disposed = false;
  int _restoreCount = 0;

  /// 启动时先按在线处理：等首帧检测结果回来再判断，避免冷启动闪一条横幅。
  bool get online => _online;
  bool get offline => !_online;

  /// 每次从离线恢复都 +1；页面可以据此判断是否需要重新拉数据。
  int get restoreCount => _restoreCount;

  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    try {
      final List<ConnectivityResult> results = await _check();
      _apply(results, initial: true);
    } catch (error) {
      debugPrint('connectivity check failed: $error');
    }
    _subscription = _changes().listen(
      _scheduleApply,
      onError: (Object error) =>
          debugPrint('connectivity stream failed: $error'),
    );
  }

  void _scheduleApply(List<ConnectivityResult> results) {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(settle, () => _apply(results));
  }

  void _apply(List<ConnectivityResult> results, {bool initial = false}) {
    if (_disposed) return;
    // 空列表是旧版本插件的「无连接」写法，按离线处理。
    final bool next = results.any(
      (ConnectivityResult item) => item != ConnectivityResult.none,
    );
    if (next == _online) return;
    _online = next;
    if (next && !initial) _restoreCount += 1;
    notifyListeners();
  }

  /// 界面上的「重试」：主动再查一次，用户不用等系统事件。
  Future<void> recheck() async {
    if (_disposed) return;
    try {
      _apply(await _check());
    } catch (error) {
      debugPrint('connectivity recheck failed: $error');
    }
  }

  /// 接口明确报网络错误时可以主动打一下，等下一次系统事件再纠正。
  void markOffline() {
    if (_disposed || !_online) return;
    _online = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    unawaited(_subscription?.cancel());
    _subscription = null;
    super.dispose();
  }
}
