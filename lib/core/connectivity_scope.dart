import 'package:flutter/widgets.dart';

import 'package:anchor_app/core/connectivity_monitor.dart';

class ConnectivityScope extends InheritedNotifier<ConnectivityMonitor> {
  const ConnectivityScope({
    super.key,
    required ConnectivityMonitor monitor,
    required super.child,
  }) : super(notifier: monitor);

  static ConnectivityMonitor of(BuildContext context) {
    final ConnectivityScope? scope = context
        .dependOnInheritedWidgetOfExactType<ConnectivityScope>();
    assert(scope != null, 'ConnectivityScope.of() 找不到 ConnectivityScope');
    return scope!.notifier!;
  }

  /// 没有包 Scope 的场景（例如独立页面测试）按在线处理。
  static bool offlineOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<ConnectivityScope>()
          ?.notifier
          ?.offline ??
      false;
}
