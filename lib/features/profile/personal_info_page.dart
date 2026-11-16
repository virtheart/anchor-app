import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

/// 个人信息：演示账号的只读资料。
///
/// 头像 / 昵称沿用 L01 的演示数据，等接入账号服务后再开放编辑。
class PersonalInfoPage extends StatelessWidget {
  const PersonalInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSettings settings = AppSettingsScope.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    return SettingsPageScaffold(
      title: s.personalInfo,
      children: <Widget>[
        SizedBox(
          height: 124,
          child: Column(
            children: <Widget>[
              ClipOval(
                child: Image.asset(
                  'assets/images/profile_avatar.png',
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                s.profileName,
                style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
              ),
            ],
          ),
        ),
        SettingsSection(
          label: '',
          showLabel: false,
          rows: <Widget>[
            SettingsRow(
              icon: Icons.badge_outlined,
              title: s.personalName,
              value: s.profileName,
            ),
            SettingsRow(
              icon: Icons.alternate_email,
              title: s.personalEmail,
              value: s.profileEmailAddress,
            ),
            SettingsRow(
              icon: Icons.phone_iphone,
              title: s.securityPhone,
              value: s.maskPhone(settings.securityPhone),
            ),
            SettingsRow(
              icon: Icons.event_outlined,
              title: s.personalSignUp,
              value: s.personalSignUpValue,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            s.personalInfoNote,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textTertiary,
            ),
          ),
        ),
      ],
    );
  }
}
