import 'package:permission_handler/permission_handler.dart';

/// 通知权限申请，把 permission_handler 收在 core 层，UI 只关心结果。
///
/// A11 Notifications permission 的「开启通知」调用这里：
/// - 已授权（含 iOS 的 limited）→ true
/// - 拒绝 / 永久拒绝 → false，不阻断引导流程
/// - 原生通道不可用（例如 widget test 里没有插件实现）→ false
class NotificationPermission {
  const NotificationPermission();

  /// 只读状态：null = 原生通道不可用，无法判断（测试环境）。
  Future<bool?> status() async {
    try {
      final PermissionStatus status = await Permission.notification.status;
      return status.isGranted || status.isLimited;
    } on Exception {
      return null;
    }
  }

  Future<bool> request() async {
    try {
      final PermissionStatus status = await Permission.notification.request();
      return status.isGranted || status.isLimited;
    } on Exception {
      return false;
    }
  }
}
