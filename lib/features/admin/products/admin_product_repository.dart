import 'package:image_picker/image_picker.dart';
import 'package:storage_client/storage_client.dart';

import '../../../core/services/supabase_client.dart';
import '../../../core/services/supabase_data.dart';
import '../../../models/product_model.dart';

class AdminProductRepository {
  String newProductId() => createUuid();

  Stream<DataSnapshot> watchProducts() =>
      watchTable('products', orderBy: 'title', limit: 200);

  Future<String> saveProduct({
    String? id,
    bool isNew = false,
    required Map<String, dynamic> data,
  }) async {
    final payload = appToDb({
      ...data,
      if (id != null) 'id': id,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
      if (isNew) 'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
    final row = await SupabaseConfig.client
        .from('products')
        .upsert(payload)
        .select('id')
        .single();
    return row['id'] as String;
  }

  Future<List<String>> uploadImages(
      String productId, List<XFile> images) async {
    final storage = SupabaseConfig.client.storage.from('product-images');
    final urls = <String>[];
    for (final image in images) {
      final safeName = image.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final path =
          '$productId/${DateTime.now().microsecondsSinceEpoch}_$safeName';
      await storage.uploadBinary(
        path,
        await image.readAsBytes(),
        fileOptions: FileOptions(contentType: _contentType(image.name)),
      );
      urls.add(storage.getPublicUrl(path));
    }
    return urls;
  }

  Future<void> deleteProduct(ProductModel product) async {
    await SupabaseConfig.client.from('products').delete().eq('id', product.id);
    final paths = product.images.map(_storagePath).whereType<String>().toList();
    if (paths.isNotEmpty) {
      await SupabaseConfig.client.storage.from('product-images').remove(paths);
    }
  }

  String? _storagePath(String url) {
    const marker = '/product-images/';
    final index = url.indexOf(marker);
    return index < 0
        ? null
        : Uri.decodeComponent(url.substring(index + marker.length));
  }

  String _contentType(String filename) {
    final extension = filename.split('.').last.toLowerCase();
    return switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
  }
}
