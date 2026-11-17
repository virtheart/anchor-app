import 'package:flutter/widgets.dart';

import 'package:anchor_app/features/habits/habits_data.dart';

/// 与 TaskStoreScope / InsightsScope 同一模式：App 顶层持有一份，
/// G01–G05 共用，切 Tab 不重复请求。
class HabitStoreScope extends InheritedNotifier<HabitsStore> {
  const HabitStoreScope({
    super.key,
    required HabitsStore store,
    required super.child,
  }) : super(notifier: store);

  static HabitsStore of(BuildContext context) {
    final HabitStoreScope? scope = context
        .dependOnInheritedWidgetOfExactType<HabitStoreScope>();
    assert(scope != null, 'HabitStoreScope.of() 找不到 HabitStoreScope');
    return scope!.notifier!;
  }

  static HabitsStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HabitStoreScope>()?.notifier;
}
