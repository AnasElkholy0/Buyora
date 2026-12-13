import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:buyora/shared/utils/buyora_catalog_text.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/supabase_client.dart';
import '../../../core/services/supabase_rest_api.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/product_model.dart';
import '../../../shared/widgets/brand_mark.dart';
import '../../../shared/widgets/entrance_animation.dart';
import '../../../shared/providers/theme_provider.dart';
import '../../../shared/providers/language_provider.dart';
import '../../../shared/utils/buyora_text.dart';
import '../../../shared/widgets/language_toggle_button.dart';
import '../cart/cart_repository.dart';
import '../products/favorite_store.dart';
import '../products/catalog_provider.dart';
import '../products/product_repository.dart';
import '../profile/profile_repository.dart';

class CustomerShell extends StatelessWidget {
  const CustomerShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: navigationShell,
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(14, 4, 14, 10),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface.withValues(
                    alpha: Theme.of(context).brightness == Brightness.dark
                        ? 0.68
                        : 0.74,
                  ),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: Theme.of(context)
                    .colorScheme
                    .outlineVariant
                    .withValues(alpha: 0.55),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.charcoal.withValues(alpha: 0.09),
                  blurRadius: 26,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: NavigationBar(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: (index) =>
                    navigationShell.goBranch(index),
                backgroundColor: Colors.transparent,
                destinations: [
                  NavigationDestination(
                      icon: const Icon(Icons.home_outlined),
                      label: buyoraText(context, 'Home')),
                  NavigationDestination(
                      icon: const Icon(Icons.grid_view_rounded),
                      label: buyoraText(context, 'Categories')),
                  NavigationDestination(
                      icon: const Icon(Icons.search_rounded),
                      label: buyoraText(context, 'Search')),
                  NavigationDestination(
                      icon: const Icon(Icons.favorite_border_rounded),
                      label: buyoraText(context, 'Favorites')),
                  NavigationDestination(
                      icon: const Icon(Icons.person_outline_rounded),
                      label: buyoraText(context, 'Profile')),
                ],
              ),
            ),
          ),
        ),
      );
}

class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final guest = SupabaseConfig.client.auth.currentUser == null;
    final catalog = context.watch<CatalogProvider>();
    return _CatalogScaffold(
      title: 'Discover',
      actions: [
        if (guest)
          TextButton(
            onPressed: () => context.go('/login'),
            child: Text(buyoraText(context, 'Sign in')),
          ),
        IconButton(
          tooltip: buyoraText(context, 'Your cart'),
          onPressed: () => context.push('/customer/cart'),
          icon: const Icon(Icons.shopping_cart_outlined),
        ),
        IconButton(
          tooltip: buyoraText(context, 'My orders'),
          onPressed: () => context.push('/customer/orders'),
          icon: const Icon(Icons.receipt_long_outlined),
        ),
      ],
      child: FutureBuilder<List<ProductModel>>(
        future: catalog.products(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _LoadingCatalog();
          }
          if (snapshot.hasError) {
            return _CatalogError(
              error: snapshot.error!,
              onRetry: () => context.read<CatalogProvider>().retryProducts(),
            );
          }
          final products = snapshot.data ?? const <ProductModel>[];
          if (products.isEmpty) return const _CatalogEmpty();
          final featured =
              products.where((product) => product.isFeatured).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
            children: [
              _WelcomeBanner(
                  name: SupabaseConfig.client.auth.currentUser
                      ?.userMetadata?['name'] as String?),
              if (products.any((product) => product.hasPromotionalOffer)) ...[
                const SizedBox(height: 14),
                const _FlashSaleBanner(),
                const SizedBox(height: 14),
                _OffersCarousel(products: products),
              ],
              const SizedBox(height: 26),
              const _SectionTitle(title: 'Shop by category'),
              const SizedBox(height: 14),
              const _CategoryStrip(),
              const SizedBox(height: 28),
              _SectionTitle(
                title: 'Picked for you',
                trailing: Text('${products.length} finds'),
              ),
              const SizedBox(height: 14),
              _ProductGrid(products: featured.isNotEmpty ? featured : products),
              if (featured.isNotEmpty) ...[
                const SizedBox(height: 26),
                const _SectionTitle(title: 'Explore the collection'),
                const SizedBox(height: 14),
                _ProductGrid(products: products),
              ],
            ],
          );
        },
      ),
    );
  }
}

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    return _CatalogScaffold(
      title: 'Categories',
      child: FutureBuilder<List<String>>(
        future: catalog.categories,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _LoadingCatalog();
          }
          if (snapshot.hasError) {
            return _CatalogError(
              error: snapshot.error!,
              onRetry: () => context.read<CatalogProvider>().retryCategories(),
            );
          }
          final categories = snapshot.data ?? const <String>[];
          if (categories.isEmpty) return const _CatalogEmpty();
          return GridView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: categories.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.25,
            ),
            itemBuilder: (context, index) {
              final category = categories[index];
              return EntranceAnimation(
                delay: Duration(milliseconds: (index < 6 ? index : 6) * 45),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => context.push(
                    '/customer/categories/${Uri.encodeComponent(category)}',
                  ),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _categoryTint(index),
                          _categoryTint(index).withValues(alpha: 0.55),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.78),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Icon(
                              _categoryIcon(index),
                              color: Theme.of(context).colorScheme.onSurface,
                              size: 23,
                            ),
                          ),
                          Text(
                            buyoraCategoryName(context, category),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  color: AppTheme.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class ProductCategoryScreen extends StatelessWidget {
  const ProductCategoryScreen({required this.category, super.key});

  final String category;

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    return _CatalogScaffold(
      title: buyoraCategoryName(context, category),
      child: FutureBuilder<List<ProductModel>>(
        future: catalog.products(category: category),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _LoadingCatalog();
          }
          if (snapshot.hasError) {
            return _CatalogError(
              error: snapshot.error!,
              onRetry: () => context
                  .read<CatalogProvider>()
                  .retryProducts(category: category),
            );
          }
          final products = snapshot.data ?? const <ProductModel>[];
          if (products.isEmpty) {
            return const _EmptyMessage(
              icon: Icons.inventory_2_outlined,
              title: 'No products in this category yet',
              subtitle: 'New products will appear here when they are added.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [_ProductGrid(products: products)],
          );
        },
      ),
    );
  }
}

