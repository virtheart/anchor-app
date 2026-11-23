import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tobias/tobias.dart';

/// 支付宝 App 支付只在 Android / iOS 上有原生 SDK。
bool get alipayPaySupported =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

enum AlipayPayFailure { notInstalled, cancelled, failed }

class AlipayPayException implements Exception {
  const AlipayPayException(this.failure, [this.detail]);

  final AlipayPayFailure failure;
  final String? detail;

  @override
  String toString() => 'AlipayPayException($failure, $detail)';
}

abstract interface class AlipayPayer {
  /// 用服务端签名好的 orderStr 唤起支付宝收银台；成功时正常返回。
  Future<void> pay(String orderStr);
}

class TobiasAlipayPayer implements AlipayPayer {
  TobiasAlipayPayer({Tobias? tobias, this.sandbox = false})
    : _tobias = tobias ?? Tobias();

  final Tobias _tobias;
  final bool sandbox;

  @override
  Future<void> pay(String orderStr) async {
    bool installed = false;
    try {
      installed = await _tobias.isAliPayInstalled;
    } on Exception {
      // 查不到安装状态时继续尝试唤起，让支付宝 SDK 自己报错。
      installed = true;
    }
    if (!installed) {
      throw const AlipayPayException(AlipayPayFailure.notInstalled);
    }

    Map<dynamic, dynamic> result;
    try {
      result = await _tobias.pay(
        orderStr,
        evn: sandbox ? AliPayEvn.sandbox : AliPayEvn.online,
      );
    } on PlatformException catch (error) {
      throw AlipayPayException(AlipayPayFailure.failed, error.message);
    } on Exception catch (error) {
      throw AlipayPayException(AlipayPayFailure.failed, error.toString());
    }

    final String? status = result['resultStatus']?.toString();
    if (status == '9000') return;
    if (status == '6001') {
      throw const AlipayPayException(AlipayPayFailure.cancelled);
    }
    final String? memo = result['memo']?.toString();
    throw AlipayPayException(
      AlipayPayFailure.failed,
      memo != null && memo.isNotEmpty ? memo : 'resultStatus=$status',
    );
  }
}
