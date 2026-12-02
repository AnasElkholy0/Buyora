import '../../../core/services/supabase_client.dart';
import '../../../core/services/supabase_data.dart';
import '../../../models/product_model.dart';

class ProductRepository {
  Future<List<ProductModel>> getProducts({String? category}) async {
    var query =
        SupabaseConfig.client.from('products').select().eq('is_active', true);
    if (category != null && category.isNotEmpty) {
      query = query.eq('category', category);
    }
    final rows = await query.limit(100);
    return rows.map((row) {
      final data = dbToApp(Map<String, dynamic>.from(row));
      return ProductModel.fromMap('${data['id']}', data);
    }).toList(growable: false);
  }

  Future<ProductModel?> getProduct(String id) async {
    final row = await SupabaseConfig.client
        .from('products')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (row == null || row['is_active'] == false) return null;
    final data = dbToApp(Map<String, dynamic>.from(row));
    return ProductModel.fromMap('${data['id']}', data);
  }

  Future<List<Map<String, dynamic>>> getProductReviews(String productId) async {
    final rows = await SupabaseConfig.client.rpc(
      'get_public_product_reviews',
      params: {'p_product_id': productId},
    );
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList(growable: false);
  }

  Future<List<String>> getCategories() async {
    final rows = await SupabaseConfig.client
        .from('categories')
        .select('slug')
        .eq('is_active', true)
        .order('name');
    return rows.map((row) => row['slug'] as String).toList(growable: false);
  }
}