class ProductSearchScreen extends StatefulWidget {
  const ProductSearchScreen({super.key, this.initialCategory});

  final String? initialCategory;

  @override
  State<ProductSearchScreen> createState() => _ProductSearchScreenState();
}

class _ProductSearchScreenState extends State<ProductSearchScreen> {
  final _query = TextEditingController();
  String? _category;
  String _sort = 'Recommended';
  double _minimumPrice = 0;
  double? _maximumPrice;
  double _minimumRating = 0;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    return _CatalogScaffold(
      title: 'Search',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _query,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText:
                          buyoraText(context, 'Products, brands, categories'),
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.text.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _query.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                PopupMenuButton<String>(
                  tooltip: buyoraText(context, 'Sort products'),
                  initialValue: _sort,
                  onSelected: (value) => setState(() => _sort = value),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                        value: 'Recommended',
                        child: Text(buyoraText(context, 'Recommended'))),
                    PopupMenuItem(
                        value: 'Price: low to high',
                        child: Text(buyoraText(context, 'Price: low to high'))),
                    PopupMenuItem(
                        value: 'Price: high to low',
                        child: Text(buyoraText(context, 'Price: high to low'))),
                    PopupMenuItem(
                        value: 'Top rated',
                        child: Text(buyoraText(context, 'Top rated'))),
                  ],
                  child: Container(
                    height: 54,
                    width: 54,
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surface
                          .withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.sort_rounded),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: buyoraText(context, 'Filter by price and rating'),
                  onPressed: _showFilters,
                  icon: const Icon(Icons.filter_alt_outlined),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<ProductModel>>(
              future: catalog.products(category: _category),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const _LoadingCatalog();
                }
                if (snapshot.hasError) {
                  return _CatalogError(
                    error: snapshot.error!,
                    onRetry: () => context
                        .read<CatalogProvider>()
                        .retryProducts(category: _category),
                  );
                }
                final query = _query.text.trim().toLowerCase();
                final products = (snapshot.data ?? const <ProductModel>[])
                    .where((product) =>
                        query.isEmpty ||
                        product.title.toLowerCase().contains(query) ||
                        product.brand.toLowerCase().contains(query) ||
                        product.category.toLowerCase().contains(query))
                    .where(
                        (product) => product.discountedPrice >= _minimumPrice)
                    .where((product) =>
                        _maximumPrice == null ||
                        product.discountedPrice <= _maximumPrice!)
                    .where((product) => product.rating >= _minimumRating)
                    .toList();
                switch (_sort) {
                  case 'Price: low to high':
                    products.sort((a, b) =>
                        a.discountedPrice.compareTo(b.discountedPrice));
                  case 'Price: high to low':
                    products.sort((a, b) =>
                        b.discountedPrice.compareTo(a.discountedPrice));
                  case 'Top rated':
                    products.sort((a, b) => b.rating.compareTo(a.rating));
                }
                if (products.isEmpty) return const _CatalogEmpty();
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    if (_category != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: InputChip(
                          label: Text(buyoraCategoryName(context, _category!)),
                          onDeleted: () => setState(() => _category = null),
                        ),
                      ),
                    _ProductGrid(products: products),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showFilters() async {
    final minimumController = TextEditingController(
      text: _minimumPrice == 0 ? '' : _minimumPrice.toStringAsFixed(2),
    );
    final maximumController = TextEditingController(
      text: _maximumPrice?.toStringAsFixed(2) ?? '',
    );
    var rating = _minimumRating;
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<(double, double?, double)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(buyoraText(context, 'Filter products')),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: minimumController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                            labelText: buyoraText(context, 'Min price')),
                        validator: _validatePrice,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: maximumController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                            labelText: buyoraText(context, 'Max price')),
                        validator: _validatePrice,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                        child: Text(buyoraText(context, 'Minimum rating'))),
                    Text(rating.toStringAsFixed(1)),
                  ],
                ),
                Slider(
                  value: rating,
                  min: 0,
                  max: 5,
                  divisions: 10,
                  label: rating.toStringAsFixed(1),
                  onChanged: (value) => setDialogState(() => rating = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, (0, null, 0)),
              child: Text(buyoraText(context, 'Clear')),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                final minimum = double.tryParse(minimumController.text) ?? 0;
                final maximum = double.tryParse(maximumController.text);
                if (maximum != null && maximum < minimum) return;
                Navigator.pop(context, (minimum, maximum, rating));
              },
              child: Text(buyoraText(context, 'Apply')),
            ),
          ],
        ),
      ),
    );
    minimumController.dispose();
    maximumController.dispose();
    if (result != null && mounted) {
      setState(() {
        _minimumPrice = result.$1;
        _maximumPrice = result.$2;
        _minimumRating = result.$3;
      });
    }
  }

  String? _validatePrice(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final price = double.tryParse(value);
    if (price == null || price < 0) return 'Enter a valid price';
    return null;
  }
}

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _store = FavoriteStore.instance;

  @override
  void initState() {
    super.initState();
    _store.connect(SupabaseConfig.client.auth.currentUser?.id);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = SupabaseConfig.client.auth.currentUser?.id;
    if (_store.userId != userId) _store.connect(userId);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    return _CatalogScaffold(
      title: 'Saved items',
      child: AnimatedBuilder(
        animation: _store,
        builder: (context, _) {
          if (SupabaseConfig.client.auth.currentUser == null) {
            return const _EmptyMessage(
              icon: Icons.favorite_border_rounded,
              title: 'Sign in to see saved items',
              subtitle: 'Your favorites are saved to your account.',
            );
          }
          if (_store.isLoading) return const _LoadingCatalog();
          if (_store.error != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 42),
                    const SizedBox(height: 12),
                    Text(buyoraText(
                        context, 'Could not load your saved items.')),
                    TextButton(
                      onPressed: () => _store.connect(
                        SupabaseConfig.client.auth.currentUser?.id,
                        force: true,
                      ),
                      child: Text(buyoraText(context, 'Try again')),
                    ),
                  ],
                ),
              ),
            );
          }
          final ids = _store.productIds;
          if (ids.isEmpty) {
            return const _EmptyMessage(
              icon: Icons.favorite_border_rounded,
              title: 'Save what you love',
              subtitle: 'Tap the heart on a product to find it here later.',
            );
          }
          return FutureBuilder<List<ProductModel>>(
            future: catalog.products(),
            builder: (context, productsSnapshot) {
              if (productsSnapshot.connectionState == ConnectionState.waiting) {
                return const _LoadingCatalog();
              }
              if (productsSnapshot.hasError) {
                return _CatalogError(
                  error: productsSnapshot.error!,
                  onRetry: () =>
                      context.read<CatalogProvider>().retryProducts(),
                );
              }
              final products = (productsSnapshot.data ?? const <ProductModel>[])
                  .where((product) => ids.contains(product.id))
                  .toList();
              if (products.isEmpty) return const _CatalogEmpty();
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [_ProductGrid(products: products)],
              );
            },
          );
        },
      ),
    );
  }
}

