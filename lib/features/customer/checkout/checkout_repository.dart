import 'dart:math';

import '../../../core/services/supabase_client.dart';

class PlacedOrder {
  const PlacedOrder(
      {required this.orderId, required this.orderNumber, required this.total});

  final String orderId;
  final String orderNumber;
  final double total;
}

class CheckoutRepository {
  Future<double> getDeliveryFee() async {
    final config = await SupabaseConfig.client.rpc('get_checkout_config');
    final data = Map<String, dynamic>.from(config as Map);
    return (data['deliveryFeeMinor'] as num).toDouble() / 100;
  }

  Future<PlacedOrder> placeOrder({
    required String requestId,
    required Map<String, String> customer,
    required String paymentMethod,
    required String couponCode,
    String? directProductId,
    int directQuantity = 1,
  }) async {
    final result = directProductId == null
        ? await SupabaseConfig.client.rpc('create_order', params: {
            'p_request_id': requestId,
            'p_customer': customer,
            'p_payment_method': paymentMethod,
            'p_coupon_code': couponCode,
          })
        : await SupabaseConfig.client.rpc('create_direct_order', params: {
            'p_request_id': requestId,
            'p_product_id': directProductId,
            'p_quantity': directQuantity,
            'p_customer': customer,
            'p_payment_method': paymentMethod,
            'p_coupon_code': couponCode,
          });
    final data = Map<String, dynamic>.from(result as Map);
    return PlacedOrder(
      orderId: '${data['orderId']}',
      orderNumber: data['orderNumber'] as String,
      total: (data['total'] as num).toDouble(),
    );
  }

  static String createRequestId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex =
        bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
