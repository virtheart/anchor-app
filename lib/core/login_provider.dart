import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

import 'package:anchor_app/core/auth_api.dart';

/// Welcome 上的第三方登录入口。按机型决定首个入口，其余按后台开关过滤。
///
/// 只有后台配置了凭证并启用的渠道才会展示；Apple 由系统能力决定，不走后台开关。
/// 微信与小米在 SDK 接入前只做占位。
enum LoginProvider { apple, wechat, xiaomi, alipay, douyin }

abstract final class LoginProviders {
  /// 拿不到机型时的兜底：国内覆盖率最高的三个。
  static const List<LoginProvider> fallback = <LoginProvider>[
    LoginProvider.wechat,
    LoginProvider.alipay,
    LoginProvider.douyin,
  ];

  /// 桌面端不接第三方登录：微信、支付宝、抖音、小米都只有移动端 SDK。
  ///
  /// 返回空列表后 Welcome 页会自动隐藏第三方按钮区，只留邮箱登录。
  static const List<LoginProvider> desktop = <LoginProvider>[];

  /// 是否运行在没有第三方登录 SDK 的桌面平台（macOS / Windows / Linux）。
  static bool get isDesktop =>
      debugForceDesktop ??
      (Platform.isMacOS || Platform.isWindows || Platform.isLinux);

  /// 测试用：强制指定「是否桌面端」，避免断言随宿主平台漂移
  /// （测试通常跑在 macOS 上，会被判成桌面端）。
  static bool? debugForceDesktop;

  /// 纯函数：按「是不是苹果」和「厂商 / 品牌字符串」挑入口。
  /// 抽出来是为了能直接写单测，不用真的换设备。
  static List<LoginProvider> pick({
    required bool isApple,
    required String vendor,
  }) {
    if (isApple) {
      return const <LoginProvider>[
        LoginProvider.apple,
        LoginProvider.wechat,
        LoginProvider.alipay,
        LoginProvider.douyin,
      ];
    }
    final String v = vendor.toLowerCase();
    // 小米系的 Redmi / POCO 在 manufacturer 里也报 Xiaomi，brand 才是 Redmi / POCO，
    // 所以两个字段拼起来一起判断。
    if (v.contains('xiaomi') || v.contains('redmi') || v.contains('poco')) {
      return const <LoginProvider>[
        LoginProvider.xiaomi,
        LoginProvider.wechat,
        LoginProvider.alipay,
        LoginProvider.douyin,
      ];
    }
    return fallback;
  }

  /// 读真实机型：苹果 → Apple + 微信 + 支付宝 + 抖音；小米 → 小米 + 微信 + 支付宝 + 抖音；
  /// 桌面端 → 空（只有邮箱登录）。
  static Future<List<LoginProvider>> resolve() async {
    if (isDesktop) return desktop;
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

  /// 按后台开关过滤：后台未启用（或凭证不全）的渠道不展示。
  /// Apple 登录由系统能力决定，没有后台开关，保留原样。
  static List<LoginProvider> enabled(
    List<LoginProvider> logins,
    OAuthProviderAvailability availability,
  ) {
    return logins
        .where((LoginProvider provider) {
          return switch (provider) {
            LoginProvider.apple => true,
            LoginProvider.wechat => availability.wechat,
            LoginProvider.xiaomi => availability.xiaomi,
            LoginProvider.alipay => availability.alipay,
            LoginProvider.douyin => availability.douyin,
          };
        })
        .toList(growable: false);
  }
}
