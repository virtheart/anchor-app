import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/features/profile/appearance_page.dart';
import 'package:anchor_app/features/profile/integrations_page.dart';
import 'package:anchor_app/features/profile/notifications_page.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/features/setup/widgets/time_picker_sheet.dart';

/// L02 Settings（node 2031:6642 / 2044:14345）。
///
/// 三个分组：GENERAL / PLANNING / APP。GENERAL 是单选值（选项抽屉）、
/// PLANNING 是时间值（复用 A09 的 TimePickerSheet），APP 三行分别进
/// L03 Appearance / L04 Notifications / L05 Integrations。
/// 所有值都读写 [AppSettings]，返回 L01 后横幅 / 数量不会失真。
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  static const Key appearanceRowKey = Key('settings_appearance_row');
  static const Key notificationsRowKey = Key('settings_notifications_row');
  static const Key integrationsRowKey = Key('settings_integrations_row');
  static const Key languageRowKey = Key('settings_language_row');

  Future<void> _pick(
    BuildContext context, {
    required String title,
    required List<String> optionKeys,
    required String selectedKey,
    required ValueChanged<String> onPicked,
  }) async {
    final String? picked = await SettingsOptionSheet.show(
      context,
      title: title,
      optionKeys: optionKeys,
      selectedKey: selectedKey,
    );
    if (picked != null) onPicked(picked);
  }

  Future<void> _pickTime(
    BuildContext context, {
    required String title,
    required TimeOfDay value,
    required ValueChanged<TimeOfDay> onPicked,
  }) async {
    final AppStrings s = AppStrings.of(context);
    final TimeOfDay? picked = await TimePickerSheet.show(
      context,
      title: title,
      value: value,
      strings: s,
    );
    if (picked != null) onPicked(picked);
  }

  /// 工作时间是「开始 → 结束」两次滚轮；中途取消则不改原值。
  Future<void> _pickWorkHours(
    BuildContext context,
    AppSettings settings,
  ) async {
    final AppStrings s = AppStrings.of(context);
    final TimeOfDay? start = await TimePickerSheet.show(
      context,
      title: s.workHoursStartTitle,
      value: settings.workStart,
      strings: s,
    );
    if (start == null || !context.mounted) return;
    final TimeOfDay? end = await TimePickerSheet.show(
      context,
      title: s.workHoursEndTitle,
      value: settings.workEnd,
      strings: s,
    );
    if (end == null || !context.mounted) return;
    settings.setWorkHours(start, end);
  }

  Future<void> _open(BuildContext context, Widget page) =>
      Navigator.of(context)
          .push<void>(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSettings settings = AppSettingsScope.of(context);
    final String workHours =
        '${s.timeShort(settings.workStart)} - ${s.timeShort(settings.workEnd)}';

    return SettingsPageScaffold(
      title: s.settingsTitle,
      children: <Widget>[
        SettingsSection(
          label: s.settingsGeneral,
          rows: <Widget>[
            SettingsRow(
              icon: Icons.calendar_today_outlined,
              title: s.settingStartOfWeek,
              value: s.optionLabel(settings.startOfWeek),
              showChevron: true,
              onTap: () => _pick(
                context,
                title: s.settingStartOfWeek,
                optionKeys: s.weekDayKeys,
                selectedKey: settings.startOfWeek,
                onPicked: settings.setStartOfWeek,
              ),
            ),
            SettingsRow(
              icon: Icons.inbox_outlined,
              title: s.settingNewTasksGoTo,
              value: s.optionLabel(settings.newTaskDestination),
              showChevron: true,
              onTap: () => _pick(
                context,
                title: s.settingNewTasksGoTo,
                optionKeys: s.taskDestinationKeys,
                selectedKey: settings.newTaskDestination,
                onPicked: settings.setNewTaskDestination,
              ),
            ),
            SettingsRow(
              icon: Icons.public,
              title: s.settingTimeZone,
              value: s.optionLabel(settings.timeZone),
              showChevron: true,
              onTap: () => _pick(
                context,
                title: s.settingTimeZone,
                optionKeys: s.timeZoneKeys,
                selectedKey: settings.timeZone,
                onPicked: settings.setTimeZone,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SettingsSection(
          label: s.settingsPlanning,
          rows: <Widget>[
            SettingsRow(
              icon: Icons.wb_sunny_outlined,
              title: s.settingMorningBrief,
              value: s.time(settings.morningBriefTime),
              showChevron: true,
              onTap: () => _pickTime(
                context,
                title: s.settingMorningBrief,
                value: settings.morningBriefTime,
                onPicked: settings.setMorningBriefTime,
              ),
            ),
            SettingsRow(
              icon: Icons.bedtime_outlined,
              title: s.settingEveningReview,
              value: s.time(settings.eveningReviewTime),
              showChevron: true,
              onTap: () => _pickTime(
                context,
                title: s.settingEveningReview,
                value: settings.eveningReviewTime,
                onPicked: settings.setEveningReviewTime,
              ),
            ),
            SettingsRow(
              icon: Icons.work_outline,
              title: s.settingWorkHours,
              value: workHours,
              showChevron: true,
              onTap: () => _pickWorkHours(context, settings),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SettingsSection(
          label: s.settingsApp,
          rows: <Widget>[
            // 语言放在 APP 分组最前：切换后整页文案会立刻变，和 iOS 把
            // 语言放在 App 自己的设置里一致。
            SettingsRow(
              key: languageRowKey,
              icon: Icons.translate,
              title: s.settingLanguage,
              value: s.optionLabel(settings.language.labelKey),
              showChevron: true,
              onTap: () async {
                final String? picked = await SettingsLanguageSheet.show(
                  context,
                  selectedKey: settings.language.name,
                );
                if (picked == null || !context.mounted) return;
                settings.setLanguage(
                  AppLanguage.values.firstWhere(
                    (AppLanguage value) => value.name == picked,
                    orElse: () => AppLanguage.system,
                  ),
                );
              },
            ),
            SettingsRow(
              key: appearanceRowKey,
              icon: Icons.palette_outlined,
              title: s.settingAppearance,
              value: s.themeValueLabel(settings.theme.labelKey),
              showChevron: true,
              onTap: () => _open(context, const AppearancePage()),
            ),
            SettingsRow(
              key: notificationsRowKey,
              icon: Icons.notifications_none,
              title: s.settingNotifications,
              showChevron: true,
              onTap: () => _open(context, const NotificationsPage()),
            ),
            SettingsRow(
              key: integrationsRowKey,
              icon: Icons.layers_outlined,
              title: s.settingIntegrations,
              value: s.integrationCount(settings.connectedCount),
              showChevron: true,
              onTap: () => _open(context, const IntegrationsPage()),
            ),
          ],
        ),
      ],
    );
  }
}
