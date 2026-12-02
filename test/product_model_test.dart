import 'package:flutter_test/flutter_test.dart';
import 'package:buyora/models/product_model.dart';

void main() {
  group('ProductModel', () {
    test('parses numeric API fields and category maps', () {
      final product = ProductModel.fromMap('p1', {
        'title': 'Lamp',
        'price': 80,
        'discountPercentage': 25,
        'category': {'slug': 'home-decor', 'name': 'Home Decor'},
        'images': ['https://example.com/lamp.jpg'],
        'stock': 6,
      });

      expect(product.category, 'home-decor');
      expect(product.price, 80);
      expect(product.discountedPrice, 60);
      expect(product.stock, 6);
      expect(product.thumbnail, 'https://example.com/lamp.jpg');
    });

    test('uses safe defaults for missing and malformed fields', () {
      final product = ProductModel.fromMap('p2', {
        'price': 'unknown',
        'rating': null,
        'stock': 'few',
        'images': 'not a list',
      });

      expect(product.price, 0);
      expect(product.rating, 0);
      expect(product.stock, 0);
      expect(product.images, isEmpty);
      expect(product.isActive, isTrue);
      expect(product.isFeatured, isFalse);
    });
  });
}
