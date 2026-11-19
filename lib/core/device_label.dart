import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

/// 登录设备列表里展示的机型名；拿不到插件信息时退回系统名。
Future<String?> currentDeviceLabel() async {
  try {
    if (Platform.isAndroid) {
      final AndroidDeviceInfo info = await DeviceInfoPlugin().androidInfo;
      final String name = '${info.manufacturer} ${info.model}'.trim();
      return name.isEmpty ? 'Android' : name;
    }
    if (Platform.isIOS) {
      final IosDeviceInfo info = await DeviceInfoPlugin().iosInfo;
      return '${info.model} (iOS ${info.systemVersion})';
    }
    // 桌面端：设备列表里显示机型 + 系统版本，和手机端格式保持一致。
    if (Platform.isMacOS) {
      final MacOsDeviceInfo info = await DeviceInfoPlugin().macOsInfo;
      return '${info.model} (macOS ${info.osRelease})';
    }
    if (Platform.isWindows) {
      final WindowsDeviceInfo info = await DeviceInfoPlugin().windowsInfo;
      return '${info.productName} (Windows ${info.displayVersion})';
    }
  } on Exception {
    // 插件不可用时不影响登录，交给服务端 UA 兜底。
  }
  return Platform.operatingSystem;
}
