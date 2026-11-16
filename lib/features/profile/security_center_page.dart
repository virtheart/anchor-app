import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/features/profile/change_password_page.dart';
import 'package:anchor_app/features/profile/personal_info_page.dart';
import 'package:anchor_app/features/profile/security_phone_page.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

/// 安全中心：个人信息 / 密保手机 / 登录密码。
///
/// 密保手机来自账号绑定，App 内暂不支持换号；账号注销等功能后续再补。
class SecurityCenterPage extends StatelessWidget {
  const SecurityCenterPage({super.key});

  static const Key personalInfoRowKey = Key('security_personal_info');
  static const Key securityPhoneRowKey = Key('security_phone');
  static const Key passwordRowKey = Key('security_password');

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AuthRepository auth = AuthScope.of(context);
    final String phone = auth.phone == null
        ? s.accountNotBound
        : s.maskPhone(auth.phone!);

    return SettingsPageScaffold(
      title: s.securityCenter,
      children: <Widget>[
        SettingsSection(
          label: s.settingsAccount,
          rows: <Widget>[
            SettingsRow(
              key: personalInfoRowKey,
              icon: Icons.person_outline,
              title: s.personalInfo,
              subtitle: s.personalInfoSub,
              height: 62,
              showChevron: true,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const PersonalInfoPage(),
                ),
              ),
            ),
            SettingsRow(
              key: securityPhoneRowKey,
              icon: Icons.phone_iphone,
              title: s.securityPhone,
              subtitle: s.securityPhoneSub,
              value: phone,
              height: 62,
              showChevron: true,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const SecurityPhonePage(),
                ),
              ),
            ),
            SettingsRow(
              key: passwordRowKey,
              icon: Icons.lock_outline,
              title: auth.hasPassword ? s.changePassword : s.setPassword,
              subtitle: s.securityPasswordSub,
              value: auth.hasPassword ? s.passwordSet : s.passwordNotSet,
              height: 62,
              showChevron: true,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => ChangePasswordPage(auth: auth),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            s.securityPhoneNote,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textTertiary,
            ),
          ),
        ),
      ],
    );
  }
}
