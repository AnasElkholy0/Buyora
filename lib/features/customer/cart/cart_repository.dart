import '../../../core/services/supabase_client.dart';
import '../../../core/services/supabase_data.dart';
import '../../../models/product_model.dart';

class CartRepository {
  String get _userId {
    final id = SupabaseConfig.client.auth.currentUser?.id;
    if (id == null) throw StateError('Sign in to use your cart.');
    return id;
  }

  Stream<DataSnapshot> watchCart() =>
      watchTable('cart_items', orderBy: 'updatedAt', descending: true);

  Future<void> add(ProductModel product, {int quantity = 1}) async {
    final client = SupabaseConfig.client;
    final userId = _userId;
    final existing = await client
        .from('cart_items')
        .select('quantity')
        .eq('user_id', userId)
        .eq('product_id', product.id)
        .maybeSingle();
    final next = ((existing?['quantity'] as num?)?.toInt() ?? 0) + quantity;
    if (product.stock < 1 || next > product.stock || next > 99) {
      throw StateError('There is not enough stock for ${product.title}.');
    }
    await client.from('cart_items').upsert({
      'user_id': userId,
      'product_id': product.id,
      'quantity': next,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id,product_id');
  }

  Future<void> setQuantity(ProductModel product, int quantity) async {
    final client = SupabaseConfig.client;
    final userId = _userId;
    if (quantity <= 0) {
      await client
          .from('cart_items')
          .delete()
          .eq('user_id', userId)
          .eq('product_id', product.id);
      return;
    }
    if (quantity > product.stock || quantity > 99) {
      throw StateError('Quantity exceeds available stock.');
    }
    await client
        .from('cart_items')
        .update({
          'quantity': quantity,
          'updated_at': DateTime.now().toUtc().toIso8601String()
        })
        .eq('user_id', userId)
        .eq('product_id', product.id);
  }

  Future<void> removeByProductId(String productId) async {
    await SupabaseConfig.client
        .from('cart_items')
        .delete()
        .eq('user_id', _userId)
        .eq('product_id', productId);
  }

  Future<List<ProductModel>> getProducts(Iterable<String> ids) async {
    if (ids.isEmpty) return const [];
    final rows = await SupabaseConfig.client
        .from('products')
        .select()
        .inFilter('id', ids.toList());
    return rows.map((row) {
      final data = dbToApp(Map<String, dynamic>.from(row));
      return ProductModel.fromMap('${data['id']}', data);
    }).toList(growable: false);
  }
}
