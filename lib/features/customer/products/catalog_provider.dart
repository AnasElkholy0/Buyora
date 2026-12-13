import 'package:flutter/foundation.dart';

import '../../../models/product_model.dart';
import 'product_repository.dart';

/// Shares catalog requests between screens and invalidates failed requests on retry.
class CatalogProvider extends ChangeNotifier {
  CatalogProvider(this._repository);

  final ProductRepository _repository;
  final Map<String, Future<List<ProductModel>>> _products = {};
  final Map<String, Future<ProductModel?>> _productDetails = {};
  Future<List<String>>? _categories;

  Future<List<ProductModel>> products({String? category}) {
    final key = category?.trim() ?? '';
    return _products.putIfAbsent(
      key,
      () => _repository.getProducts(category: key.isEmpty ? null : key),
    );
  }

  Future<ProductModel?> product(String id) =>
      _productDetails.putIfAbsent(id, () => _repository.getProduct(id));

  Future<List<String>> get categories =>
      _categories ??= _repository.getCategories();

  void retryProducts({String? category}) {
    _products.remove(category?.trim() ?? '');
    notifyListeners();
  }

  void retryProduct(String id) {
    _productDetails.remove(id);
    notifyListeners();
  }

  void retryCategories() {
    _categories = null;
    notifyListeners();
  }

  void refreshProduct(String id) {
    _productDetails.remove(id);
    _products.clear();
    notifyListeners();
  }
}
