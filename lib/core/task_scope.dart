import 'package:flutter/widgets.dart';

import 'package:anchor_app/core/task_store.dart';

class TaskStoreScope extends InheritedNotifier<TaskStore> {
  const TaskStoreScope({
    super.key,
    required TaskStore store,
    required super.child,
  }) : super(notifier: store);

  static TaskStore of(BuildContext context) {
    final TaskStoreScope? scope = context
        .dependOnInheritedWidgetOfExactType<TaskStoreScope>();
    assert(scope != null, 'TaskStoreScope.of() 找不到 TaskStoreScope');
    return scope!.notifier!;
  }

  static TaskStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TaskStoreScope>()?.notifier;

  @override
  bool updateShouldNotify(TaskStoreScope oldWidget) =>
      oldWidget.notifier != notifier || super.updateShouldNotify(oldWidget);
}
