import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

/// 密保手机：展示当前账号绑定的手机号（只显示前 3 后 4）。
///
/// 号码来自服务端账号，App 内只读；换号需要重新走验证流程，后续再开放。
class SecurityPhonePage extends StatelessWidget {
  const SecurityPhonePage({super.key});

  static const Key currentRowKey = Key('security_phone_current_row');

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String? phone = AuthScope.of(context).phone;

    return SettingsPageScaffold(
      title: s.securityPhone,
      children: <Widget>[
        SettingsSection(
          label: '',
          showLabel: false,
          rows: <Widget>[
            SettingsRow(
              key: currentRowKey,
              icon: Icons.phone_iphone,
              title: s.securityPhoneCurrent,
              value: phone == null ? s.accountNotBound : s.maskPhone(phone),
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
