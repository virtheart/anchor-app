import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/media_url.dart';
import 'package:anchor_app/features/auth/email_auth_page.dart';
import 'package:anchor_app/features/auth/password_login_page.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/profile/personal_info_page.dart';
import 'package:anchor_app/features/profile/profile_page.dart';
import 'package:anchor_app/features/today/widgets/today_header.dart';
import 'package:anchor_app/main.dart' as app;

/// M15 真机链路：登录 → 上传头像 → 服务端读回图片 → 个人信息页显示并弹出更换来源。
const String _email = String.fromEnvironment('E2E_EMAIL');
const String _password = String.fromEnvironment('E2E_PASSWORD');

Future<void> _waitFor(
  WidgetTester tester,
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 30),
  required String reason,
}) async {
  final DateTime deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (condition()) return;
  }
  fail('Timed out waiting for $reason');
}

Future<void> _waitForFinder(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) => _waitFor(
  tester,
  () => finder.evaluate().isNotEmpty,
  timeout: timeout,
  reason: finder.describeMatch(Plurality.one),
);

AuthRepository _auth(WidgetTester tester) =>
    AuthScope.of(tester.element(find.byType(HomePage)));

Future<void> _login(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await _waitForFinder(tester, find.byIcon(Icons.mail_outline));
  await tester.tap(find.byIcon(Icons.mail_outline));
  await tester.pumpAndSettle();
  expect(find.byType(EmailAuthPage), findsOneWidget);

  await tester.enterText(find.byKey(EmailStep.inputKey), _email);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(EmailStep.usePasswordKey));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(PasswordLoginPage.passwordInputKey),
    _password,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(PasswordLoginPage.submitKey));
  await _waitForFinder(tester, find.byType(HomePage));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('M15 avatar: upload, serve, display and picker sheet', (
    WidgetTester tester,
  ) async {
    expect(_email, isNotEmpty, reason: 'pass --dart-define=E2E_EMAIL');
    expect(_password, isNotEmpty, reason: 'pass --dart-define=E2E_PASSWORD');

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await app.main();
    await _login(tester);

    final AuthRepository auth = _auth(tester);
    expect(auth.isSignedIn, isTrue);

    final ByteData asset = await rootBundle.load(
      'assets/images/profile_avatar.png',
    );
    final Uint8List bytes = asset.buffer.asUint8List();

    await auth.updateAvatar(bytes: bytes, filename: 'avatar.png');
    final String? url = auth.user?.avatarUrl;
    expect(url, isNotNull);
    expect(url, contains('/api/app/avatars/'));

    final Response<List<int>> served = await Dio().get<List<int>>(
      resolveApiMediaUrl(url!),
      options: Options(responseType: ResponseType.bytes),
    );
    expect(served.statusCode, 200);
    expect(served.headers.value('content-type'), contains('image/png'));
    expect(served.data, isNotNull);
    expect(served.data!.length, bytes.length);

    await _waitForFinder(tester, find.byKey(TodayHeader.avatarKey));
    await tester.tap(find.byKey(TodayHeader.avatarKey));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);

    await tester.tap(find.byKey(ProfilePage.avatarKey));
    await tester.pumpAndSettle();
    expect(find.byType(PersonalInfoPage), findsOneWidget);
    expect(find.byType(CachedNetworkImage), findsWidgets);

    await tester.tap(find.byKey(PersonalInfoPage.avatarKey));
    await tester.pumpAndSettle();
    expect(find.byKey(PersonalInfoPage.galleryKey), findsOneWidget);
    expect(find.byKey(PersonalInfoPage.cameraKey), findsOneWidget);
  });
}
