import '../../../core/services/supabase_client.dart';
import '../../../core/services/supabase_data.dart';

class OrderRepository {
  Stream<DataSnapshot> watchMyOrders() {
    if (SupabaseConfig.client.auth.currentUser == null) {
      throw StateError('Sign in to view your orders.');
    }
    return watchTable('orders', orderBy: 'createdAt', descending: true);
  }

  Stream<DataSnapshot> watchAllOrders() =>
      watchTable('orders', orderBy: 'createdAt', descending: true, limit: 100);

  Stream<DataDocument?> watchOrder(String orderId) =>
      watchRow('orders', orderId);

  Future<void> updateStatus({
    required String orderId,
    required String status,
    bool markPaid = false,
  }) async {
    await SupabaseConfig.client.rpc('update_order_status', params: {
      'p_order_id': orderId,
      'p_status': status,
      'p_mark_paid': markPaid,
    });
  }
}
