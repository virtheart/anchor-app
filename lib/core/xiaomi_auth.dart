import 'dart:math';

import 'package:flutter/services.dart';

enum XiaomiAuthFailure { unsupported, cancelled, failed }

class XiaomiAuthException implements Exception {
  const XiaomiAuthException(this.failure, [this.detail]);

  final XiaomiAuthFailure failure;
  final String? detail;

  @override
  String toString() => 'XiaomiAuthException($failure, $detail)';
}

abstract interface class XiaomiAuthorizer {
  Future<String> authorize();
}

class XiaomiSdkAuthorizer implements XiaomiAuthorizer {
  XiaomiSdkAuthorizer({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'anchor_app/xiaomi_account';

  final MethodChannel _channel;
  final Random _random = Random.secure();

  @override
  Future<String> authorize() async {
    final String state = _randomToken();
    final String nonce = _randomToken();
    final Map<dynamic, dynamic> result;
    try {
      result =
          await _channel.invokeMethod<Map<dynamic, dynamic>>(
            'login',
            <String, String>{'state': state, 'nonce': nonce},
          ) ??
          <dynamic, dynamic>{};
    } on PlatformException catch (error) {
      final XiaomiAuthFailure failure = switch (error.code) {
        'cancelled' => XiaomiAuthFailure.cancelled,
        'unsupported' => XiaomiAuthFailure.unsupported,
        _ => XiaomiAuthFailure.failed,
      };
      throw XiaomiAuthException(failure, _exceptionDetail(error));
    } on MissingPluginException {
      throw const XiaomiAuthException(XiaomiAuthFailure.unsupported);
    } on Exception catch (error) {
      throw XiaomiAuthException(XiaomiAuthFailure.failed, error.toString());
    }

    if (result['state'] != state || result['nonce'] != nonce) {
      throw const XiaomiAuthException(XiaomiAuthFailure.failed, '小米登录回调校验失败');
    }
    final Object? authCode = result['auth_code'];
    if (authCode is! String || authCode.isEmpty) {
      throw const XiaomiAuthException(XiaomiAuthFailure.failed, '小米账号未返回授权码');
    }
    return authCode;
  }

  String _randomToken() => List<String>.generate(
    16,
    (_) => _random.nextInt(16).toRadixString(16),
  ).join();

  String? _exceptionDetail(PlatformException error) {
    final List<String> parts = <String>[];
    final String? message = error.message;
    if (message != null && message.isNotEmpty) parts.add(message);
    final Object? details = error.details;
    if (details is Map) {
      final Object? sdkCode = details['sdk_code'];
      final Object? subErrorCode = details['sub_error_code'];
      final Object? sdkMessage = details['sdk_message'];
      if (sdkCode != null) parts.add('code=$sdkCode');
      if (subErrorCode != null) parts.add('subCode=$subErrorCode');
      if (sdkMessage is String && sdkMessage.isNotEmpty) {
        parts.add(sdkMessage);
      }
    }
    return parts.isEmpty ? null : parts.join('；');
  }
}
