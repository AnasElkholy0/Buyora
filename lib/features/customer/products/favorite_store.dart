import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/services/supabase_client.dart';
import '../../../core/services/supabase_data.dart';

class FavoriteStore extends ChangeNotifier {
  FavoriteStore._() {
    connect(SupabaseConfig.client.auth.currentUser?.id);
    _authSubscription = SupabaseConfig.client.auth.onAuthStateChange.listen(
      (data) {
        final userId = data.session?.user.id;
        if (userId != _userId) connect(userId);
      },
      onError: (Object error, StackTrace stackTrace) {
        _error = error;
        notifyListeners();
      },
    );
  }

  static final FavoriteStore instance = FavoriteStore._();

  StreamSubscription<Set<String>>? _subscription;
  late final StreamSubscription<dynamic> _authSubscription;
  String? _userId;
  Set<String> _productIds = <String>{};
  final Set<String> _pending = <String>{};
  Object? _error;
  bool _loading = false;
  int _generation = 0;

  String? get userId => _userId;
  Set<String> get productIds => Set.unmodifiable(_productIds);
  Object? get error => _error;
  bool get isLoading => _loading;
  bool isPending(String productId) => _pending.contains(productId);
  bool contains(String productId) => _productIds.contains(productId);

  void connect(String? userId, {bool force = false}) {
    if (!force &&
        userId == _userId &&
        (_subscription != null || userId == null)) {
      return;
    }
    _subscription?.cancel();
    _subscription = null;
    final generation = ++_generation;
    _userId = userId;
    _productIds = <String>{};
    _pending.clear();
    _error = null;
    _loading = userId != null;
    notifyListeners();
    if (userId == null) return;
    _subscription = watchFavoriteProductIds(userId).listen(
      (ids) {
        if (generation != _generation) return;
        _productIds = ids;
        _error = null;
        _loading = false;
        notifyListeners();
      },
      onError: (Object error) {
        if (generation != _generation) return;
        _error = error;
        _loading = false;
        notifyListeners();
      },
    );
  }

  Future<void> setFavorite(String productId, bool shouldSave) async {
    final userId = _userId;
    if (userId == null) throw StateError('Sign in to save favorites.');
    if (_pending.contains(productId)) return;

    final generation = _generation;
    final wasSaved = _productIds.contains(productId);
    _pending.add(productId);
    if (shouldSave) {
      _productIds.add(productId);
    } else {
      _productIds.remove(productId);
    }
    notifyListeners();

    try {
      final favorites = SupabaseConfig.client.from('favorites');
      if (shouldSave) {
        await favorites.upsert(
          {'user_id': userId, 'product_id': productId},
          onConflict: 'user_id,product_id',
        );
      } else {
        await favorites
            .delete()
            .eq('user_id', userId)
            .eq('product_id', productId);
      }
      if (generation == _generation) _error = null;
    } catch (error) {
      if (generation == _generation) {
        if (wasSaved) {
          _productIds.add(productId);
        } else {
          _productIds.remove(productId);
        }
      }
      rethrow;
    } finally {
      if (generation == _generation) {
        _pending.remove(productId);
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _authSubscription.cancel();
    super.dispose();
  }
}
