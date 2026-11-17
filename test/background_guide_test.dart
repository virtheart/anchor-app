import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/features/today/background_guide.dart';

const MethodChannel _channel = MethodChannel('anchor_app/background');
const MethodChannel _permissionChannel = MethodChannel(
  'flutter.baseflow.com/permissions/methods',
);

Widget _app(AppSettings settings) => AppSettingsScope(
  settings: settings,
  child: const MaterialApp(
    locale: Locale('zh'),
    supportedLocales: <Locale>[Locale('en'), Locale('zh')],
    localizationsDelegates: <LocalizationsDelegate<dynamic>>[
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(body: BackgroundGuideCard()),
  ),
);

void _guideTest(
  String description,
  Future<void> Function(WidgetTester tester) body,
) {
  testWidgets(
    description,
    body,
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppSettings settings;
  final List<String> opened = <String>[];

  void mockChannel({
    bool batteryOptimized = true,
    bool? fullScreenAllowed = false,
    bool? exactAllowed = false,
    String manufacturer = 'Xiaomi',
    bool? autostartAllowed = false,
    bool? lockScreenAllowed = false,
    bool? backgroundPopupAllowed = false,
    bool? backgroundRestricted,
  }) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (MethodCall call) async {
          switch (call.method) {
            case 'status':
              return <String, Object?>{
                'manufacturer': manufacturer,
                'batteryOptimized': batteryOptimized,
                'backgroundRestricted': backgroundRestricted,
                'autostartKnown': true,
                'autostartAllowed': autostartAllowed,
                'lockScreenAllowed': lockScreenAllowed,
                'backgroundPopupAllowed': backgroundPopupAllowed,
                'sdkInt': 34,
              };
            case 'fullScreenStatus':
              return fullScreenAllowed;
            case 'exactAlarmStatus':
              return exactAllowed;
            case 'openAutostartSettings':
            case 'openBatterySettings':
            case 'openAppSettings':
            case 'openBackgroundSettings':
            case 'openBackgroundPopupSettings':
            case 'openFullScreenIntentSettings':
            case 'openExactAlarmSettings':
              opened.add(call.method);
              return true;
            default:
              return null;
          }
        });
  }

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    settings = AppSettings();
    opened.clear();
    mockChannel();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_permissionChannel, (MethodCall call) async {
          if (call.method == 'checkPermissionStatus') return 1;
          if (call.method == 'requestPermissions') return <int, int>{17: 1};
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_permissionChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  _guideTest('有待设置权限时显示橙色入口', (WidgetTester tester) async {
    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('permission_guide_entry')), findsOneWidget);
    expect(find.text('后台提醒权限未设置'), findsOneWidget);
    expect(find.text('点按开启，到点才能全屏提醒你'), findsOneWidget);
  });

  _guideTest('点击入口直接弹出底部面板，不再有折叠状态', (WidgetTester tester) async {
    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('permission_guide_entry')));
    await tester.pumpAndSettle();

    expect(find.text('后台提醒设置'), findsOneWidget);
    expect(
      find.byKey(const Key('background_guide_sheet_autostart')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('background_guide_sheet_full_screen')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('background_guide_sheet_exact_alarm')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('background_guide_sheet_lock_screen')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('background_guide_sheet_bg_popup')),
      findsOneWidget,
    );

    // 只是打开面板，不跳系统页面。
    expect(opened, isEmpty);
  });

  _guideTest('面板里点按才跳转，处理过的项不再提示', (WidgetTester tester) async {
    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('permission_guide_entry')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('background_guide_sheet_autostart')));
    await tester.pumpAndSettle();
    expect(opened, <String>['openAutostartSettings']);
    expect(settings.autostartGuideOpened, isTrue);

    await tester.tap(
      find.byKey(const Key('background_guide_sheet_lock_screen')),
    );
    await tester.pumpAndSettle();
    expect(opened.last, 'openAppSettings');

    await tester.tap(find.byKey(const Key('background_guide_sheet_bg_popup')));
    await tester.pumpAndSettle();
    expect(opened.last, 'openAppSettings');

    await tester.tap(find.byKey(const Key('background_guide_sheet_battery')));
    await tester.pumpAndSettle();
    expect(opened.last, 'openAppSettings');

    await tester.tap(
      find.byKey(const Key('background_guide_sheet_full_screen')),
    );
    await tester.pumpAndSettle();
    expect(opened.last, 'openFullScreenIntentSettings');

    await tester.tap(
      find.byKey(const Key('background_guide_sheet_exact_alarm')),
    );
    await tester.pumpAndSettle();
    expect(opened.last, 'openExactAlarmSettings');
  });

  _guideTest('通知权限在面板内直接申请', (WidgetTester tester) async {
    int permission = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_permissionChannel, (MethodCall call) async {
          if (call.method == 'checkPermissionStatus') return permission;
          if (call.method == 'requestPermissions') {
            permission = 1;
            return <int, int>{17: 1};
          }
          return null;
        });

    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('permission_guide_entry')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('background_guide_sheet_notifications')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const Key('background_guide_sheet_notifications')),
    );
    await tester.pumpAndSettle();

    expect(opened, isEmpty);
    expect(
      find.byKey(const Key('background_guide_sheet_notifications')),
      findsNothing,
    );
  });

  _guideTest('MIUI 读到自启动已允许时不再算未完成', (WidgetTester tester) async {
    mockChannel(
      batteryOptimized: false,
      fullScreenAllowed: true,
      exactAllowed: true,
      autostartAllowed: true,
      lockScreenAllowed: true,
      backgroundPopupAllowed: true,
    );

    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('permission_guide_entry')), findsNothing);
  });

  _guideTest('自启动已允许时面板内该项直接标为完成', (WidgetTester tester) async {
    mockChannel(autostartAllowed: true);

    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('permission_guide_entry')));
    await tester.pumpAndSettle();

    expect(find.text('已允许自启动'), findsOneWidget);
    await tester.tap(find.byKey(const Key('background_guide_sheet_autostart')));
    await tester.pumpAndSettle();
    expect(opened, isEmpty);
  });

  _guideTest('MIUI 锁屏显示与后台弹出已允许后不再算未完成', (WidgetTester tester) async {
    mockChannel(
      batteryOptimized: false,
      fullScreenAllowed: true,
      exactAllowed: true,
      autostartAllowed: true,
      lockScreenAllowed: true,
      backgroundPopupAllowed: true,
    );

    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('permission_guide_entry')), findsNothing);
  });

  _guideTest('MIUI 锁屏显示与后台弹出已允许时面板内标为完成', (WidgetTester tester) async {
    mockChannel(lockScreenAllowed: true, backgroundPopupAllowed: true);

    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('permission_guide_entry')));
    await tester.pumpAndSettle();

    expect(find.text('已允许'), findsNWidgets(2));
    await tester.tap(
      find.byKey(const Key('background_guide_sheet_lock_screen')),
    );
    await tester.pumpAndSettle();
    expect(opened, isEmpty);
  });

  _guideTest('OPPO 引导后台弹出界面并记住已处理', (WidgetTester tester) async {
    mockChannel(
      batteryOptimized: false,
      fullScreenAllowed: true,
      exactAllowed: true,
      manufacturer: 'OPPO',
      autostartAllowed: true,
      lockScreenAllowed: null,
      backgroundPopupAllowed: null,
    );

    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('permission_guide_entry')), findsOneWidget);
    await tester.tap(find.byKey(const Key('permission_guide_entry')));
    await tester.pumpAndSettle();

    final Finder popup = find.byKey(
      const Key('background_guide_sheet_oem_bg_popup'),
    );
    expect(popup, findsOneWidget);
    await tester.tap(popup);
    await tester.pumpAndSettle();

    expect(opened, <String>['openBackgroundPopupSettings']);
    expect(settings.backgroundPopupGuideOpened, isTrue);
    expect(find.text('已允许'), findsOneWidget);
  });

  _guideTest('系统限制后台运行时给出真实提示', (WidgetTester tester) async {
    mockChannel(
      batteryOptimized: false,
      fullScreenAllowed: true,
      exactAllowed: true,
      autostartAllowed: true,
      lockScreenAllowed: true,
      backgroundPopupAllowed: true,
      backgroundRestricted: true,
    );

    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('permission_guide_entry')), findsOneWidget);
    await tester.tap(find.byKey(const Key('permission_guide_entry')));
    await tester.pumpAndSettle();

    final Finder row = find.byKey(
      const Key('background_guide_sheet_background_restricted'),
    );
    expect(row, findsOneWidget);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(opened, <String>['openBackgroundSettings']);
  });

  _guideTest('全部权限就绪后入口消失', (WidgetTester tester) async {
    mockChannel(
      batteryOptimized: false,
      fullScreenAllowed: true,
      exactAllowed: true,
      manufacturer: 'Samsung',
      autostartAllowed: null,
      lockScreenAllowed: null,
      backgroundPopupAllowed: null,
    );
    settings.markAutostartGuideOpened();

    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('permission_guide_entry')), findsNothing);
  });

  _guideTest('原生通道不可用时隐藏', (WidgetTester tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);

    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('permission_guide_entry')), findsNothing);
  });
}
