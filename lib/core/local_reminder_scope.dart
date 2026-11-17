import 'package:flutter/widgets.dart';

import 'package:anchor_app/core/local_notifications.dart';

/// 把本地的稍后提醒状态暴露给任务卡 / 详情页，让「10 分钟后提醒」
/// 不只是一个一次性动作，用户随时能看到哪条任务还在等提醒。
class LocalReminderScope extends InheritedNotifier<LocalNotificationService> {
  const LocalReminderScope({
    super.key,
    required LocalNotificationService service,
    required super.child,
  }) : super(notifier: service);

  static LocalNotificationService? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<LocalReminderScope>()
      ?.notifier;
}
