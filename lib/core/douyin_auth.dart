import 'dart:async';
import 'dart:math';

import 'package:douyin_login/douyin.dart';
import 'package:douyin_login/model/resp.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum DouyinAuthFailure { notInstalled, cancelled, failed }

class DouyinAuthException implements Exception {
  const DouyinAuthException(this.failure, [this.detail]);

  final DouyinAuthFailure failure;
  final String? detail;

  @override
  String toString() => 'DouyinAuthException($failure, $detail)';
}

abstract interface class DouyinAuthorizer {
  /// 用后台下发的 Client Key 初始化 SDK，唤起抖音并返回一次性的授权码。
  Future<String> authorize(String clientKey);
}

/// 用 Douyin SDK 唤起抖音 App，授权结果从 MethodChannel 回调里取。
class DouyinSdkAuthorizer implements DouyinAuthorizer {
  DouyinSdkAuthorizer({Douyin? douyin}) : _douyin = douyin ?? Douyin();

  static const Duration _timeout = Duration(seconds: 90);

  final Douyin _douyin;
  String? _initializedKey;

  @override
  Future<String> authorize(String clientKey) async {
    await _ensureInitialized(clientKey);

    final String state = _newState();
    final bool verifyState = defaultTargetPlatform == TargetPlatform.android;
    final Completer<DouYinResp> response = Completer<DouYinResp>();
    late final StreamSubscription<DouYinResp> subscription;
    subscription = _douyin.respStream().listen(
      (DouYinResp value) {
        if ((!verifyState || value.state?.toString() == state) &&
            !response.isCompleted) {
          response.complete(value);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!response.isCompleted) response.completeError(error, stackTrace);
      },
    );

    try {
      try {
        await _douyin.authorLogin(scopeKey: 'user_info', state: state);
      } on PlatformException catch (error) {
        throw DouyinAuthException(DouyinAuthFailure.failed, error.message);
      } on Exception {
        throw const DouyinAuthException(DouyinAuthFailure.failed);
      }

      final DouYinResp resp;
      try {
        resp = await response.future.timeout(_timeout);
      } on TimeoutException {
        throw const DouyinAuthException(DouyinAuthFailure.failed);
      } on Exception {
        throw const DouyinAuthException(DouyinAuthFailure.failed);
      }

      final int? code = _asInt(resp.code);
      final String? authCode = resp.authCode?.toString();
      if (code == 0 && authCode != null && authCode.isNotEmpty) return authCode;
      if (code == -2) {
        throw const DouyinAuthException(DouyinAuthFailure.cancelled);
      }
      throw DouyinAuthException(
        DouyinAuthFailure.failed,
        code == null ? null : 'code=$code',
      );
    } finally {
      await subscription.cancel();
    }
  }

  String _newState() {
    final Random random = Random.secure();
    return List<String>.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Future<void> _ensureInitialized(String clientKey) async {
    if (_initializedKey == clientKey) return;
    try {
      await _douyin.registerDouyinApp(apiKey: clientKey);
    } on PlatformException catch (error) {
      throw DouyinAuthException(DouyinAuthFailure.failed, error.message);
    } on Exception {
      throw const DouyinAuthException(DouyinAuthFailure.failed);
    }
    _initializedKey = clientKey;
  }

  int? _asInt(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }
}
