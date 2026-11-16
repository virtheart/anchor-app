import 'package:anchor_app/core/auth_api.dart';

/// 重置密码弹层把「发给谁」交给全屏的验证码 + 新密码页面。
class PasswordResetTicket {
  const PasswordResetTicket({
    required this.identifier,
    required this.channel,
    required this.target,
  });

  final String identifier;
  final ResetChannel channel;
  final String target;
}
