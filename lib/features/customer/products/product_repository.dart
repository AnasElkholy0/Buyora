import '../../../core/services/supabase_rest_api.dart';
import '../../../core/services/supabase_data.dart';
import '../../../models/product_model.dart';

class ProductRepository {
  ProductRepository({SupabaseRestApi? api})
      : _api = api ?? SupabaseRestApi.instance;

  final SupabaseRestApi _api;

  Future<List<ProductModel>> getProducts({String? category}) async {
    final filters = <String, String>{'is_active': 'eq.true'};
    if (category != null && category.isNotEmpty) {
      filters['category'] = 'eq.$category';
    }
    final rows = await _api.select(
      'products',
      filters: filters,
      order: 'created_at.desc',
      limit: 100,
    );
    return rows.map((row) {
      final data = dbToApp(Map<String, dynamic>.from(row));
      return ProductModel.fromMap('${data['id']}', data);
    }).toList(growable: false);
  }

  Future<ProductModel?> getProduct(String id) async {
    final rows = await _api.select(
      'products',
      filters: {'id': 'eq.$id', 'is_active': 'eq.true'},
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    final data = dbToApp(Map<String, dynamic>.from(row));
    return ProductModel.fromMap('${data['id']}', data);
  }

  Future<List<Map<String, dynamic>>> getProductReviews(String productId) async {
    return _api.rpc(
      'get_public_product_reviews',
      body: {'p_product_id': productId},
    );
  }

  Future<List<String>> getCategories() async {
    final rows = await _api.select(
      'categories',
      columns: 'slug',
      filters: {'is_active': 'eq.true'},
      order: 'name.asc',
    );
    return rows.map((row) => row['slug'] as String).toList(growable: false);
  }
}
