import 'package:flutter/widgets.dart';

import 'package:anchor_app/core/sharing_store.dart';

/// 与 TaskStoreScope / HabitStoreScope 同一模式：App 顶层持有一份，
/// 项目页、成员页、分配抽屉共用。
class SharingScope extends InheritedNotifier<SharingStore> {
  const SharingScope({
    super.key,
    required SharingStore store,
    required super.child,
  }) : super(notifier: store);

  static SharingStore of(BuildContext context) {
    final SharingScope? scope = context
        .dependOnInheritedWidgetOfExactType<SharingScope>();
    assert(scope != null, 'SharingScope.of() 找不到 SharingScope');
    return scope!.notifier!;
  }

  static SharingStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SharingScope>()?.notifier;
}
