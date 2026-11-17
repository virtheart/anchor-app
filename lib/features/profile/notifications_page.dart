import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/notification_permission.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

/// L04 Notification settings（node 2031:6851 / 2044:14513）。
///
/// 七颗开关的默认值逐项照稿：Task reminders / Morning brief / Mentions /
/// Assigned to me / Quiet hours 为开，Evening review / Comments 为关。
/// Task reminders 同时写 AppSettings（本地系统通知排期）与服务端；
/// Habit reminders / Project activity 是服务端偏好，直接读 profile 回显。
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  Future<bool> _ensurePermission(
    BuildContext context,
    AppStrings s, {
    required bool requesting,
  }) async {
    if (!requesting) return true;
    final bool granted = await const NotificationPermission().request();
    if (!context.mounted) return false;
    if (!granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.notifPermissionDenied),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    return granted;
  }

  Future<void> _toggleTaskReminders(
    BuildContext context,
    AppSettings settings,
    AppStrings s,
    bool value,
  ) async {
    if (!await _ensurePermission(context, s, requesting: value)) return;
    if (!context.mounted) return;
    settings.setTaskReminders(value);
    await _pushPreference(
      context,
      s,
      (AuthRepository auth) =>
          auth.setNotificationPreferences(taskRemindersEnabled: value),
    );
  }

  Future<void> _toggleHabitReminders(
    BuildContext context,
    AppStrings s,
    bool value,
  ) async {
    if (!await _ensurePermission(context, s, requesting: value)) return;
    if (!context.mounted) return;
    await _pushPreference(
      context,
      s,
      (AuthRepository auth) =>
          auth.setNotificationPreferences(habitRemindersEnabled: value),
    );
  }

  Future<void> _pushPreference(
    BuildContext context,
    AppStrings s,
    Future<void> Function(AuthRepository auth) call,
  ) async {
    final AuthRepository? auth = AuthScope.maybeOf(context);
    if (auth == null || auth.user == null) return;
    try {
      await call(auth);
    } on ApiException {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.networkErrorTitle),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSettings settings = AppSettingsScope.of(context);
    final AppProfile? profile = AuthScope.maybeOf(context)?.profile;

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
              icon: Icons.repeat_outlined,
              title: s.notifHabitReminders,
              subtitle: s.notifHabitRemindersSub,
              height: 62,
              trailing: AnchorSwitch(
                label: s.notifHabitReminders,
                value: profile?.habitRemindersEnabled ?? true,
                onChanged: (bool value) =>
                    _toggleHabitReminders(context, s, value),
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
              icon: Icons.groups_outlined,
              title: s.notifProjectActivity,
              subtitle: s.notifProjectActivitySub,
              height: 62,
              trailing: AnchorSwitch(
                label: s.notifProjectActivity,
                value: profile?.projectActivityEnabled ?? true,
                onChanged: (bool value) => _pushPreference(
                  context,
                  s,
                  (AuthRepository auth) => auth.setNotificationPreferences(
                    projectActivityEnabled: value,
                  ),
                ),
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
