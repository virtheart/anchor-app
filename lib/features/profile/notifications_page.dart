import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/notification_permission.dart';
import 'package:anchor_app/core/reminder_sound.dart';
import 'package:anchor_app/features/profile/full_screen_setting.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/features/today/background_guide.dart';

/// L04 Notification settings（node 2031:6851 / 2044:14513）。
///
/// 七颗开关的默认值逐项照稿。登录后所有开关都以服务端 profile 为准并即时
/// 写回；本地 AppSettings 只负责系统通知排期与未登录时的预览。免打扰时段
/// 由服务端保存并在两端使用同一套顺延规则。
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

  TimeOfDay _timeOfDay(String raw, TimeOfDay fallback) {
    final List<String> parts = raw.split(':');
    if (parts.length < 2) return fallback;
    final int? hour = int.tryParse(parts[0]);
    final int? minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return fallback;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return fallback;
    return TimeOfDay(hour: hour, minute: minute);
  }

  Future<void> _push(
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

  Future<void> _toggleTaskReminders(
    BuildContext context,
    AppSettings settings,
    AppStrings s,
    bool value,
  ) async {
    if (!await _ensurePermission(context, s, requesting: value)) return;
    if (!context.mounted) return;
    settings.setTaskReminders(value);
    await _push(
      context,
      s,
      (AuthRepository auth) =>
          auth.setNotificationPreferences(taskRemindersEnabled: value),
    );
  }

  String _soundLabel(AppSettings settings, AppStrings s) =>
      s.optionLabel(reminderSoundKey(settings.reminderSoundUri));

  Future<void> _pickSound(
    BuildContext context,
    AppSettings settings,
    AppStrings s,
  ) async {
    final String? key = await SettingsOptionSheet.show(
      context,
      title: s.notifSoundPickerTitle,
      optionKeys: reminderSoundKeys,
      selectedKey: reminderSoundKey(settings.reminderSoundUri),
    );
    if (key == null) return;
    settings.setReminderSound(key);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSettings settings = AppSettingsScope.of(context);
    final AppProfile? profile = AuthScope.maybeOf(context)?.profile;
    final TimeOfDay morningTime = _timeOfDay(
      profile?.morningBriefTime ?? '',
      settings.morningBriefTime,
    );
    final TimeOfDay eveningTime = _timeOfDay(
      profile?.eveningReviewTime ?? '',
      settings.eveningReviewTime,
    );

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
                value: profile?.taskRemindersEnabled ?? settings.taskReminders,
                onChanged: (bool value) =>
                    _toggleTaskReminders(context, settings, s, value),
              ),
            ),
            SettingsRow(
              icon: Icons.bolt_outlined,
              title: s.notifBackgroundReminder,
              subtitle: s.notifBackgroundReminderSub,
              height: 74,
              trailing: AnchorSwitch(
                label: s.notifBackgroundReminder,
                value: settings.backgroundReminderConsent,
                onChanged: (bool value) =>
                    settings.setBackgroundReminderConsent(value),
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
                onChanged: (bool value) => _push(
                  context,
                  s,
                  (AuthRepository auth) => auth.setNotificationPreferences(
                    habitRemindersEnabled: value,
                  ),
                ),
              ),
            ),
            SettingsRow(
              icon: Icons.wb_sunny_outlined,
              title: s.settingMorningBrief,
              subtitle: s.notifMorningBriefSub(morningTime),
              height: 62,
              trailing: AnchorSwitch(
                label: s.settingMorningBrief,
                value: profile?.morningBriefEnabled ?? settings.morningBrief,
                onChanged: (bool value) {
                  settings.setMorningBrief(value);
                  _push(
                    context,
                    s,
                    (AuthRepository auth) => auth.setNotificationPreferences(
                      morningBriefEnabled: value,
                    ),
                  );
                },
              ),
            ),
            SettingsRow(
              icon: Icons.bedtime_outlined,
              title: s.settingEveningReview,
              subtitle: s.time(eveningTime),
              height: 58,
              trailing: AnchorSwitch(
                label: s.settingEveningReview,
                value: profile?.eveningReviewEnabled ?? settings.eveningReview,
                onChanged: (bool value) {
                  settings.setEveningReview(value);
                  _push(
                    context,
                    s,
                    (AuthRepository auth) => auth.setNotificationPreferences(
                      eveningReviewEnabled: value,
                    ),
                  );
                },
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
                value: profile?.mentionsEnabled ?? settings.mentions,
                onChanged: (bool value) {
                  settings.setMentions(value);
                  _push(
                    context,
                    s,
                    (AuthRepository auth) =>
                        auth.setNotificationPreferences(mentionsEnabled: value),
                  );
                },
              ),
            ),
            SettingsRow(
              icon: Icons.person_outline,
              title: s.notifAssignedToMe,
              trailing: AnchorSwitch(
                label: s.notifAssignedToMe,
                value: profile?.assignedToMeEnabled ?? settings.assignedToMe,
                onChanged: (bool value) {
                  settings.setAssignedToMe(value);
                  _push(
                    context,
                    s,
                    (AuthRepository auth) => auth.setNotificationPreferences(
                      assignedToMeEnabled: value,
                    ),
                  );
                },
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
                onChanged: (bool value) => _push(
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
                value: profile?.commentsEnabled ?? settings.comments,
                onChanged: (bool value) {
                  settings.setComments(value);
                  _push(
                    context,
                    s,
                    (AuthRepository auth) =>
                        auth.setNotificationPreferences(commentsEnabled: value),
                  );
                },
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
                value: profile?.quietHoursEnabled ?? settings.quietHours,
                onChanged: (bool value) {
                  settings.setQuietHours(value);
                  _push(
                    context,
                    s,
                    (AuthRepository auth) => auth.setNotificationPreferences(
                      quietHoursEnabled: value,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        if (backgroundGuard.supported) ...<Widget>[
          const SizedBox(height: 10),
          SettingsSection(
            label: s.notificationsSystem,
            rows: <Widget>[
              SettingsRow(
                icon: Icons.battery_saver_outlined,
                title: s.settingsBackgroundRow,
                subtitle: s.settingsBackgroundRowSub,
                height: 62,
                showChevron: true,
                onTap: () => showBackgroundGuideSheet(context),
              ),
              if (reminderToneSupported)
                SettingsRow(
                  key: const Key('notif_sound_row'),
                  icon: Icons.music_note_outlined,
                  title: s.notifSound,
                  subtitle: s.notifSoundSub,
                  height: 62,
                  value: _soundLabel(settings, s),
                  showChevron: true,
                  onTap: () => _pickSound(context, settings, s),
                ),
              const FullScreenReminderSetting(),
            ],
          ),
        ],
      ],
    );
  }
}
