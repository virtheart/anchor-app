import 'package:flutter/widgets.dart';

import 'package:anchor_app/core/auth_repository.dart';

/// 把 [AuthRepository] 放到 MaterialApp 之上，深层页面（L02 Settings 的
/// 退出登录）直接取用，不必从 HomePage 一层层往下传。
class AuthScope extends InheritedNotifier<AuthRepository> {
  const AuthScope({
    super.key,
    required AuthRepository auth,
    required super.child,
  }) : super(notifier: auth);

  static AuthRepository? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AuthScope>()?.notifier;

  static AuthRepository of(BuildContext context) {
    final AuthScope? scope = context
        .dependOnInheritedWidgetOfExactType<AuthScope>();
    assert(scope != null, 'AuthScope.of() 找不到 AuthScope');
    return scope!.notifier!;
  }

  @override
  bool updateShouldNotify(AuthScope oldWidget) =>
      oldWidget.notifier != notifier || super.updateShouldNotify(oldWidget);
}