class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = SupabaseConfig.client.auth.currentUser;
    final themeMode = context.watch<ThemeProvider>().themeMode;
    final isLightTheme = themeMode == ThemeMode.light ||
        (themeMode == ThemeMode.system &&
            Theme.of(context).brightness == Brightness.light);
    if (user == null) {
      return _CatalogScaffold(
        title: 'Your profile',
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          color: AppTheme.softAccent(context),
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: Icon(
                          Icons.person_outline_rounded,
                          size: 38,
                          color: AppTheme.softAccentForeground(context),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        buyoraText(
                            context, 'Your shopping,\nall in one place.'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        buyoraText(context,
                            'Sign in to save favorites, track orders and make checkout quicker.'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              height: 1.5,
                            ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => context.go('/login'),
                          icon: const Icon(Icons.login_rounded),
                          label: Text(buyoraText(context, 'Sign in')),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => context.push('/register'),
                        child:
                            Text(buyoraText(context, 'Create a free account')),
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        secondary: Icon(
                          isLightTheme
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                        ),
                        title: Text(buyoraText(context, 'Light theme')),
                        subtitle: Text(isLightTheme
                            ? 'The light appearance is on'
                            : 'Switch from dark to light'),
                        value: isLightTheme,
                        onChanged: (enabled) =>
                            context.read<ThemeProvider>().setThemeMode(
                                  enabled ? ThemeMode.light : ThemeMode.dark,
                                ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return _CatalogScaffold(
      title: 'My Buyora Account',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.charcoal, AppTheme.charcoalSoft],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(27),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 31,
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                  child: const Icon(Icons.person_rounded,
                      color: Colors.white, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (user.userMetadata?['name'] as String?) ??
                            (user.userMetadata?['full_name'] as String?) ??
                            'Buyora customer',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.email ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.76),
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(buyoraText(context, 'APPEARANCE'),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  )),
          const SizedBox(height: 10),
          Card(
            child: SwitchListTile.adaptive(
              secondary: _ProfileActionIcon(
                icon: isLightTheme
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
              ),
              title: Text(buyoraText(context, 'Light theme')),
              subtitle: Text(isLightTheme
                  ? buyoraText(context, 'The light appearance is on')
                  : buyoraText(context, 'Switch from dark to light')),
              value: isLightTheme,
              onChanged: (enabled) =>
                  context.read<ThemeProvider>().setThemeMode(
                        enabled ? ThemeMode.light : ThemeMode.dark,
                      ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const _ProfileActionIcon(icon: Icons.translate_rounded),
              title: Text(buyoraText(context, 'Language')),
              subtitle: Text(buyoraText(context, 'Arabic / English')),
              trailing: Text(
                Localizations.localeOf(context).languageCode == 'ar'
                    ? 'ع'
                    : 'EN',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
              onTap: () => context.read<LanguageProvider>().toggleLanguage(),
            ),
          ),
          const SizedBox(height: 24),
          Text(buyoraText(context, 'MY BUYORA ACCOUNT'),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  )),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                _ProfileMenuTile(
                  icon: Icons.inventory_2_outlined,
                  title: 'Orders',
                  onTap: () => context.push('/customer/orders'),
                ),
                const Divider(height: 1),
                _ProfileMenuTile(
                  icon: Icons.mail_outline_rounded,
                  title: 'Inbox',
                  onTap: () => context.push('/customer/profile/inbox'),
                ),
                const Divider(height: 1),
                _ProfileMenuTile(
                  icon: Icons.rate_review_outlined,
                  title: 'Ratings & Reviews',
                  onTap: () => context.push('/customer/profile/reviews'),
                ),
                const Divider(height: 1),
                _ProfileMenuTile(
                  icon: Icons.confirmation_number_outlined,
                  title: 'Vouchers',
                  onTap: () => context.push('/customer/profile/vouchers'),
                ),
                const Divider(height: 1),
                _ProfileMenuTile(
                  icon: Icons.favorite_border_rounded,
                  title: 'Wishlist',
                  onTap: () => context.go('/customer/favorites'),
                ),
                const Divider(height: 1),
                _ProfileMenuTile(
                  icon: Icons.visibility_outlined,
                  title: 'Recently Viewed',
                  onTap: () =>
                      context.push('/customer/profile/recently-viewed'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(buyoraText(context, 'MY SETTINGS'),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  )),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                _ProfileMenuTile(
                  icon: Icons.payment_outlined,
                  title: 'Payment Settings',
                  onTap: () =>
                      context.push('/customer/profile/payment-settings'),
                ),
                const Divider(height: 1),
                _ProfileMenuTile(
                  icon: Icons.location_on_outlined,
                  title: 'Address Book',
                  onTap: () => context.push('/customer/profile/address-book'),
                ),
                const Divider(height: 1),
                _ProfileMenuTile(
                  icon: Icons.manage_accounts_outlined,
                  title: 'Account Management',
                  onTap: () =>
                      context.push('/customer/profile/account-management'),
                ),
                const Divider(height: 1),
                _ProfileMenuTile(
                  icon: Icons.person_off_outlined,
                  title: 'Close Account',
                  isDestructive: true,
                  onTap: () => context.push('/customer/profile/close-account'),
                ),
                const Divider(height: 1),
                _ProfileMenuTile(
                  icon: Icons.notifications_none_rounded,
                  title: 'Notification Preferences',
                  onTap: () => context.push('/customer/profile/notifications'),
                ),
                const Divider(height: 1),
                _ProfileMenuTile(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy Policy',
                  onTap: () => context.push('/customer/profile/privacy'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              leading: const _ProfileActionIcon(
                icon: Icons.logout_rounded,
                isDestructive: true,
              ),
              title: Text(buyoraText(context, 'Log out')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                await SupabaseConfig.client.auth.signOut();
                if (context.mounted) context.go('/login');
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileActionIcon extends StatelessWidget {
  const _ProfileActionIcon({required this.icon, this.isDestructive = false});

  final IconData icon;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: (isDestructive ? const Color(0xFFD94F45) : AppTheme.primary)
              .withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(
          icon,
          size: 20,
          color: isDestructive ? const Color(0xFFD94F45) : AppTheme.charcoal,
        ),
      );
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) => ListTile(
        minVerticalPadding: 8,
        leading: _ProfileActionIcon(
          icon: icon,
          isDestructive: isDestructive,
        ),
        title: Text(buyoraText(context, title)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      );
}

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({required this.productId, super.key});

  final String productId;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  late Future<ProductModel?> _product;

  @override
  void initState() {
    super.initState();
    _product = context.read<CatalogProvider>().product(widget.productId);
    _rememberRecentlyViewed();
  }

  @override
  void didUpdateWidget(covariant ProductDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productId != widget.productId) {
      _product = context.read<CatalogProvider>().product(widget.productId);
      _rememberRecentlyViewed();
    }
  }

  Future<void> _rememberRecentlyViewed() async {
    try {
      final product = await _product;
      if (product == null) return;
      final preferences = SharedPreferencesAsync();
      final ids = await preferences.getStringList('buyora.recent_products') ??
          <String>[];
      ids.remove(product.id);
      ids.insert(0, product.id);
      await preferences.setStringList(
        'buyora.recent_products',
        ids.take(20).toList(growable: false),
      );
    } catch (_) {
      // Recently viewed is an enhancement; it should not block product details.
    }
  }

  @override
  Widget build(BuildContext context) => _CatalogScaffold(
        title: 'Product details',
        child: FutureBuilder<ProductModel?>(
          future: _product,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const _LoadingCatalog();
            }
            if (snapshot.hasError) {
              return _CatalogError(
                error: snapshot.error!,
                onRetry: () => setState(() {
                  context
                      .read<CatalogProvider>()
                      .retryProduct(widget.productId);
                  _product =
                      context.read<CatalogProvider>().product(widget.productId);
                }),
              );
            }
            final product = snapshot.data;
            if (product == null) return const _CatalogEmpty();
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                AspectRatio(
                  aspectRatio: 1.08,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(
                          color:
                              Theme.of(context).colorScheme.surfaceContainerLow,
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: CachedNetworkImage(
                              imageUrl: product.thumbnail,
                              fit: BoxFit.contain,
                              placeholder: (context, url) =>
                                  const _ImageLoading(),
                              errorWidget: (context, url, error) =>
                                  const _ImageUnavailable(),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 14,
                          top: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.93),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              buyoraCategoryName(context, product.category),
                              style: const TextStyle(
                                color: AppTheme.charcoal,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        if (product.hasPromotionalOffer)
                          Positioned(
                            right: 14,
                            top: 14,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 11, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppTheme.secondary,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                'SAVE ${product.discountPercentage.round()}%',
                                style: const TextStyle(
                                  color: Color(0xFF40291D),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(product.brand.toUpperCase(),
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        )),
                const SizedBox(height: 8),
                Text(buyoraProductName(context, product.title),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        )),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.softAccent(context),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.inventory_2_outlined,
                          size: 17,
                          color: AppTheme.softAccentForeground(context)),
                      const SizedBox(width: 6),
                      Text('${product.stock} available',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surface
                        .withValues(alpha: 0.68),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '\$${product.discountedPrice.toStringAsFixed(2)}',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      if (product.discountPercentage > 0) ...[
                        const SizedBox(width: 10),
                        Text(
                          '\$${product.price.toStringAsFixed(2)}',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(product.description,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(height: 1.6)),
                const SizedBox(height: 24),
                _ProductReviewsSection(product: product),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _AddToCartButton(product: product),
                    ),
                    const SizedBox(width: 10),
                    _FavoriteButton(product: product),
                  ],
                ),
                const SizedBox(height: 12),
                _BuyNowButton(product: product),
              ],
            );
          },
        ),
      );
}

class _ProductReviewsSection extends StatefulWidget {
  const _ProductReviewsSection({required this.product});

  final ProductModel product;

  @override
  State<_ProductReviewsSection> createState() => _ProductReviewsSectionState();
}

class _ProductReviewsSectionState extends State<_ProductReviewsSection> {
  final _products = ProductRepository();
  final _profiles = ProfileRepository();
  late ProductModel _product;
  late Future<List<Map<String, dynamic>>> _reviews;
  bool _openingReview = false;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    _reviews = _products.getProductReviews(widget.product.id);
  }

  @override
  void didUpdateWidget(covariant _ProductReviewsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.id != widget.product.id) {
      _product = widget.product;
      _reviews = _products.getProductReviews(widget.product.id);
    }
  }

  Future<void> _writeReview() async {
    if (SupabaseConfig.client.auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(buyoraText(context, 'Sign in to rate this product.')),
          action: SnackBarAction(
            label: 'Sign in',
            onPressed: () => context.push('/login'),
          ),
        ),
      );
      return;
    }
    setState(() => _openingReview = true);
    try {
      if (!mounted) return;
      final draft = await showDialog<_ProductReviewDraft>(
        context: context,
        builder: (context) => _ProductReviewDialog(
          productTitle: widget.product.title,
        ),
      );
      if (draft == null) return;
      await _profiles.submitProductFeedback(
        productId: widget.product.id,
        rating: draft.rating,
        title: draft.title,
        body: draft.body,
      );
      final refreshed = await _products.getProduct(widget.product.id);
      if (!mounted) return;
      setState(() {
        if (refreshed != null) _product = refreshed;
        _reviews = _products.getProductReviews(widget.product.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(buyoraText(context, 'Thanks for your review.'))),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not submit review: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _openingReview = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _reviews,
        builder: (context, snapshot) {
          final reviews = snapshot.data ?? const <Map<String, dynamic>>[];
          final summary = reviews.isEmpty ? null : reviews.first;
          final customerCount =
              (summary?['customer_count'] as num?)?.toInt() ?? 0;
          final reviewCount =
              (summary?['review_count'] as num?)?.toInt() ?? reviews.length;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(buyoraText(context, 'Ratings & reviews'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      )),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              color: AppTheme.secondary, size: 26),
                          const SizedBox(width: 6),
                          Text(
                            reviewCount == 0
                                ? '—'
                                : _product.rating.toStringAsFixed(1),
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '$customerCount customers · $reviewCount reviews',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      for (var stars = 5; stars >= 1; stars--)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: _RatingDistributionRow(
                            stars: stars,
                            count: _ratingCount(summary, stars),
                            total: reviewCount,
                          ),
                        ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _openingReview ? null : _writeReview,
                        icon: _openingReview
                            ? const SizedBox.square(
                                dimension: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.rate_review_outlined),
                        label: Text(buyoraText(context, 'Rate this product')),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (snapshot.connectionState == ConnectionState.waiting)
                const LinearProgressIndicator()
              else if (snapshot.hasError)
                Text(
                  buyoraText(context,
                      'Customer reviews could not be loaded right now.'),
                  style: Theme.of(context).textTheme.bodySmall,
                )
              else if (reviews.isEmpty)
                Text(
                  buyoraText(context,
                      'No customer comments yet. Be the first to share your experience.'),
                  style: Theme.of(context).textTheme.bodyMedium,
                )
              else
                for (final review in reviews)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.verified_user_outlined,
                                  size: 17),
                              const SizedBox(width: 7),
                              Text(buyoraText(context, 'Buyora customer'),
                                  style:
                                      Theme.of(context).textTheme.labelMedium),
                              const Spacer(),
                              const Icon(Icons.star_rounded,
                                  color: AppTheme.secondary, size: 17),
                              Text('${review['rating']}/5'),
                            ],
                          ),
                          if ((review['title'] as String? ?? '')
                              .isNotEmpty) ...[
                            const SizedBox(height: 9),
                            Text(review['title'] as String,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                          ],
                          if ((review['body'] as String? ?? '').isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text(review['body'] as String),
                          ],
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      );

  int _ratingCount(Map<String, dynamic>? summary, int stars) {
    final key = switch (stars) {
      1 => 'one_star_count',
      2 => 'two_star_count',
      3 => 'three_star_count',
      4 => 'four_star_count',
      _ => 'five_star_count',
    };
    return (summary?[key] as num?)?.toInt() ?? 0;
  }
}

class _RatingDistributionRow extends StatelessWidget {
  const _RatingDistributionRow({
    required this.stars,
    required this.count,
    required this.total,
  });

  final int stars;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          SizedBox(width: 42, child: Text('$stars stars')),
          const SizedBox(width: 8),
          Expanded(
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : count / total,
              minHeight: 7,
              borderRadius: BorderRadius.circular(8),
              backgroundColor:
                  Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
          ),
          const SizedBox(width: 9),
          SizedBox(
            width: 26,
            child: Text('$count', textAlign: TextAlign.end),
          ),
        ],
      );
}

class _ProductReviewDraft {
  const _ProductReviewDraft(this.rating, this.title, this.body);

  final int rating;
  final String title;
  final String body;
}

class _ProductReviewDialog extends StatefulWidget {
  const _ProductReviewDialog({required this.productTitle});

  final String productTitle;

  @override
  State<_ProductReviewDialog> createState() => _ProductReviewDialogState();
}

class _ProductReviewDialogState extends State<_ProductReviewDialog> {
  final _formKey = GlobalKey<FormState>();
  final _comment = TextEditingController();
  int _rating = 5;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Rate ${widget.productTitle}'),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(buyoraText(context, 'Tap a star to rate this product')),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var value = 1; value <= 5; value++)
                      IconButton(
                        tooltip: '$value ${value == 1 ? 'star' : 'stars'}',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() => _rating = value),
                        icon: AnimatedScale(
                          scale: _rating == value ? 1.18 : 1,
                          duration: AppMotion.quick,
                          curve: AppMotion.easing,
                          child: Icon(
                            value <= _rating
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: AppTheme.secondary,
                            size: 32,
                          ),
                        ),
                      ),
                  ],
                ),
                Text('$_rating / 5'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _comment,
                  decoration: InputDecoration(
                    labelText: buyoraText(context, 'Add comment'),
                    alignLabelWithHint: true,
                  ),
                  autofocus: true,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 2000,
                  validator: (value) => value == null || value.trim().length < 2
                      ? 'Add a short comment.'
                      : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(buyoraText(context, 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              Navigator.pop(
                context,
                _ProductReviewDraft(
                  _rating,
                  '',
                  _comment.text.trim(),
                ),
              );
            },
            child: Text(buyoraText(context, 'Submit review')),
          ),
        ],
      );
}

