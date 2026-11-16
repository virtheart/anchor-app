import 'package:flutter/material.dart';

import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/setup/setup_page.dart';

/// 认证成功后的统一分流：未完成引导进 Setup，已完成直达主页面。
///
/// 每次登录 / 恢复会话都必须经过这里，避免某个入口绕过引导门禁。
abstract final class AuthFlow {
  static Future<void> openAfterAuth(
    BuildContext context,
    AuthRepository auth,
  ) => Navigator.of(context).pushAndRemoveUntil<void>(
    MaterialPageRoute<void>(
      builder: (_) =>
          auth.needsOnboarding ? SetupPage(auth: auth) : const HomePage(),
    ),
    (Route<dynamic> route) => false,
  );
}
