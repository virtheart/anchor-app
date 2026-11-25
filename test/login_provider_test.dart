import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/login_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const OAuthProviderAvailability allEnabled = OAuthProviderAvailability(
    xiaomi: true,
    alipay: true,
    douyin: true,
    wechat: true,
  );
  const List<LoginProvider> allCandidates = <LoginProvider>[
    LoginProvider.apple,
    LoginProvider.wechat,
    LoginProvider.xiaomi,
    LoginProvider.alipay,
    LoginProvider.douyin,
  ];

  test('只探测微信、支付宝和抖音的安装状态', () async {
    final Set<LoginProvider> probed = <LoginProvider>{};

    final Set<LoginProvider> installed = await LoginProviders.installed(
      isInstalled: (LoginProvider provider) async {
        probed.add(provider);
        return provider != LoginProvider.wechat;
      },
    );

    expect(probed, <LoginProvider>{
      LoginProvider.wechat,
      LoginProvider.alipay,
      LoginProvider.douyin,
    });
    expect(installed, <LoginProvider>{
      LoginProvider.alipay,
      LoginProvider.douyin,
    });
  });

  test('非 Android 安装探测使用微信、支付宝和抖音的 URL Scheme', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const MethodChannel channel = MethodChannel(
      'plugins.flutter.io/url_launcher',
    );
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final Set<String> urls = <String>{};
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      expect(call.method, 'canLaunch');
      final String url =
          (call.arguments as Map<Object?, Object?>)['url']! as String;
      urls.add(url);
      return url != 'weixin://';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final Set<LoginProvider> installed = await LoginProviders.installed();

    expect(urls, <String>{'weixin://', 'alipays://', 'douyinopensdk://'});
    expect(installed, <LoginProvider>{
      LoginProvider.alipay,
      LoginProvider.douyin,
    });
  });

  test('Android 安装探测使用微信、支付宝和抖音的包名', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const MethodChannel channel = MethodChannel('anchor_app/installed_apps');
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final Map<String, List<String>> packages = <String, List<String>>{};
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      expect(call.method, 'isInstalled');
      final Map<Object?, Object?> arguments =
          call.arguments as Map<Object?, Object?>;
      final List<String> names = (arguments['packages']! as List<Object?>)
          .cast<String>();
      final bool installed = names.first != 'com.tencent.mm';
      for (final String name in names) {
        packages[name] = <String>[if (installed) name];
      }
      return installed;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final Set<LoginProvider> installed = await LoginProviders.installed();

    expect(packages, <String, List<String>>{
      'com.tencent.mm': <String>[],
      'com.eg.android.AlipayGphone': <String>['com.eg.android.AlipayGphone'],
      'com.ss.android.ugc.aweme': <String>['com.ss.android.ugc.aweme'],
      'com.ss.android.ugc.aweme.lite': <String>[
        'com.ss.android.ugc.aweme.lite',
      ],
    });
    expect(installed, <LoginProvider>{
      LoginProvider.alipay,
      LoginProvider.douyin,
    });
  });

  test('安装状态查询失败按未安装处理', () async {
    final Set<LoginProvider> installed = await LoginProviders.installed(
      isInstalled: (LoginProvider provider) async {
        if (provider == LoginProvider.douyin) {
          throw Exception('query failed');
        }
        return true;
      },
    );

    expect(installed, <LoginProvider>{
      LoginProvider.wechat,
      LoginProvider.alipay,
    });
  });

  test('后台全部启用时只展示已安装的外部 App 登录', () {
    expect(
      LoginProviders.visible(allCandidates, allEnabled, <LoginProvider>{
        LoginProvider.alipay,
      }),
      <LoginProvider>[
        LoginProvider.apple,
        LoginProvider.xiaomi,
        LoginProvider.alipay,
      ],
    );
  });

  test('后台开关未知时仍过滤未安装的外部 App', () {
    expect(
      LoginProviders.visible(allCandidates, null, <LoginProvider>{
        LoginProvider.wechat,
      }),
      <LoginProvider>[
        LoginProvider.apple,
        LoginProvider.wechat,
        LoginProvider.xiaomi,
      ],
    );
  });

  test('已安装但后台未启用时仍不展示', () {
    expect(
      LoginProviders.visible(
        allCandidates,
        const OAuthProviderAvailability(
          xiaomi: false,
          alipay: false,
          douyin: false,
          wechat: false,
        ),
        <LoginProvider>{
          LoginProvider.wechat,
          LoginProvider.alipay,
          LoginProvider.douyin,
        },
      ),
      <LoginProvider>[LoginProvider.apple],
    );
  });
}