class _AddToCartButton extends StatefulWidget {
  const _AddToCartButton({required this.product});

  final ProductModel product;

  @override
  State<_AddToCartButton> createState() => _AddToCartButtonState();
}

class _AddToCartButtonState extends State<_AddToCartButton> {
  bool _adding = false;
  bool _added = false;

  Future<void> _add() async {
    if (SupabaseConfig.client.auth.currentUser == null) {
      context.go('/login');
      return;
    }
    setState(() {
      _adding = true;
      _added = false;
    });
    try {
      await CartRepository().add(widget.product);
      if (!mounted) return;
      setState(() {
        _adding = false;
        _added = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(buyoraText(context, 'Added to your cart'))),
      );
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (mounted) setState(() => _added = false);
    } on StateError catch (error) {
      if (!mounted) return;
      setState(() => _adding = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedScale(
        scale: _adding ? 0.97 : 1,
        duration: AppMotion.quick,
        curve: AppMotion.easing,
        child: FilledButton(
          onPressed: widget.product.stock <= 0 || _adding ? null : _add,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: AppMotion.standard,
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: animation,
                  child: RotationTransition(turns: animation, child: child),
                ),
                child: _adding
                    ? const SizedBox(
                        key: ValueKey('loading'),
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        _added
                            ? Icons.check_rounded
                            : Icons.add_shopping_cart_rounded,
                        key: ValueKey(_added ? 'added' : 'cart'),
                        size: 19,
                      ),
              ),
              const SizedBox(width: 9),
              AnimatedSwitcher(
                duration: AppMotion.quick,
                child: Text(
                  widget.product.stock <= 0
                      ? 'Out of stock'
                      : _adding
                          ? 'Adding…'
                          : _added
                              ? 'Added to cart'
                              : 'Add to cart',
                  key: ValueKey('${widget.product.stock}-$_adding-$_added'),
                ),
              ),
            ],
          ),
        ),
      );
}

