import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/features/today/background_guide.dart';

const MethodChannel _channel = MethodChannel('anchor_app/background');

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppSettings settings;
  final List<String> opened = <String>[];

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    settings = AppSettings();
    opened.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (MethodCall call) async {
          switch (call.method) {
            case 'status':
              return <String, Object>{
                'manufacturer': 'Xiaomi',
                'batteryOptimized': true,
                'autostartKnown': true,
                'sdkInt': 34,
              };
            case 'openAutostartSettings':
            case 'openBatterySettings':
              opened.add(call.method);
              return true;
            default:
              return null;
          }
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  testWidgets('shows the guide when background limits may exist', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('background_guide_card')), findsOneWidget);
    expect(find.text('让提醒准时到达'), findsOneWidget);
  });

  testWidgets('dismissing the card persists the choice', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('background_guide_later')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('background_guide_card')), findsNothing);
    expect(settings.backgroundGuideDismissed, isTrue);
  });

  testWidgets('sheet opens OEM autostart settings only after a tap', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    expect(opened, isEmpty);
    await tester.tap(find.byKey(const Key('background_guide_action')));
    await tester.pumpAndSettle();
    expect(find.text('允许自启动'), findsOneWidget);

    await tester.tap(find.byKey(const Key('background_guide_autostart')));
    await tester.pumpAndSettle();

    expect(opened, <String>['openAutostartSettings']);
    expect(settings.backgroundGuideDismissed, isFalse);

    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();
    expect(settings.backgroundGuideDismissed, isTrue);
  });

  testWidgets('stays hidden when the native channel is unavailable', (
    WidgetTester tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);

    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('background_guide_card')), findsNothing);
  });
}
