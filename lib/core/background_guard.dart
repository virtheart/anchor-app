import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android 后台运行状态：仅用于展示引导，不读取任何权限开关。
class BackgroundStatus {
  const BackgroundStatus({
    required this.manufacturer,
    required this.batteryOptimized,
    required this.autostartKnown,
    this.autostartAllowed,
    this.lockScreenAllowed,
    this.backgroundPopupAllowed,
    this.overlayAllowed,
    this.backgroundRestricted,
  });

  /// 厂商品牌（如 Xiaomi、HUAWEI），用于文案与跳转前提示。
  final String manufacturer;

  /// true = 仍在系统电池优化名单里，后台可能被限制。
  final bool batteryOptimized;

  /// 当前 ROM 是否有已知的「自启动管理」页面。
  final bool autostartKnown;

  /// 自启动开关的真实状态；只有 MIUI / HyperOS 能读取，其余 ROM 为 null。
  final bool? autostartAllowed;

  /// 「锁屏显示」真实状态；只有 MIUI / HyperOS 能读取，其余 ROM 为 null。
  final bool? lockScreenAllowed;

  /// 「后台弹出界面」真实状态；只有 MIUI / HyperOS 能读取，其余 ROM 为 null。
  final bool? backgroundPopupAllowed;

  /// 「显示在其他应用上层」是否已允许；Android 6 以下为 null。
  final bool? overlayAllowed;

  /// AOSP「限制后台运行」是否开启；Android 9 以下或读取失败为 null。
  /// OPPO / vivo 等没有公开自启动状态的 ROM 也能用它读到一项真实限制。
  final bool? backgroundRestricted;

  static BackgroundStatus? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final Object? manufacturer = raw['manufacturer'];
    final Object? batteryOptimized = raw['batteryOptimized'];
    final Object? autostartKnown = raw['autostartKnown'];
    if (manufacturer is! String ||
        batteryOptimized is! bool ||
        autostartKnown is! bool) {
      return null;
    }
    final Object? autostartAllowed = raw['autostartAllowed'];
    final Object? lockScreenAllowed = raw['lockScreenAllowed'];
    final Object? backgroundPopupAllowed = raw['backgroundPopupAllowed'];
    final Object? overlayAllowed = raw['overlayAllowed'];
    final Object? backgroundRestricted = raw['backgroundRestricted'];
    return BackgroundStatus(
      manufacturer: manufacturer,
      batteryOptimized: batteryOptimized,
      autostartKnown: autostartKnown,
      autostartAllowed: autostartAllowed is bool ? autostartAllowed : null,
      lockScreenAllowed: lockScreenAllowed is bool ? lockScreenAllowed : null,
      backgroundPopupAllowed: backgroundPopupAllowed is bool
          ? backgroundPopupAllowed
          : null,
      overlayAllowed: overlayAllowed is bool ? overlayAllowed : null,
      backgroundRestricted: backgroundRestricted is bool
          ? backgroundRestricted
          : null,
    );
  }
}

/// 跳转系统后台设置的原生桥。所有动作都必须由用户点按触发。
///
/// iOS / 测试环境没有实现通道时返回 null / false，调用方据此隐藏引导。
class BackgroundGuard {
  const BackgroundGuard({
    this.channel = const MethodChannel('anchor_app/background'),
  });

  final MethodChannel channel;

  bool get supported =>
      defaultTargetPlatform == TargetPlatform.android && !kIsWeb;

  Future<BackgroundStatus?> status() async {
    if (!supported) return null;
    try {
      return BackgroundStatus.fromMap(
        await channel.invokeMethod<Object?>('status'),
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> openAutostartSettings() => _open('openAutostartSettings');

  Future<bool> openBatterySettings() => _open('openBatterySettings');

  Future<bool> openAppSettings() => _open('openAppSettings');

  Future<bool> openBackgroundSettings() => _open('openBackgroundSettings');

  Future<bool> openBackgroundPopupSettings() =>
      _open('openBackgroundPopupSettings');

  Future<bool> openOverlaySettings() => _open('openOverlaySettings');

  /// Android 14+ 是否允许使用全屏提醒；更早版本与无法判断时返回 null，
  /// 调用方按「允许」处理。
  Future<bool?> fullScreenAllowed() async {
    if (!supported) return null;
    try {
      return await channel.invokeMethod<bool>('fullScreenStatus');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> openFullScreenIntentSettings() =>
      _open('openFullScreenIntentSettings');

  /// Android 12+ 是否允许精确闹钟；更早版本与无法判断时返回 null，
  /// 调用方按「允许」处理。
  Future<bool?> exactAlarmAllowed() async {
    if (!supported) return null;
    try {
      return await channel.invokeMethod<bool>('exactAlarmStatus');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> openExactAlarmSettings() => _open('openExactAlarmSettings');

  Future<bool> _open(String method) async {
    if (!supported) return false;
    try {
      return await channel.invokeMethod<bool>(method) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
