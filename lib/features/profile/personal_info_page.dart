import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

/// 个人信息：当前账号的只读资料。
///
/// 昵称在引导流程中采集；头像暂用品牌占位图，编辑能力后续再开放。
class PersonalInfoPage extends StatelessWidget {
  const PersonalInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AuthRepository auth = AuthScope.of(context);
    final AppUser? user = auth.user;
    final DateTime? createdAt = user?.createdAt;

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
                auth.displayName,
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
              value: auth.displayName,
            ),
            SettingsRow(
              icon: Icons.alternate_email,
              title: s.personalEmail,
              value: auth.email ?? s.accountNotBound,
            ),
            SettingsRow(
              icon: Icons.phone_iphone,
              title: s.securityPhone,
              value: auth.phone == null
                  ? s.accountNotBound
                  : s.maskPhone(auth.phone!),
            ),
            SettingsRow(
              icon: Icons.event_outlined,
              title: s.personalSignUp,
              value: createdAt == null
                  ? s.accountNotBound
                  : s.signedUpDate(createdAt),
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
