import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/features/profile/personal_info_page.dart';
import 'package:anchor_app/features/profile/security_phone_page.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/features/splash/splash_page.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';

/// 安全中心：个人信息 / 密保手机 / 注销账号。
///
/// 国内上架要求账号可注销，注销入口必须能在 App 内触达，所以单独成一页，
/// 不和退出登录混在一起 —— 前者只是清会话，后者是不可恢复的破坏性操作。
class SecurityCenterPage extends StatelessWidget {
  const SecurityCenterPage({super.key});

  static const Key personalInfoRowKey = Key('security_personal_info');
  static const Key securityPhoneRowKey = Key('security_phone');
  static const Key deleteAccountKey = Key('security_delete_account');

  Future<void> _deleteAccount(BuildContext context) async {
    final AppStrings s = AppStrings.of(context);
    final AuthRepository auth = AuthScope.of(context);
    final bool confirmed = await AnchorDialog.show(
      context,
      title: s.deleteAccountConfirmTitle,
      description: s.deleteAccountConfirmDescription,
      primaryLabel: s.deleteAccountPrimary,
      secondaryLabel: s.cancelLabel,
      icon: Icons.person_remove_outlined,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await auth.signOut();
    if (!context.mounted) return;
    await Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => SplashPage(auth: auth)),
      (Route<void> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSettings settings = AppSettingsScope.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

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
              value: s.maskPhone(settings.securityPhone),
              height: 62,
              showChevron: true,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const SecurityPhonePage(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Semantics(
          button: true,
          label: s.deleteAccount,
          excludeSemantics: true,
          child: GestureDetector(
            key: deleteAccountKey,
            behavior: HitTestBehavior.opaque,
            onTap: () => _deleteAccount(context),
            child: SizedBox(
              height: 44,
              child: Center(
                child: Text(
                  s.deleteAccount,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textDanger,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
