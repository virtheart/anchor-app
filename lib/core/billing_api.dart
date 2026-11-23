import 'package:dio/dio.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/task_api.dart';

class BillingProductData {
  const BillingProductData({
    required this.code,
    required this.name,
    required this.subtitle,
    required this.kind,
    required this.amountCents,
    required this.price,
    required this.points,
    this.durationDays,
    this.badge,
  });

  final String code;
  final String name;
  final String subtitle;
  final String kind;
  final int amountCents;
  final String price;
  final int points;
  final int? durationDays;
  final String? badge;

  bool get isProLifetime => kind == 'pro_lifetime';

  bool get isAiCredits => kind == 'ai_credits';

  factory BillingProductData.fromJson(Map<String, dynamic> json) =>
      BillingProductData(
        code: json['code'] as String? ?? '',
        name: json['name'] as String? ?? '',
        subtitle: json['subtitle'] as String? ?? '',
        kind: json['kind'] as String? ?? '',
        amountCents: (json['amount_cents'] as num?)?.toInt() ?? 0,
        price: json['price'] as String? ?? '0.00',
        points: (json['points'] as num?)?.toInt() ?? 0,
        durationDays: (json['duration_days'] as num?)?.toInt(),
        badge: json['badge'] as String?,
      );
}

class BillingOrderData {
  const BillingOrderData({
    required this.id,
    required this.outTradeNo,
    required this.productCode,
    required this.productName,
    required this.productKind,
    required this.amountCents,
    required this.amount,
    required this.credits,
    required this.status,
    this.alipayTradeNo,
    this.paidAt,
    this.expiresAt,
    this.createdAt,
  });

  final String id;
  final String outTradeNo;
  final String productCode;
  final String productName;
  final String productKind;
  final int amountCents;
  final String amount;
  final int credits;
  final String status;
  final String? alipayTradeNo;
  final DateTime? paidAt;
  final DateTime? expiresAt;
  final DateTime? createdAt;

  bool get isPaid => status == 'paid';

  factory BillingOrderData.fromJson(Map<String, dynamic> json) =>
      BillingOrderData(
        id: json['id'] as String,
        outTradeNo: json['out_trade_no'] as String? ?? '',
        productCode: json['product_code'] as String? ?? '',
        productName: json['product_name'] as String? ?? '',
        productKind: json['product_kind'] as String? ?? '',
        amountCents: (json['amount_cents'] as num?)?.toInt() ?? 0,
        amount: json['amount'] as String? ?? '0.00',
        credits: (json['credits'] as num?)?.toInt() ?? 0,
        status: json['status'] as String? ?? 'pending',
        alipayTradeNo: json['alipay_trade_no'] as String?,
        paidAt: DateTime.tryParse(json['paid_at'] as String? ?? '')?.toLocal(),
        expiresAt: DateTime.tryParse(json['expires_at'] as String? ?? '')
            ?.toLocal(),
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '')
            ?.toLocal(),
      );
}

class BillingCreateOrderData {
  const BillingCreateOrderData({required this.order, required this.orderStr});

  final BillingOrderData order;
  final String orderStr;
}

class BillingException implements Exception {
  const BillingException({
    required this.code,
    required this.message,
    this.statusCode,
  });

  final String code;
  final String message;
  final int? statusCode;

  @override
  String toString() => 'BillingException($code, $message)';
}

abstract interface class BillingApi {
  Future<List<BillingProductData>> fetchProducts();

  Future<BillingCreateOrderData> createOrder(String productCode);

  Future<BillingOrderData> fetchOrder(String orderId);

  Future<BillingOrderData> syncOrder(String orderId);
}

class DioBillingApi implements BillingApi {
  DioBillingApi(this._session, {String? baseUrl, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl ?? ApiConfig.baseUrl,
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 20),
              headers: const <String, String>{'Accept': 'application/json'},
            ),
          );

  final TaskAccessTokenSource _session;
  final Dio _dio;

  Options _auth(String token) =>
      Options(headers: <String, String>{'Authorization': 'Bearer $token'});

  Future<Response<dynamic>> _authorized(
    Future<Response<dynamic>> Function(String token) send,
  ) => _session.withAccessToken((String token) async {
    try {
      return await send(token);
    } on DioException catch (error) {
      throw _fail(error);
    }
  });

  BillingException _fail(DioException error) {
    final Response<dynamic>? response = error.response;
    final dynamic data = response?.data;
    String code = 'billing_error';
    String message = '网络连接失败，请稍后重试';
    if (data is Map<String, dynamic>) {
      final dynamic raw = data['detail'];
      if (raw is String && raw.isNotEmpty) {
        message = raw;
      } else if (raw is Map<String, dynamic>) {
        final dynamic rawCode = raw['code'];
        final dynamic rawMessage = raw['message'];
        if (rawCode is String && rawCode.isNotEmpty) code = rawCode;
        if (rawMessage is String && rawMessage.isNotEmpty) message = rawMessage;
      }
    }
    return BillingException(
      code: code,
      message: message,
      statusCode: response?.statusCode,
    );
  }

  @override
  Future<List<BillingProductData>> fetchProducts() async {
    final Response<dynamic> response = await _authorized(
      (String token) =>
          _dio.get<dynamic>('/app/billing/products', options: _auth(token)),
    );
    final Map<String, dynamic> body = response.data as Map<String, dynamic>;
    return <BillingProductData>[
      for (final dynamic item
          in body['items'] as List<dynamic>? ?? const <dynamic>[])
        BillingProductData.fromJson(item as Map<String, dynamic>),
    ];
  }

  @override
  Future<BillingCreateOrderData> createOrder(String productCode) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/billing/orders',
        data: <String, dynamic>{'product_code': productCode},
        options: _auth(token),
      ),
    );
    final Map<String, dynamic> body = response.data as Map<String, dynamic>;
    return BillingCreateOrderData(
      order: BillingOrderData.fromJson(
        body['order'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
      orderStr: body['order_str'] as String? ?? '',
    );
  }

  @override
  Future<BillingOrderData> fetchOrder(String orderId) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.get<dynamic>(
        '/app/billing/orders/$orderId',
        options: _auth(token),
      ),
    );
    return BillingOrderData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<BillingOrderData> syncOrder(String orderId) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/billing/orders/$orderId/sync',
        options: _auth(token),
      ),
    );
    return BillingOrderData.fromJson(response.data as Map<String, dynamic>);
  }
}

extension BillingApiAuth on AuthRepository {
  BillingApi get billingApi => DioBillingApi(this);
}
