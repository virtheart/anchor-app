import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';

const MethodChannel _deviceChannel = MethodChannel('anchor_app/device');

/// 登录设备列表里展示的机型名；拿不到插件信息时退回系统名。
Future<String?> currentDeviceLabel() async {
  try {
    if (Platform.isAndroid) {
      final AndroidDeviceInfo info = await DeviceInfoPlugin().androidInfo;
      return androidDeviceLabel(
        manufacturer: info.manufacturer,
        model: info.model,
        marketName: await _androidMarketName(),
      );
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

/// Android 优先用 `ro.product.marketname`（如「Xiaomi 15 Ultra」），
/// 没有时退回「厂商 + 机型代码」，服务端仍会查表兜底。
String androidDeviceLabel({
  required String manufacturer,
  required String model,
  String? marketName,
}) {
  final String brand = manufacturer.trim();
  final String market = _collapse(marketName ?? '');
  if (market.isNotEmpty) {
    if (brand.isEmpty || market.toLowerCase().startsWith(brand.toLowerCase())) {
      return market;
    }
    return '$brand $market';
  }
  final String name = '$brand ${model.trim()}'.trim();
  return name.isEmpty ? 'Android' : name;
}

String _collapse(String value) => value.replaceAll(RegExp(r'\s+'), ' ').trim();

Future<String?> _androidMarketName() async {
  const List<String> keys = <String>[
    'ro.product.marketname',
    'ro.product.odm.marketname',
    'ro.product.vendor.marketname',
  ];
  for (final String key in keys) {
    try {
      final String? value =
          await _deviceChannel.invokeMethod<String>('marketName', <String, String>{
        'key': key,
      });
      final String name = _collapse(value ?? '');
      if (name.isNotEmpty) {
        return name;
      }
    } on Exception {
      // 通道不可用（旧安装包 / 测试环境）时直接退回代码名。
      return null;
    }
  }
  return null;
}
