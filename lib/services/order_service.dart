import '../models/cart_item.dart';
import '../models/order.dart';
import '../models/promo.dart';
import '../models/shipping.dart';
import 'api_client.dart';

class OrderService {
  final ApiClient _api;

  const OrderService(this._api);

  Future<ShippingConfig> fetchShippingConfig() async {
    final res = await _api.get('/shipping-rates');
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return ShippingConfig.fromJson(data);
    }
    return ShippingConfig.defaults;
  }

  Future<List<PromoCodeModel>> fetchActivePromos() async {
    final res = await _api.get('/promos/active');
    final raw = res['data'];
    if (raw is! List) return [];
    return raw.whereType<Map<String, dynamic>>().map(PromoCodeModel.fromJson).toList();
  }

  Future<PromoValidationResult> validatePromo(String code, double subtotal) async {
    final res = await _api.post('/promos/validate', body: {
      'code': code.trim().toUpperCase(),
      'subtotal': subtotal,
    });
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return PromoValidationResult.fromJson(data);
    }
    throw const ApiException('Invalid promo code.');
  }

  Future<OrderModel> createOrder({
    required List<CartItem> items,
    required ShippingAddress shippingAddress,
    required String deliveryPartnerId,
    required String deliveryPartnerName,
    String? carrierWebsite,
    String? estimatedDelivery,
    String? trackingNumber,
    String? promoCode,
    String? transactionId,
    String? payerAccountName,
    String? paymentMethod,
  }) async {
    final res = await _api.post('/orders', body: {
      'items': items.map((e) => e.toJson()).toList(),
      if (promoCode != null && promoCode.trim().isNotEmpty) 'promoCode': promoCode.trim().toUpperCase(),
      'paymentMethod': ?paymentMethod,
      'paymentStatus': 'PAID',
      if (payerAccountName != null && payerAccountName.trim().isNotEmpty)
        'payerAccountName': payerAccountName.trim(),
      if (transactionId != null && transactionId.trim().isNotEmpty)
        'transactionId': transactionId.trim(),
      'courier': deliveryPartnerName,
      'carrierWebsite': ?carrierWebsite,
      'deliveryPartnerId': deliveryPartnerId,
      'trackingNumber': ?trackingNumber,
      'estimatedDelivery': ?estimatedDelivery,
      'shippingAddress': {
        ...shippingAddress.toJson(),
        'deliveryPartner': deliveryPartnerId,
      },
    });
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return OrderModel.fromJson(data);
    }
    throw const ApiException('Server did not return a valid order record.');
  }

  Future<List<OrderModel>> fetchMyOrders() async {
    final res = await _api.get('/orders');
    final raw = res['data'];
    if (raw is! List) return [];
    return raw.whereType<Map<String, dynamic>>().map(OrderModel.fromJson).toList();
  }

  Future<OrderModel?> fetchOrderById(
    String orderId, {
    String? email,
    String? phone,
  }) async {
    final cleanId = orderId.replaceFirst(RegExp(r'^#'), '').trim();
    if (cleanId.isEmpty) return null;
    final query = <String, String>{};
    if (email != null && email.trim().isNotEmpty) query['email'] = email.trim();
    if (phone != null && phone.trim().isNotEmpty) query['phone'] = phone.trim();
    final res = await _api.get(
      '/orders/${Uri.encodeComponent(cleanId)}',
      queryParameters: query.isEmpty ? null : query,
    );
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return OrderModel.fromJson(data);
    }
    return null;
  }
}
