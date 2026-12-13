class ProductModel {
  const ProductModel({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.discountPercentage,
    required this.category,
    required this.brand,
    required this.thumbnail,
    required this.images,
    required this.rating,
    required this.stock,
    required this.isFeatured,
    required this.isActive,
  });

  final String id;
  final String title;
  final String description;
  final double price;
  final double discountPercentage;
  final String category;
  final String brand;
  final String thumbnail;
  final List<String> images;
  final double rating;
  final int stock;
  final bool isFeatured;
  final bool isActive;

  // The imported demo catalog gives nearly every item a small sale value.
  // Keep the visible offer badge for meaningful discounts only.
  bool get hasPromotionalOffer => discountPercentage >= 15;

  double get discountedPrice => price * (1 - discountPercentage / 100);

  factory ProductModel.fromMap(String id, Map<String, dynamic> data) {
    final rawImages = data['images'];
    final images = rawImages is List
        ? rawImages.whereType<String>().toList(growable: false)
        : const <String>[];
    return ProductModel(
      id: id,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      price: _asDouble(data['price']),
      discountPercentage: _asDouble(data['discountPercentage']),
      category: _categoryValue(data['category']),
      brand: data['brand'] as String? ?? '',
      thumbnail: data['thumbnail'] as String? ?? images.firstOrNull ?? '',
      images: images,
      rating: _asDouble(data['rating']),
      stock: _asInt(data['stock']),
      isFeatured: data['isFeatured'] as bool? ?? false,
      isActive: data['isActive'] as bool? ?? true,
    );
  }

  static String _categoryValue(Object? value) {
    if (value is String) return value;
    if (value is Map) {
      return value['slug'] as String? ?? value['name'] as String? ?? '';
    }
    return '';
  }

  static double _asDouble(Object? value) => switch (value) {
        num number => number.toDouble(),
        _ => 0,
      };

  static int _asInt(Object? value) => switch (value) {
        num number => number.toInt(),
        _ => 0,
      };
}
