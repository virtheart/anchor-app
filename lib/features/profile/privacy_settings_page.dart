import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

/// 隐私设置：三颗开关都写进 [AppSettings]，重开 App 保持选择。
///
/// 没有埋点 / 定位能力，开关只表达用户意愿；后续接入 SDK 时以这里为准。
class PrivacySettingsPage extends StatelessWidget {
  const PrivacySettingsPage({super.key});

  static const Key personalizedKey = Key('privacy_personalized');
  static const Key analyticsKey = Key('privacy_analytics');
  static const Key locationKey = Key('privacy_location');

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSettings settings = AppSettingsScope.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    return SettingsPageScaffold(
      title: s.privacySettings,
      children: <Widget>[
        SettingsSection(
          label: '',
          showLabel: false,
          rows: <Widget>[
            SettingsRow(
              key: personalizedKey,
              icon: Icons.auto_awesome_outlined,
              title: s.privacyPersonalized,
              subtitle: s.privacyPersonalizedSub,
              height: 62,
              trailing: AnchorSwitch(
                value: settings.personalizedContent,
                onChanged: settings.setPersonalizedContent,
                label: s.privacyPersonalized,
              ),
            ),
            SettingsRow(
              key: analyticsKey,
              icon: Icons.insights_outlined,
              title: s.privacyAnalytics,
              subtitle: s.privacyAnalyticsSub,
              height: 62,
              trailing: AnchorSwitch(
                value: settings.usageAnalytics,
                onChanged: settings.setUsageAnalytics,
                label: s.privacyAnalytics,
              ),
            ),
            SettingsRow(
              key: locationKey,
              icon: Icons.my_location,
              title: s.privacyLocation,
              subtitle: s.privacyLocationSub,
              height: 62,
              trailing: AnchorSwitch(
                value: settings.locationReminders,
                onChanged: settings.setLocationReminders,
                label: s.privacyLocation,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            s.privacyNote,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textTertiary,
            ),
          ),
        ),
      ],
    );
  }
}
