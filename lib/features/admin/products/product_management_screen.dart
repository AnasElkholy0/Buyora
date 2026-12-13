import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/services/supabase_data.dart';
import '../../../models/product_model.dart';
import '../../../shared/widgets/entrance_animation.dart';
import '../../../shared/widgets/language_toggle_button.dart';
import '../../../shared/utils/buyora_text.dart';
import '../../../shared/utils/buyora_catalog_text.dart';
import 'admin_product_repository.dart';
import 'product_form_screen.dart';

class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  State<ProductManagementScreen> createState() =>
      _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  final _repository = AdminProductRepository();
  final _search = TextEditingController();
  late final Stream<DataSnapshot> _products;

  @override
  void initState() {
    super.initState();
    _products = _repository.watchProducts();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(buyoraText(context, 'Products')),
          actions: [
            const LanguageToggleButton(),
            IconButton(
              tooltip: buyoraText(context, 'Manage categories'),
              onPressed: () => context.push('/admin/categories'),
              icon: const Icon(Icons.category_outlined),
            ),
            const SizedBox(width: 8),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openForm(context),
          icon: const Icon(Icons.add_rounded),
          label: Text(buyoraText(context, 'Add product')),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: buyoraText(context, 'Search product name or brand'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _search.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<DataSnapshot>(
                stream: _products,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const _ProductMessage(
                      title: 'Products unavailable',
                      subtitle:
                          'Check the Supabase project and administrator permissions.',
                    );
                  }
                  final query = _search.text.trim().toLowerCase();
                  final products = (snapshot.data?.docs ?? const [])
                      .map((doc) => ProductModel.fromMap(doc.id, doc.data()))
                      .where((product) =>
                          query.isEmpty ||
                          product.title.toLowerCase().contains(query) ||
                          product.brand.toLowerCase().contains(query))
                      .toList(growable: false);
                  if (products.isEmpty) {
                    return const _ProductMessage(
                      title: 'No products found',
                      subtitle: 'Add a product or adjust your search.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                    itemCount: products.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) => EntranceAnimation(
                      delay:
                          Duration(milliseconds: (index < 6 ? index : 6) * 42),
                      child: _ProductRow(
                        product: products[index],
                        onEdit: () => _openForm(context, products[index]),
                        onDelete: () =>
                            _confirmDelete(context, products[index]),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );

  Future<void> _openForm(BuildContext context, [ProductModel? product]) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => ProductFormScreen(product: product)),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, ProductModel product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(buyoraText(context, 'Delete product?')),
        content: Text('“${product.title}” will be removed from the catalog.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(buyoraText(context, 'Cancel'))),
          FilledButton.tonal(
              onPressed: () => Navigator.pop(context, true),
              child: Text(buyoraText(context, 'Delete'))),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.deleteProduct(product);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete product: $error')),
        );
      }
    }
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow(
      {required this.product, required this.onEdit, required this.onDelete});

  final ProductModel product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 54,
              height: 54,
              child: product.thumbnail.isEmpty
                  ? const _ProductThumbnail()
                  : Image.network(
                      product.thumbnail,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) =>
                          const _ProductThumbnail(),
                    ),
            ),
          ),
          title: Text(buyoraProductName(context, product.title),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            '${buyoraCategoryName(context, product.category)} · ${product.stock} ${buyoraText(context, 'in stock')} · ${buyoraText(context, product.isActive ? 'Active' : 'Inactive')}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: PopupMenuButton<String>(
            onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
            itemBuilder: (context) => [
              PopupMenuItem(
                  value: 'edit', child: Text(buyoraText(context, 'Edit'))),
              PopupMenuItem(
                  value: 'delete', child: Text(buyoraText(context, 'Delete'))),
            ],
          ),
        ),
      );
}

class _ProductThumbnail extends StatelessWidget {
  const _ProductThumbnail();

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.inventory_2_outlined, color: AppTheme.primary),
      );
}

class _ProductMessage extends StatelessWidget {
  const _ProductMessage({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.inventory_2_outlined,
                  size: 42, color: AppTheme.primary),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(subtitle, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}
