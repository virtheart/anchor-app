import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:fluwx/fluwx.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum WechatAuthFailure { notInstalled, cancelled, failed }

class WechatAuthException implements Exception {
  const WechatAuthException(this.failure, [this.detail]);

  final WechatAuthFailure failure;
  final String? detail;

  @override
  String toString() => 'WechatAuthException($failure, $detail)';
}

abstract interface class WechatAuthorizer {
  /// 用后台下发的 AppID（iOS 还需要 Universal Link）注册 SDK，
  /// 唤起微信授权并返回一次性的 code。
  Future<String> authorize({required String appId, String? universalLink});
}

/// 用微信 OpenSDK（fluwx）唤起微信 App，授权结果从回调流里取。
class FluwxWechatAuthorizer implements WechatAuthorizer {
  FluwxWechatAuthorizer({Fluwx? fluwx}) : _fluwx = fluwx ?? Fluwx();

  /// 用户去微信里点授权、可能还要切账号，给足两分钟。
  static const Duration _timeout = Duration(seconds: 120);

  final Fluwx _fluwx;
  String? _registeredKey;

  @override
  Future<String> authorize({
    required String appId,
    String? universalLink,
  }) async {
    if (appId.isEmpty) {
      throw const WechatAuthException(
        WechatAuthFailure.failed,
        '微信 AppID 未配置',
      );
    }

    final Completer<WeChatAuthResponse> completer =
        Completer<WeChatAuthResponse>();
    final FluwxCancelable subscription = _fluwx.addSubscriber((
      WeChatResponse response,
    ) {
      // 分享、支付等回调也会走这个流，只认授权结果。
      if (response is WeChatAuthResponse && !completer.isCompleted) {
        completer.complete(response);
      }
    });

    final String state = _randomState();
    try {
      // 先注册再唤起：App 被微信拉起冷启动时，回调会在注册时补发，
      // 那时订阅已经在了，能直接拿到 code，不用再跳一次微信。
      await _ensureRegistered(appId: appId, universalLink: universalLink);

      // 安装检测必须放在注册之后：fluwx 的 wxApi 是 registerApi 里创建的，
      // 先查会直接抛 "please config wxapi first"。
      final bool installed = await _isInstalled();
      debugPrint('[wechat] installed=$installed');
      if (!installed) {
        throw const WechatAuthException(WechatAuthFailure.notInstalled);
      }

      if (!completer.isCompleted) {
        final bool launched = await _fluwx.authBy(
          which: NormalAuth(scope: 'snsapi_userinfo', state: state),
        );
        debugPrint('[wechat] authBy launched=$launched state=$state');
        if (!launched) {
          throw const WechatAuthException(
            WechatAuthFailure.failed,
            '无法唤起微信授权页',
          );
        }
      }

      final WeChatAuthResponse response;
      try {
        response = await completer.future.timeout(_timeout);
      } on TimeoutException {
        throw const WechatAuthException(WechatAuthFailure.failed);
      }

      final int? code = response.errCode;
      debugPrint('[wechat] response errCode=$code errStr=${response.errStr}');
      if (code == 0) {
        final String? authCode = response.code;
        if (authCode != null && authCode.isNotEmpty) return authCode;
        throw const WechatAuthException(WechatAuthFailure.failed);
      }
      // -2 用户取消，-4 用户拒绝授权，对用户来说是同一件事。
      if (code == -2 || code == -4) {
        throw const WechatAuthException(WechatAuthFailure.cancelled);
      }
      throw WechatAuthException(
        WechatAuthFailure.failed,
        code == null ? response.errStr : 'errCode=$code',
      );
    } on PlatformException catch (error) {
      throw WechatAuthException(WechatAuthFailure.failed, error.message);
    } finally {
      subscription.cancel();
    }
  }

  Future<bool> _isInstalled() async {
    try {
      return await _fluwx.isWeChatInstalled;
    } on PlatformException catch (error) {
      throw WechatAuthException(WechatAuthFailure.failed, error.message);
    }
  }

  /// 同一个 AppID 只注册一次；AppID 改了（后台换应用）要重新注册。
  Future<void> _ensureRegistered({
    required String appId,
    String? universalLink,
  }) async {
    final String? link = (universalLink ?? '').isEmpty ? null : universalLink;
    final String key = '$appId|${link ?? ''}';
    if (_registeredKey == key) return;
    if (Platform.isIOS && link == null) {
      // iOS 上微信 SDK 强制要求 Universal Link，缺了注册会直接失败。
      throw const WechatAuthException(
        WechatAuthFailure.failed,
        'iOS 需要在后台配置 Universal Link',
      );
    }
    try {
      final bool registered = await _fluwx.registerApi(
        appId: appId,
        universalLink: link,
      );
      debugPrint('[wechat] register appId=$appId registered=$registered');
      if (!registered) {
        throw const WechatAuthException(
          WechatAuthFailure.failed,
          '微信 SDK 注册失败',
        );
      }
    } on PlatformException catch (error) {
      throw WechatAuthException(WechatAuthFailure.failed, error.message);
    }
    _registeredKey = key;
  }

  /// 微信要求带 state，回传后可用于校验是否本次请求。
  String _randomState() {
    final Random random = Random.secure();
    return List<String>.generate(
      16,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
  }
}
