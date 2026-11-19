import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

/// 通知权限申请，把 permission_handler 收在 core 层，UI 只关心结果。
///
/// A11 Notifications permission 的「开启通知」调用这里：
/// - 已授权（含 iOS 的 limited）→ true
/// - 拒绝 / 永久拒绝 → false，不阻断引导流程
/// - 原生通道不可用（例如 widget test 里没有插件实现）→ false
///
/// permission_handler 13 只声明了 Android / iOS / Web / Windows，没有 macOS 实现；
/// 桌面端改走 flutter_local_notifications 的 macOS（Darwin）通道。
class NotificationPermission {
  const NotificationPermission();

  static bool get _isMacOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  /// 只读状态：null = 原生通道不可用，无法判断（测试环境）。
  Future<bool?> status() async {
    if (_isMacOS) return _macStatus();
    try {
      final PermissionStatus status = await Permission.notification.status;
      return status.isGranted || status.isLimited;
    } on Exception {
      return null;
    }
  }

  Future<bool> request() async {
    if (_isMacOS) return _macRequest();
    try {
      final PermissionStatus status = await Permission.notification.request();
      return status.isGranted || status.isLimited;
    } on Exception {
      return false;
    }
  }

  MacOSFlutterLocalNotificationsPlugin? get _macPlugin =>
      FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >();

  Future<bool?> _macStatus() async {
    try {
      final NotificationsEnabledOptions? options = await _macPlugin
          ?.checkPermissions();
      return options?.isEnabled ?? false;
    } on Exception {
      return null;
    }
  }

  Future<bool> _macRequest() async {
    try {
      final bool? granted = await _macPlugin?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    } on Exception {
      return false;
    }
  }
}
