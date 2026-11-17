import 'package:flutter/material.dart';

import 'package:anchor_app/core/account_api.dart';
import 'package:anchor_app/features/profile/security_contact_page.dart';

/// 密保手机：保留独立页面类（安全中心直接 push），换绑逻辑在
/// [SecurityContactPage] 里，和邮箱共用一套验证码流程。
class SecurityPhonePage extends StatelessWidget {
  const SecurityPhonePage({super.key});

  static const Key currentRowKey = SecurityContactPage.currentRowKey;

  @override
  Widget build(BuildContext context) =>
      const SecurityContactPage(channel: ContactChannel.phone);
}
