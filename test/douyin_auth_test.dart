import 'dart:async';

import 'package:anchor_app/core/douyin_auth.dart';
import 'package:douyin_login/douyin.dart';
import 'package:douyin_login/model/resp.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeDouyin extends Douyin {
  final StreamController<DouYinResp> responses = StreamController.broadcast();
  String? clientKey;
  String? scope;
  String? state;
  Exception? initError;
  Exception? authorizeError;

  @override
  Future<String> registerDouyinApp({required String apiKey}) async {
    clientKey = apiKey;
    if (initError case final Exception error) throw error;
    return 'success';
  }

  @override
  Future<String> authorLogin({required String scopeKey, String? state}) async {
    scope = scopeKey;
    this.state = state;
    if (authorizeError case final Exception error) throw error;
    return 'success';
  }

  @override
  Stream<DouYinResp> respStream() => responses.stream;
}

void main() {
  late _FakeDouyin douyin;
  late DouyinSdkAuthorizer authorizer;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    douyin = _FakeDouyin();
    authorizer = DouyinSdkAuthorizer(douyin: douyin);
  });

  tearDown(() async {
    debugDefaultTargetPlatformOverride = null;
    await douyin.responses.close();
  });

  test('正式授权只请求 user_info，并传随机 state', () async {
    final Future<String> result = authorizer.authorize('client-key');
    await Future<void>.delayed(Duration.zero);

    expect(douyin.clientKey, 'client-key');
    expect(douyin.scope, 'user_info');
    expect(douyin.state, matches(RegExp(r'^[0-9a-f]{32}$')));

    douyin.responses.add(
      DouYinResp(
        code: 0,
        permission: 'user_info',
        authCode: 'auth-code',
        state: douyin.state,
      ),
    );

    expect(await result, 'auth-code');
  });

  test('忽略 state 不匹配的旧回调', () async {
    final Future<String> result = authorizer.authorize('client-key');
    await Future<void>.delayed(Duration.zero);
    bool completed = false;
    unawaited(result.then((_) => completed = true));

    douyin.responses.add(
      const DouYinResp(
        code: 0,
        permission: 'user_info',
        authCode: 'stale-code',
        state: 'stale-state',
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(completed, isFalse);

    douyin.responses.add(
      DouYinResp(
        code: 0,
        permission: 'user_info',
        authCode: 'current-code',
        state: douyin.state,
      ),
    );
    expect(await result, 'current-code');
  });

  test('当前请求的取消回调映射为 cancelled', () async {
    final Future<String> result = authorizer.authorize('client-key');
    await Future<void>.delayed(Duration.zero);

    douyin.responses.add(
      DouYinResp(code: -2, permission: '', authCode: null, state: douyin.state),
    );

    await expectLater(
      result,
      throwsA(
        isA<DouyinAuthException>().having(
          (DouyinAuthException error) => error.failure,
          'failure',
          DouyinAuthFailure.cancelled,
        ),
      ),
    );
  });

  test('SDK 初始化失败不会返回成功', () async {
    douyin.initError = PlatformException(code: 'init_failed');

    await expectLater(
      authorizer.authorize('client-key'),
      throwsA(
        isA<DouyinAuthException>().having(
          (DouyinAuthException error) => error.failure,
          'failure',
          DouyinAuthFailure.failed,
        ),
      ),
    );
    expect(douyin.scope, isNull);
  });

  test('授权启动失败不会继续等待回调', () async {
    douyin.authorizeError = PlatformException(code: 'authorization_failed');

    await expectLater(
      authorizer.authorize('client-key'),
      throwsA(
        isA<DouyinAuthException>().having(
          (DouyinAuthException error) => error.failure,
          'failure',
          DouyinAuthFailure.failed,
        ),
      ),
    );
  });

  test('iOS SDK 不支持 state，仍按单次授权回调处理', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final Future<String> result = authorizer.authorize('client-key');
    await Future<void>.delayed(Duration.zero);

    douyin.responses.add(
      const DouYinResp(
        code: 0,
        permission: 'user_info',
        authCode: 'ios-code',
        state: null,
      ),
    );

    expect(await result, 'ios-code');
  });

  test('回调模型保留 state', () {
    const DouYinResp response = DouYinResp(
      code: 0,
      permission: 'user_info',
      authCode: 'auth-code',
      state: 'request-state',
    );

    expect(DouYinResp.fromJson(response.toJson()).state, 'request-state');
  });
}
