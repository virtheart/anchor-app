import 'package:flutter/widgets.dart';

import 'package:anchor_app/core/alipay_pay.dart';
import 'package:anchor_app/core/billing_api.dart';

/// 支付依赖的宿主：API 与支付宝唤起器。
///
/// 测试或桌面环境可以不提供，页面会自动隐藏购买入口，只保留兑换码。
class BillingScope extends InheritedWidget {
  const BillingScope({
    super.key,
    required this.api,
    required this.payer,
    required super.child,
  });

  final BillingApi api;
  final AlipayPayer payer;

  static BillingScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BillingScope>();

  @override
  bool updateShouldNotify(BillingScope oldWidget) =>
      api != oldWidget.api || payer != oldWidget.payer;
}
