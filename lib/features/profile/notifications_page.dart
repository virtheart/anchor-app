import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

/// L04 Notification settings（node 2031:6851 / 2044:14513）。
///
/// 七颗开关的默认值逐项照稿：Task reminders / Morning brief / Mentions /
/// Assigned to me / Quiet hours 为开，Evening review / Comments 为关。
/// 状态写进 [AppSettings]（本地持久化）；目前没有真实推送通道，
/// 所以这里只负责设置本身，不假装在发通知。
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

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
                onChanged: settings.setTaskReminders,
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
