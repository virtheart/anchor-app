import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:anchor_app/core/auth_api.dart';

/// Welcome 上的第三方登录入口。按机型决定首个入口，其余按后台开关过滤。
///
/// 只有后台配置了凭证并启用的渠道才会展示；Apple 由系统能力决定，不走后台开关。
/// 微信、支付宝和抖音还要求本机已安装对应 App。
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
    int? androidSdkInt,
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
      if (androidSdkInt != null && androidSdkInt < 30) return fallback;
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
    int? androidSdkInt;
    if (Platform.isAndroid) {
      try {
        final AndroidDeviceInfo info = await DeviceInfoPlugin().androidInfo;
        vendor = '${info.manufacturer} ${info.brand}';
        androidSdkInt = info.version.sdkInt;
      } on Exception {
        // 插件不可用或系统不返回，走通用兜底，不阻断登录。
      }
    }
    return pick(isApple: false, vendor: vendor, androidSdkInt: androidSdkInt);
  }

  static const Map<LoginProvider, String> _appSchemes = <LoginProvider, String>{
    LoginProvider.wechat: 'weixin',
    LoginProvider.alipay: 'alipays',
    LoginProvider.douyin: 'douyinopensdk',
  };

  static const Map<LoginProvider, List<String>> _androidPackages =
      <LoginProvider, List<String>>{
        LoginProvider.wechat: <String>['com.tencent.mm'],
        LoginProvider.alipay: <String>['com.eg.android.AlipayGphone'],
        LoginProvider.douyin: <String>[
          'com.ss.android.ugc.aweme',
          'com.ss.android.ugc.aweme.lite',
        ],
      };

  static const MethodChannel _installedAppsChannel = MethodChannel(
    'anchor_app/installed_apps',
  );

  /// 并行探测依赖外部 App 的登录渠道；查询失败或超时都按未安装处理。
  static Future<Set<LoginProvider>> installed({
    Future<bool> Function(LoginProvider provider)? isInstalled,
  }) async {
    Future<bool> check(LoginProvider provider) async {
      try {
        if (isInstalled != null) return await isInstalled(provider);
        if (defaultTargetPlatform == TargetPlatform.android) {
          return await _installedAppsChannel
                  .invokeMethod<bool>('isInstalled', <String, Object>{
                    'packages': _androidPackages[provider]!,
                  })
                  .timeout(const Duration(seconds: 2)) ??
              false;
        }
        return await canLaunchUrl(Uri.parse('${_appSchemes[provider]}://'))
            .timeout(const Duration(seconds: 2));
      } on Exception {
        return false;
      }
    }

    final List<bool> results = await Future.wait<bool>(
      _appSchemes.keys.map(check),
    );
    return <LoginProvider>{
      for (int i = 0; i < results.length; i++)
        if (results[i]) _appSchemes.keys.elementAt(i),
    };
  }

  /// 最终展示列表：后台开关未知时保留机型候选，但外部 App 安装过滤始终生效。
  static List<LoginProvider> visible(
    List<LoginProvider> logins,
    OAuthProviderAvailability? availability,
    Set<LoginProvider> installedApps,
  ) {
    final List<LoginProvider> enabledLogins = availability == null
        ? logins
        : enabled(logins, availability);
    return enabledLogins
        .where(
          (LoginProvider provider) =>
              !_appSchemes.containsKey(provider) ||
              installedApps.contains(provider),
        )
        .toList(growable: false);
  }

  /// 按后台开关过滤机型候选；开关只隐藏入口，不会把小米登录加到非小米设备。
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
