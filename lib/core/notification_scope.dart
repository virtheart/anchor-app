import 'package:flutter/widgets.dart';

import 'package:anchor_app/features/search/search_data.dart';

class NotificationsScope extends InheritedNotifier<NotificationsStore> {
  const NotificationsScope({
    super.key,
    required NotificationsStore store,
    required super.child,
  }) : super(notifier: store);

  static NotificationsStore of(BuildContext context) {
    final NotificationsScope? scope = context
        .dependOnInheritedWidgetOfExactType<NotificationsScope>();
    assert(scope != null, 'NotificationsScope.of() 找不到 NotificationsScope');
    return scope!.notifier!;
  }

  static NotificationsStore? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<NotificationsScope>()
      ?.notifier;
}
