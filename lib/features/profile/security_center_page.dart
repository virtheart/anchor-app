import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:anchor_app/core/account_api.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/features/profile/change_password_page.dart';
import 'package:anchor_app/features/profile/delete_account_page.dart';
import 'package:anchor_app/features/profile/linked_accounts_page.dart';
import 'package:anchor_app/features/profile/personal_info_page.dart';
import 'package:anchor_app/features/profile/security_contact_page.dart';
import 'package:anchor_app/features/profile/security_phone_page.dart';
import 'package:anchor_app/features/profile/security_sessions_page.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

/// 安全中心：个人信息 / 密保手机 / 邮箱 / 登录密码 / 登录设备 / 导出与注销。
class SecurityCenterPage extends StatefulWidget {
  const SecurityCenterPage({super.key});

  static const Key personalInfoRowKey = Key('security_personal_info');
  static const Key securityPhoneRowKey = Key('security_phone');
  static const Key securityEmailRowKey = Key('security_email');
  static const Key passwordRowKey = Key('security_password');
  static const Key linkedAccountsRowKey = Key('security_linked_accounts');
  static const Key devicesRowKey = Key('security_devices');
  static const Key exportRowKey = Key('security_export');
  static const Key deleteRowKey = Key('security_delete');

  @override
  State<SecurityCenterPage> createState() => _SecurityCenterPageState();
}

class _SecurityCenterPageState extends State<SecurityCenterPage> {
  bool _exporting = false;

  Future<void> _export(AuthRepository auth, AppStrings s) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final AccountExport export = await auth.exportData();
      final Directory dir = await getTemporaryDirectory();
      final File file = File('${dir.path}/${export.filename}');
      await file.writeAsBytes(export.bytes, flush: true);
      if (!mounted) return;
      final Size size = MediaQuery.sizeOf(context);
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[
            XFile(
              file.path,
              mimeType: 'application/json',
              name: export.filename,
            ),
          ],
          subject: 'HostBox data export',
          sharePositionOrigin: Rect.fromCenter(
            center: Offset(size.width / 2, size.height / 2),
            width: 1,
            height: 1,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.securityExportFailed),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AuthRepository auth = AuthScope.of(context);
    final String phone = auth.phone == null
        ? s.accountNotBound
        : s.maskPhone(auth.phone!);
    final String email = auth.email == null
        ? s.accountNotBound
        : s.maskEmail(auth.email!);

    return SettingsPageScaffold(
      title: s.securityCenter,
      children: <Widget>[
        SettingsSection(
          label: s.settingsAccount,
          rows: <Widget>[
            SettingsRow(
              key: SecurityCenterPage.personalInfoRowKey,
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
              key: SecurityCenterPage.securityPhoneRowKey,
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
              key: SecurityCenterPage.securityEmailRowKey,
              icon: Icons.alternate_email,
              title: s.securityEmail,
              subtitle: s.securityEmailSub,
              value: email,
              height: 62,
              showChevron: true,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      const SecurityContactPage(channel: ContactChannel.email),
                ),
              ),
            ),
            SettingsRow(
              key: SecurityCenterPage.passwordRowKey,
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
            SettingsRow(
              key: SecurityCenterPage.linkedAccountsRowKey,
              icon: Icons.link,
              title: s.linkedAccounts,
              subtitle: s.linkedAccountsSub,
              height: 62,
              showChevron: true,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const LinkedAccountsPage(),
                ),
              ),
            ),
            SettingsRow(
              key: SecurityCenterPage.devicesRowKey,
              icon: Icons.devices_outlined,
              title: s.securityDevices,
              subtitle: s.securityDevicesSub,
              height: 62,
              showChevron: true,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const SecuritySessionsPage(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SettingsSection(
          label: '',
          showLabel: false,
          rows: <Widget>[
            SettingsRow(
              key: SecurityCenterPage.exportRowKey,
              icon: Icons.download_outlined,
              title: s.securityExportData,
              subtitle: s.securityExportDataSub,
              height: 62,
              showChevron: true,
              trailing: _exporting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
              onTap: () => _export(auth, s),
            ),
            SettingsRow(
              key: SecurityCenterPage.deleteRowKey,
              icon: Icons.delete_outline,
              title: s.deleteAccount,
              subtitle: s.securityDeleteSub,
              height: 62,
              showChevron: true,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const DeleteAccountPage(),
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
