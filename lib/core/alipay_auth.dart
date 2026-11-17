import 'package:flutter/services.dart';
import 'package:tobias/tobias.dart';

enum AlipayAuthFailure { notInstalled, cancelled, failed }

class AlipayAuthException implements Exception {
  const AlipayAuthException(this.failure, [this.detail]);

  final AlipayAuthFailure failure;
  final String? detail;

  @override
  String toString() => 'AlipayAuthException($failure, $detail)';
}

abstract interface class AlipayAuthorizer {
  Future<String> authorize(String authInfo);
}

/// 用 Tobias 唤起支付宝 App，返回一次性的 auth_code。
class TobiasAlipayAuthorizer implements AlipayAuthorizer {
  TobiasAlipayAuthorizer({Tobias? tobias}) : _tobias = tobias ?? Tobias();

  final Tobias _tobias;

  @override
  Future<String> authorize(String authInfo) async {
    bool installed = false;
    try {
      installed = await _tobias.isAliPayInstalled;
    } on Exception {
      // 查不到安装状态时继续尝试唤起，让支付宝 SDK 自己报错。
      installed = true;
    }
    if (!installed) {
      throw const AlipayAuthException(AlipayAuthFailure.notInstalled);
    }

    Map<dynamic, dynamic> result;
    try {
      result = await _tobias.auth(authInfo);
    } on PlatformException catch (error) {
      throw AlipayAuthException(AlipayAuthFailure.failed, error.message);
    } on Exception catch (error) {
      throw AlipayAuthException(AlipayAuthFailure.failed, error.toString());
    }

    final String? status = result['resultStatus']?.toString();
    final String? code = _extractAuthCode(result);
    if (status == '9000' && code != null) {
      return code;
    }
    if (status == '6001') {
      throw const AlipayAuthException(AlipayAuthFailure.cancelled);
    }
    final String? memo = result['memo']?.toString();
    throw AlipayAuthException(
      AlipayAuthFailure.failed,
      memo != null && memo.isNotEmpty ? memo : 'resultStatus=$status',
    );
  }

  String? _extractAuthCode(Map<dynamic, dynamic> result) {
    for (final String key in <String>['auth_code', 'authCode']) {
      final Object? value = result[key];
      if (value is String && value.isNotEmpty) return value;
    }

    final Object? raw = result['result'];
    if (raw is! String || !raw.contains('auth_code=')) return null;
    final int queryStart = raw.indexOf('?');
    final String query = queryStart >= 0 ? raw.substring(queryStart + 1) : raw;
    try {
      final String? code = Uri.splitQueryString(query)['auth_code'];
      return code != null && code.isNotEmpty ? code : null;
    } on FormatException {
      return null;
    }
  }
}
