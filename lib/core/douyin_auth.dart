import 'dart:async';

import 'package:douyin_login/douyin.dart';
import 'package:douyin_login/model/resp.dart';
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

    // 回调在授权页返回后才到，先订阅再唤起，避免抢跑丢事件。
    final Future<DouYinResp> response = _douyin.respStream().first.timeout(
      _timeout,
    );

    try {
      // 测试应用阶段必须在 scope 中带上 trial.whitelist，否则抖音直接拒绝授权。
      await _douyin.authorLogin(scopeKey: 'trial.whitelist,user_info');
    } on PlatformException catch (error) {
      throw DouyinAuthException(DouyinAuthFailure.failed, error.message);
    } on Exception catch (error) {
      throw DouyinAuthException(DouyinAuthFailure.failed, error.toString());
    }

    final DouYinResp resp;
    try {
      resp = await response;
    } on TimeoutException {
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
  }

  Future<void> _ensureInitialized(String clientKey) async {
    if (_initializedKey == clientKey) return;
    try {
      await _douyin.registerDouyinApp(apiKey: clientKey);
    } on PlatformException catch (error) {
      throw DouyinAuthException(DouyinAuthFailure.failed, error.message);
    } on Exception catch (error) {
      throw DouyinAuthException(DouyinAuthFailure.failed, error.toString());
    }
    _initializedKey = clientKey;
  }

  int? _asInt(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }
}
