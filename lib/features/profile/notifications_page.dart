import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/notification_permission.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

/// L04 Notification settings（node 2031:6851 / 2044:14513）。
///
/// 七颗开关的默认值逐项照稿：Task reminders / Morning brief / Mentions /
/// Assigned to me / Quiet hours 为开，Evening review / Comments 为关。
/// Task reminders 是真实闭环：开启时先申请系统通知权限，再同步到服务端
/// （调度器据此生成通知）与 AppSettings（决定本地系统通知是否排期）。
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  Future<void> _toggleTaskReminders(
    BuildContext context,
    AppSettings settings,
    AppStrings s,
    bool value,
  ) async {
    final AuthRepository? auth = AuthScope.maybeOf(context);
    if (!value) {
      settings.setTaskReminders(false);
      await _pushServerChoice(context, auth, false, s);
      return;
    }

    final bool granted = await const NotificationPermission().request();
    if (!context.mounted) return;
    if (!granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.notifPermissionDenied),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    settings.setTaskReminders(true);
    await _pushServerChoice(context, auth, true, s);
  }

  /// 本地切换先落 UI；服务端写失败只提示，不回滚本地开关 —— 下次进入
  /// L04 用户还能再试，服务端也有独立的开关状态。
  Future<void> _pushServerChoice(
    BuildContext context,
    AuthRepository? auth,
    bool enabled,
    AppStrings s,
  ) async {
    if (auth == null || auth.user == null) return;
    try {
      await auth.setTaskRemindersEnabled(enabled);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.syncErrorTitle),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSettings settings = AppSettingsScope.of(context);

    return SettingsPageScaffold(
      title: s.settingNotifications,
      children: <Widget>[
        SettingsSection(
          label: s.notificationsReminders,
          rows: <Widget>[
            SettingsRow(
              icon: Icons.alarm_outlined,
              title: s.notifTaskReminders,
              subtitle: s.notifTaskRemindersSub,
              height: 62,
              trailing: AnchorSwitch(
                label: s.notifTaskReminders,
                value: settings.taskReminders,
                onChanged: (bool value) =>
                    _toggleTaskReminders(context, settings, s, value),
              ),
            ),
            SettingsRow(
              icon: Icons.wb_sunny_outlined,
              title: s.settingMorningBrief,
              subtitle: s.notifMorningBriefSub(settings.morningBriefTime),
              height: 62,
              trailing: AnchorSwitch(
                label: s.settingMorningBrief,
                value: settings.morningBrief,
                onChanged: settings.setMorningBrief,
              ),
            ),
            SettingsRow(
              icon: Icons.bedtime_outlined,
              title: s.settingEveningReview,
              subtitle: s.time(settings.eveningReviewTime),
              height: 58,
              trailing: AnchorSwitch(
                label: s.settingEveningReview,
                value: settings.eveningReview,
                onChanged: settings.setEveningReview,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SettingsSection(
          label: s.notificationsPeople,
          rows: <Widget>[
            SettingsRow(
              icon: Icons.alternate_email,
              title: s.notifMentions,
              trailing: AnchorSwitch(
                label: s.notifMentions,
                value: settings.mentions,
                onChanged: settings.setMentions,
              ),
            ),
            SettingsRow(
              icon: Icons.person_outline,
              title: s.notifAssignedToMe,
              trailing: AnchorSwitch(
                label: s.notifAssignedToMe,
                value: settings.assignedToMe,
                onChanged: settings.setAssignedToMe,
              ),
            ),
            SettingsRow(
              icon: Icons.chat_bubble_outline,
              title: s.notifComments,
              trailing: AnchorSwitch(
                label: s.notifComments,
                value: settings.comments,
                onChanged: settings.setComments,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SettingsSection(
          label: s.notificationsQuiet,
          rows: <Widget>[
            SettingsRow(
              icon: Icons.notifications_off_outlined,
              title: s.notifQuietHours,
              subtitle: s.notifQuietHoursRange,
              height: 62,
              trailing: AnchorSwitch(
                label: s.notifQuietHours,
                value: settings.quietHours,
                onChanged: settings.setQuietHours,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
