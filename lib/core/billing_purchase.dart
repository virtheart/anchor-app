import 'package:anchor_app/core/alipay_pay.dart';
import 'package:anchor_app/core/billing_api.dart';

enum PurchaseStatus { success, cancelled, notInstalled, pending, failed }

class PurchaseOutcome {
  const PurchaseOutcome(this.status, {this.message});

  final PurchaseStatus status;

  /// 服务端返回的具体失败原因；为空时由页面使用本地化文案。
  final String? message;

  bool get succeeded => status == PurchaseStatus.success;
}

/// 创建订单 → 唤起支付宝 → 主动查单确认，三步都成功才算购买完成。
///
/// 支付宝回调可能比客户端返回晚，因此支付成功后最多轮询 4 次；仍未确认时
/// 返回 [PurchaseStatus.pending]，由页面提示用户稍后刷新而不是直接报错。
Future<PurchaseOutcome> purchaseWithAlipay({
  required BillingApi api,
  required AlipayPayer payer,
  required String productCode,
}) async {
  BillingCreateOrderData created;
  try {
    created = await api.createOrder(productCode);
  } on BillingException catch (error) {
    return PurchaseOutcome(PurchaseStatus.failed, message: error.message);
  }

  try {
    await payer.pay(created.orderStr);
  } on AlipayPayException catch (error) {
    return switch (error.failure) {
      AlipayPayFailure.cancelled => const PurchaseOutcome(
        PurchaseStatus.cancelled,
      ),
      AlipayPayFailure.notInstalled => const PurchaseOutcome(
        PurchaseStatus.notInstalled,
      ),
      AlipayPayFailure.failed => PurchaseOutcome(
        PurchaseStatus.failed,
        message: error.detail,
      ),
    };
  }

  BillingOrderData order = created.order;
  for (int attempt = 0; attempt < 4; attempt++) {
    if (order.isPaid) break;
    try {
      order = await api.syncOrder(order.id);
    } on BillingException catch (error) {
      return PurchaseOutcome(PurchaseStatus.failed, message: error.message);
    }
    if (order.isPaid) break;
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    try {
      order = await api.fetchOrder(order.id);
    } on BillingException {
      // 查单是补偿手段，失败不阻断；下一轮 sync 还会再试。
    }
  }

  if (order.isPaid) {
    return const PurchaseOutcome(PurchaseStatus.success);
  }
  return const PurchaseOutcome(PurchaseStatus.pending);
}
