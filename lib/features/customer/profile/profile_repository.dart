import '../../../core/services/supabase_client.dart';

class SavedAddress {
  const SavedAddress({
    required this.id,
    required this.label,
    required this.recipientName,
    required this.phone,
    required this.address,
    required this.city,
    required this.isDefault,
  });

  final String id;
  final String label;
  final String recipientName;
  final String phone;
  final String address;
  final String city;
  final bool isDefault;

  factory SavedAddress.fromMap(Map<String, dynamic> row) => SavedAddress(
        id: '${row['id']}',
        label: row['label'] as String? ?? 'Home',
        recipientName: row['recipient_name'] as String? ?? '',
        phone: row['phone'] as String? ?? '',
        address: row['address'] as String? ?? '',
        city: row['city'] as String? ?? '',
        isDefault: row['is_default'] as bool? ?? false,
      );
}

class ProfileRepository {
  String get _userId {
    final id = SupabaseConfig.client.auth.currentUser?.id;
    if (id == null) throw StateError('Sign in to manage your Buyora account.');
    return id;
  }

  Future<List<SavedAddress>> getAddresses() async {
    final rows = await SupabaseConfig.client
        .from('customer_addresses')
        .select()
        .eq('user_id', _userId)
        .order('is_default', ascending: false)
        .order('created_at', ascending: false);
    return rows
        .map((row) => SavedAddress.fromMap(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  Future<SavedAddress?> getDefaultAddress() async {
    final row = await SupabaseConfig.client
        .from('customer_addresses')
        .select()
        .eq('user_id', _userId)
        .eq('is_default', true)
        .maybeSingle();
    return row == null
        ? null
        : SavedAddress.fromMap(Map<String, dynamic>.from(row));
  }

  Future<void> saveAddress({
    required String label,
    required String recipientName,
    required String phone,
    required String address,
    required String city,
    required bool makeDefault,
  }) async {
    final row = await SupabaseConfig.client
        .from('customer_addresses')
        .insert({
          'user_id': _userId,
          'label': label.trim(),
          'recipient_name': recipientName.trim(),
          'phone': phone.trim(),
          'address': address.trim(),
          'city': city.trim(),
          'is_default': false,
        })
        .select('id')
        .single();
    if (makeDefault) {
      await SupabaseConfig.client.rpc('set_default_address', params: {
        'p_address_id': row['id'],
      });
    }
  }

  Future<void> setDefaultAddress(String id) async {
    await SupabaseConfig.client.rpc('set_default_address', params: {
      'p_address_id': id,
    });
  }

  Future<void> deleteAddress(String id) async {
    await SupabaseConfig.client
        .from('customer_addresses')
        .delete()
        .eq('user_id', _userId)
        .eq('id', id);
  }

  Future<Map<String, dynamic>> getPreferences() async {
    final row = await SupabaseConfig.client
        .from('customer_preferences')
        .select()
        .eq('user_id', _userId)
        .maybeSingle();
    if (row != null) return Map<String, dynamic>.from(row);
    return {
      'user_id': _userId,
      'payment_method': 'cash_on_delivery',
      'order_updates_enabled': true,
    };
  }

  Future<void> updatePreferences({
    String? paymentMethod,
    bool? orderUpdatesEnabled,
  }) async {
    final current = await getPreferences();
    await SupabaseConfig.client.from('customer_preferences').upsert({
      'user_id': _userId,
      'payment_method': paymentMethod ?? current['payment_method'],
      'order_updates_enabled':
          orderUpdatesEnabled ?? current['order_updates_enabled'],
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id');
  }

  Future<List<Map<String, dynamic>>> getNotifications() async {
    final rows = await SupabaseConfig.client
        .from('user_notifications')
        .select()
        .eq('user_id', _userId)
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Future<void> markNotificationRead(String id) async {
    await SupabaseConfig.client
        .from('user_notifications')
        .update({'is_read': true})
        .eq('user_id', _userId)
        .eq('id', id);
  }

  Future<void> markAllNotificationsRead() async {
    await SupabaseConfig.client
        .from('user_notifications')
        .update({'is_read': true})
        .eq('user_id', _userId)
        .eq('is_read', false);
  }

  Future<List<Map<String, dynamic>>> getVouchers() async {
    final rows = await SupabaseConfig.client.rpc('get_available_vouchers');
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> getReviewableItems() async {
    final rows = await SupabaseConfig.client.rpc('get_reviewable_order_items');
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> getMyReviews() async {
    final deliveredReviews = await SupabaseConfig.client
        .from('product_reviews')
        .select()
        .eq('user_id', _userId)
        .order('created_at', ascending: false);
    final productReviews = await SupabaseConfig.client
        .from('customer_product_reviews')
        .select()
        .eq('user_id', _userId)
        .order('created_at', ascending: false);
    final reviews = [
      ...deliveredReviews.map((row) => Map<String, dynamic>.from(row)),
      ...productReviews.map((row) => Map<String, dynamic>.from(row)),
    ];
    reviews.sort((left, right) =>
        '${right['created_at']}'.compareTo('${left['created_at']}'));
    return reviews;
  }

  Future<void> submitReview({
    required String orderItemId,
    required int rating,
    required String title,
    required String body,
  }) async {
    await SupabaseConfig.client.rpc('submit_product_review', params: {
      'p_order_item_id': orderItemId,
      'p_rating': rating,
      'p_title': title.trim(),
      'p_body': body.trim(),
    });
  }

  Future<void> submitProductFeedback({
    required String productId,
    required int rating,
    required String title,
    required String body,
  }) async {
    await SupabaseConfig.client.rpc('upsert_product_feedback', params: {
      'p_product_id': productId,
      'p_rating': rating,
      'p_title': title.trim(),
      'p_body': body.trim(),
    });
  }

  Future<void> updateName(String name) async {
    await SupabaseConfig.client.rpc('update_my_profile', params: {
      'p_name': name.trim(),
    });
  }
}