class _CatalogScaffold extends StatelessWidget {
  const _CatalogScaffold(
      {required this.title, required this.child, this.actions = const []});

  final String title;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              const BrandMark(size: 36),
              const SizedBox(width: 10),
              Text(buyoraText(context, title)),
            ],
          ),
          actions: [...actions, const LanguageToggleButton()],
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: child,
          ),
        ),
      );
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({this.name});

  final String? name;

  @override
  Widget build(BuildContext context) => Container(
        height: 206,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.charcoal, AppTheme.charcoalSoft],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.22),
              blurRadius: 30,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Stack(
          children: [
            const Positioned(
              right: -24,
              top: -62,
              child: _BannerOrb(size: 190, opacity: 0.09),
            ),
            const Positioned(
              right: 76,
              bottom: -88,
              child: _BannerOrb(size: 164, opacity: 0.08),
            ),
            Positioned(
              right: 28,
              top: 48,
              child: Icon(
                Icons.shopping_bag_rounded,
                size: 90,
                color: Colors.white.withValues(alpha: 0.11),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      buyoraText(context, 'CURATED FOR YOUR DAY'),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.15,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    name == null || name!.isEmpty
                        ? 'Find your next\nfavorite thing.'
                        : 'Good to see you,\n$name.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          height: 1.04,
                          letterSpacing: -0.7,
                        ),
                  ),
                  const SizedBox(height: 13),
                  FilledButton.icon(
                    onPressed: () => context.go('/customer/search'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      backgroundColor: AppTheme.sand,
                      foregroundColor: AppTheme.charcoal,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                    label: Text(buyoraText(context, 'Explore collection')),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _FlashSaleBanner extends StatefulWidget {
  const _FlashSaleBanner();

  @override
  State<_FlashSaleBanner> createState() => _FlashSaleBannerState();
}

class _FlashSaleBannerState extends State<_FlashSaleBanner> {
  late DateTime _saleEndsAt;
  late Timer _ticker;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _saleEndsAt = DateTime(now.year, now.month, now.day + 1);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  String get _countdown {
    final remaining = _saleEndsAt.difference(DateTime.now());
    final seconds = remaining.inSeconds.clamp(0, 24 * 60 * 60).toInt();
    final hours = (seconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$secs';
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 15, 11, 15),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.primary, Color(0xFFFF9A4D)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.16),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.24),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.bolt_rounded,
                  color: AppTheme.charcoal, size: 25),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    buyoraText(context, 'FLASH SALE'),
                    style: TextStyle(
                      color: AppTheme.softAccentForeground(context),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.6,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    buyoraText(context, 'Fresh finds. Better prices.'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.charcoal,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.schedule_rounded,
                          size: 13, color: AppTheme.charcoal),
                      const SizedBox(width: 4),
                      Text(buyoraText(context, 'Ends in'),
                          style: TextStyle(
                              color: AppTheme.charcoal, fontSize: 10)),
                      const SizedBox(width: 5),
                      AnimatedSwitcher(
                        duration: AppMotion.quick,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.2),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: Text(
                          _countdown,
                          key: ValueKey(_countdown),
                          style: const TextStyle(
                            color: AppTheme.charcoal,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: buyoraText(context, 'Shop the sale'),
              onPressed: () => context.go('/customer/search'),
              style: IconButton.styleFrom(
                backgroundColor: AppTheme.charcoal,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 19),
            ),
          ],
        ),
      );
}

class _OffersCarousel extends StatefulWidget {
  const _OffersCarousel({required this.products});

  final List<ProductModel> products;

  @override
  State<_OffersCarousel> createState() => _OffersCarouselState();
}

class _OffersCarouselState extends State<_OffersCarousel> {
  final _controller = PageController(viewportFraction: 0.9);
  late final Timer _autoAdvance;
  int _activeIndex = 0;

  List<ProductModel> get _offers {
    final sorted = widget.products.where((p) => p.hasPromotionalOffer).toList()
      ..sort((a, b) => b.discountPercentage.compareTo(a.discountPercentage));
    return sorted.take(8).toList();
  }

  @override
  void initState() {
    super.initState();
    _autoAdvance = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_controller.hasClients || _offers.length < 2) return;
      if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) return;
      final next = (_activeIndex + 1) % _offers.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 680),
        curve: AppMotion.easing,
      );
    });
  }

  @override
  void dispose() {
    _autoAdvance.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final offers = _offers;
    if (offers.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Center(
          child: SizedBox(
            width: 560,
            height: 174,
            child: PageView.builder(
              controller: _controller,
              itemCount: offers.length,
              onPageChanged: (index) => setState(() => _activeIndex = index),
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: _OfferCard(product: offers[index], isDark: isDark),
              ),
            ),
          ),
        ),
        if (offers.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              offers.length,
              (index) => AnimatedContainer(
                duration: AppMotion.quick,
                curve: AppMotion.easing,
                width: index == _activeIndex ? 22 : 6,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: index == _activeIndex
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context)
                          .colorScheme
                          .onSurfaceVariant
                          .withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.product, required this.isDark});

  final ProductModel product;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => context.push('/customer/product/${product.id}'),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [Color(0xFF292D31), Color(0xFF342A24)]
                  : const [Color(0xFFFFFEFC), Color(0xFFF1E3D6)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDark
                  ? colors.primary.withValues(alpha: 0.2)
                  : const Color(0xFFE6D2C0),
            ),
            boxShadow: [
              BoxShadow(
                color: (isDark ? Colors.black : const Color(0xFF9D643A))
                    .withValues(alpha: isDark ? 0.16 : 0.08),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              fit: StackFit.expand,
              children: [
                PositionedDirectional(
                  end: -8,
                  top: -18,
                  bottom: -20,
                  width: 205,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (isDark ? Colors.white : AppTheme.primary)
                          .withValues(alpha: isDark ? 0.045 : 0.07),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(17),
                      child: CachedNetworkImage(
                        imageUrl: product.thumbnail,
                        fit: BoxFit.contain,
                        placeholder: (context, url) => const SizedBox.shrink(),
                        errorWidget: (context, url, error) => Icon(
                          Icons.shopping_bag_outlined,
                          color: colors.onSurfaceVariant,
                          size: 54,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsetsDirectional.fromSTEB(17, 15, 160, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color:
                              isDark ? AppTheme.primary : AppTheme.primaryDeep,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '-${product.discountPercentage.round()}%  ${buyoraText(context, 'OFF')}',
                          style: TextStyle(
                            color: isDark ? AppTheme.charcoal : Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            buyoraText(context, 'Today’s offer'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            buyoraProductName(context, product.title),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              Text(
                                '\$${product.discountedPrice.toStringAsFixed(2)}',
                                style: TextStyle(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                              if (product.discountPercentage > 0) ...[
                                const SizedBox(width: 7),
                                Text(
                                  '\$${product.price.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    color: colors.onSurfaceVariant,
                                    fontSize: 10,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                              ],
                              const Spacer(),
                              Icon(Icons.arrow_forward_rounded,
                                  size: 17, color: colors.primary),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BannerOrb extends StatelessWidget {
  const _BannerOrb({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: opacity),
            width: 24,
          ),
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(buyoraText(context, title),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    )),
          ),
          if (trailing != null)
            DefaultTextStyle.merge(
              style: Theme.of(context).textTheme.labelMedium!,
              child: trailing!,
            ),
        ],
      );
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip();

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    return FutureBuilder<List<String>>(
      future: catalog.categories,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 40,
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        if (snapshot.hasError) {
          return Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () =>
                  context.read<CatalogProvider>().retryCategories(),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(buyoraText(context, 'Could not load categories.')),
            ),
          );
        }
        if (snapshot.data?.isEmpty ?? true) {
          return const SizedBox.shrink();
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final category in snapshot.data!)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: Text(buyoraCategoryName(context, category)),
                    onPressed: () => context.push(
                      '/customer/categories/${Uri.encodeComponent(category)}',
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ProductGrid extends StatelessWidget {
  const _ProductGrid({required this.products});

  final List<ProductModel> products;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final columns =
              ((constraints.maxWidth + 12) / 210).floor().clamp(2, 5).toInt();
          final itemWidth =
              (constraints.maxWidth - (columns - 1) * 12) / columns;
          final aspectRatio = (itemWidth / 300).clamp(0.68, 0.82).toDouble();
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: products.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 12,
              mainAxisSpacing: 14,
              childAspectRatio: aspectRatio,
            ),
            itemBuilder: (context, index) => EntranceAnimation(
              delay: Duration(milliseconds: (index < 6 ? index : 6) * 48),
              child: _ProductCard(product: products[index]),
            ),
          );
        },
      );
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => context.push('/customer/product/${product.id}'),
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      child: Padding(
                        padding: const EdgeInsets.all(9),
                        child: CachedNetworkImage(
                          imageUrl: product.thumbnail,
                          fit: BoxFit.contain,
                          placeholder: (context, url) => const _ImageLoading(),
                          errorWidget: (context, url, error) =>
                              const _ImageUnavailable(),
                        ),
                      ),
                    ),
                    if (product.hasPromotionalOffer)
                      Positioned(
                        left: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.secondary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '-${product.discountPercentage.round()}%',
                            style: const TextStyle(
                              color: Color(0xFF40291D),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      right: 9,
                      top: 9,
                      child: _FavoriteButton(product: product),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(13, 11, 13, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        product.brand.isEmpty
                            ? buyoraCategoryName(context, product.category)
                            : product.brand,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.45,
                            )),
                    const SizedBox(height: 4),
                    Text(buyoraProductName(context, product.title),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            )),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '\$${product.discountedPrice.toStringAsFixed(2)}',
                            maxLines: 1,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                        const Icon(Icons.star_rounded,
                            color: AppTheme.secondary, size: 16),
                        const SizedBox(width: 2),
                        Text(product.rating.toStringAsFixed(1),
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _BuyNowButton extends StatefulWidget {
  const _BuyNowButton({required this.product});

  final ProductModel product;

  @override
  State<_BuyNowButton> createState() => _BuyNowButtonState();
}

class _BuyNowButtonState extends State<_BuyNowButton> {
  bool _isOpeningCheckout = false;

  void _buyNow() {
    final product = widget.product;
    final checkoutPath = Uri(
      path: '/customer/checkout',
      queryParameters: {'directProductId': product.id, 'quantity': '1'},
    ).toString();
    if (SupabaseConfig.client.auth.currentUser == null) {
      context.go('/login?redirectTo=${Uri.encodeComponent(checkoutPath)}');
      return;
    }
    setState(() => _isOpeningCheckout = true);
    context.push(checkoutPath).whenComplete(() {
      if (mounted) setState(() => _isOpeningCheckout = false);
    });
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 54,
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed:
              widget.product.stock <= 0 || _isOpeningCheckout ? null : _buyNow,
          icon: _isOpeningCheckout
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.flash_on_rounded),
          label: Text(widget.product.stock <= 0 ? 'Out of stock' : 'Buy now'),
        ),
      );
}

class _FavoriteButton extends StatefulWidget {
  const _FavoriteButton({required this.product});

  final ProductModel product;

  @override
  State<_FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<_FavoriteButton> {
  final _store = FavoriteStore.instance;
  String? _boundUserId;

  @override
  void initState() {
    super.initState();
    _bindUser();
  }

  @override
  void didUpdateWidget(covariant _FavoriteButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _bindUser();
  }

  void _bindUser() {
    final userId = SupabaseConfig.client.auth.currentUser?.id;
    if (_boundUserId != userId || _store.userId != userId) {
      _boundUserId = userId;
      _store.connect(userId);
    }
  }

  Future<void> _toggle(bool isFavorite) async {
    final userId = SupabaseConfig.client.auth.currentUser?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(buyoraText(context, 'Sign in to save this product.')),
          action: SnackBarAction(
            label: 'Sign in',
            onPressed: () => context.go('/login'),
          ),
        ),
      );
      return;
    }
    if (_store.userId != userId) _store.connect(userId);
    try {
      await _store.setFavorite(widget.product.id, !isFavorite);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(buyoraText(
                  context, 'Could not update favorites. Try again.'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _store,
        builder: (context, _) {
          final isFavorite = _store.contains(widget.product.id);
          final isPending = _store.isPending(widget.product.id);
          return Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.94),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.ink.withValues(alpha: 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: IconButton(
              tooltip: isFavorite ? 'Remove from saved items' : 'Save item',
              padding: EdgeInsets.zero,
              onPressed: isPending ? null : () => _toggle(isFavorite),
              icon: isPending
                  ? const SizedBox.square(
                      dimension: 17,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : AnimatedSwitcher(
                      duration: AppMotion.standard,
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: animation,
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: Icon(
                        isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border,
                        key: ValueKey(isFavorite),
                        size: 20,
                        color: isFavorite ? AppTheme.secondary : AppTheme.ink,
                      ),
                    ),
            ),
          );
        },
      );
}

class _LoadingCatalog extends StatelessWidget {
  const _LoadingCatalog();

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class _CatalogError extends StatelessWidget {
  const _CatalogError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined,
                  size: 42,
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
              const SizedBox(height: 14),
              Text(buyoraText(context, 'Catalog unavailable'),
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                buyoraText(
                  context,
                  error is SupabaseApiException
                      ? (error as SupabaseApiException).message
                      : 'Could not load store data. Please try again.',
                ),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(buyoraText(context, 'Try again')),
              ),
            ],
          ),
        ),
      );
}

class _CatalogEmpty extends StatelessWidget {
  const _CatalogEmpty();

  @override
  Widget build(BuildContext context) => const _EmptyMessage(
        icon: Icons.inventory_2_outlined,
        title: 'Nothing here yet',
        subtitle:
            'Products and categories will appear here once they are added.',
      );
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage(
      {required this.icon, required this.title, required this.subtitle});

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 42,
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
              const SizedBox(height: 14),
              Text(buyoraText(context, title),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      )),
              const SizedBox(height: 6),
              Text(buyoraText(context, subtitle),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      );
}

class _ImageLoading extends StatelessWidget {
  const _ImageLoading();

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
}

class _ImageUnavailable extends StatelessWidget {
  const _ImageUnavailable();

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Center(
            child: Icon(Icons.image_not_supported_outlined, size: 30)),
      );
}

Color _categoryTint(int index) => const [
      Color(0xFFFFE4D0),
      Color(0xFFF5F3EF),
      Color(0xFFE5E2DD),
      Color(0xFFFFEBD9),
      Color(0xFFDEDAD5),
    ][index % 5];

IconData _categoryIcon(int index) => switch (index % 6) {
      0 => Icons.devices_other_rounded,
      1 => Icons.checkroom_rounded,
      2 => Icons.chair_alt_rounded,
      3 => Icons.spa_outlined,
      4 => Icons.sports_basketball_rounded,
      _ => Icons.menu_book_rounded,
    };
