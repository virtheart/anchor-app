import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

/// Welcome 上的第三方登录入口。按机型决定显示哪两个，顺序即左右顺序。
enum LoginProvider { apple, wechat, xiaomi, alipay }

abstract final class LoginProviders {
  /// 拿不到机型时的兜底：国内覆盖率最高的两个。
  static const List<LoginProvider> fallback = <LoginProvider>[
    LoginProvider.wechat,
    LoginProvider.alipay,
  ];

  /// 纯函数：按「是不是苹果」和「厂商 / 品牌字符串」挑两个入口。
  /// 抽出来是为了能直接写单测，不用真的换设备。
  static List<LoginProvider> pick({
    required bool isApple,
    required String vendor,
  }) {
    if (isApple) {
      return const <LoginProvider>[LoginProvider.apple, LoginProvider.wechat];
    }
    final String v = vendor.toLowerCase();
    // 小米系的 Redmi / POCO 在 manufacturer 里也报 Xiaomi，brand 才是 Redmi / POCO，
    // 所以两个字段拼起来一起判断。
    if (v.contains('xiaomi') || v.contains('redmi') || v.contains('poco')) {
      return const <LoginProvider>[LoginProvider.xiaomi, LoginProvider.wechat];
    }
    return fallback;
  }

  /// 读真实机型：苹果手机 → Apple + 微信；小米手机 → 小米 + 微信；其余 → 微信 + 支付宝。
  static Future<List<LoginProvider>> resolve() async {
    if (Platform.isIOS) return pick(isApple: true, vendor: '');

    String vendor = '';
    if (Platform.isAndroid) {
      try {
        final AndroidDeviceInfo info = await DeviceInfoPlugin().androidInfo;
        vendor = '${info.manufacturer} ${info.brand}';
      } on Exception {
        // 插件不可用或系统不返回，走通用兜底，不阻断登录。
      }
    }
    return pick(isApple: false, vendor: vendor);
  }
}
