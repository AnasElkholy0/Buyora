import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/supabase_client.dart';
import '../../../core/services/supabase_data.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/product_model.dart';
import '../../../shared/widgets/entrance_animation.dart';
import '../../../shared/widgets/language_toggle_button.dart';
import '../../../shared/utils/buyora_text.dart';
import '../../../shared/utils/buyora_catalog_text.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  static const lowStockThreshold = 5;
  final _search = TextEditingController();
  late final Stream<DataSnapshot> _products;
  bool _lowOnly = false;

  @override
  void initState() {
    super.initState();
    _products = watchTable('products', orderBy: 'stock', limit: 200);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(buyoraText(context, 'Inventory')),
            actions: const [LanguageToggleButton()]),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: buyoraText(context, 'Find a product'),
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilterChip(
                    label: Text(buyoraText(context, 'Low stock')),
                    selected: _lowOnly,
                    onSelected: (value) => setState(() => _lowOnly = value),
                  ),
                ],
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
                    return const _InventoryMessage(
                      title: 'Inventory unavailable',
                      subtitle:
                          'Check the Supabase project and administrator permissions.',
                    );
                  }
                  final query = _search.text.trim().toLowerCase();
                  final products = (snapshot.data?.docs ?? const [])
                      .map((doc) => ProductModel.fromMap(doc.id, doc.data()))
                      .where((product) =>
                          !_lowOnly || product.stock <= lowStockThreshold)
                      .where((product) =>
                          query.isEmpty ||
                          product.title.toLowerCase().contains(query) ||
                          product.category.toLowerCase().contains(query))
                      .toList(growable: false);
                  if (products.isEmpty) {
                    return const _InventoryMessage(
                      title: 'No products match',
                      subtitle:
                          'Try another search or turn off the low-stock filter.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: products.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) => EntranceAnimation(
                      delay:
                          Duration(milliseconds: (index < 6 ? index : 6) * 42),
                      child: _InventoryProduct(
                        product: products[index],
                        onAdjust: () => _adjustStock(context, products[index]),
                        onHistory: () => _showHistory(context, products[index]),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );

  Future<void> _adjustStock(BuildContext context, ProductModel product) async {
    final quantityController = TextEditingController();
    final reasonController = TextEditingController();
    var increase = true;
    String? error;
    var isSaving = false;
    final delta = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
              '${buyoraText(context, 'Adjust stock')}: ${buyoraProductName(context, product.title)}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Current stock: ${product.stock}'),
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                      value: true,
                      label: Text(buyoraText(context, 'Add')),
                      icon: Icon(Icons.add)),
                  ButtonSegment(
                      value: false,
                      label: Text(buyoraText(context, 'Remove')),
                      icon: Icon(Icons.remove)),
                ],
                selected: {increase},
                onSelectionChanged: isSaving
                    ? null
                    : (selection) =>
                        setDialogState(() => increase = selection.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: quantityController,
                keyboardType: TextInputType.number,
                decoration:
                    InputDecoration(labelText: buyoraText(context, 'Quantity')),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonController,
                textCapitalization: TextCapitalization.sentences,
                decoration:
                    InputDecoration(labelText: buyoraText(context, 'Reason')),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
              child: Text(buyoraText(context, 'Cancel')),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final amount = int.tryParse(quantityController.text);
                      if (amount == null ||
                          amount < 1 ||
                          reasonController.text.trim().length < 3) {
                        setDialogState(() =>
                            error = 'Enter a positive quantity and a reason.');
                        return;
                      }
                      setDialogState(() {
                        isSaving = true;
                        error = null;
                      });
                      try {
                        await SupabaseConfig.client
                            .rpc('adjust_stock', params: {
                          'p_product_id': product.id,
                          'p_delta': increase ? amount : -amount,
                          'p_reason': reasonController.text.trim(),
                        });
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext, amount);
                        }
                      } on PostgrestException catch (exception) {
                        setDialogState(() {
                          isSaving = false;
                          error = exception.message;
                        });
                      } catch (exception) {
                        setDialogState(() {
                          isSaving = false;
                          error = 'Stock could not be updated: $exception';
                        });
                      }
                    },
              child: Text(isSaving ? 'Saving…' : 'Save adjustment'),
            ),
          ],
        ),
      ),
    );
    quantityController.dispose();
    reasonController.dispose();
    if (delta != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                '${buyoraText(context, 'Stock updated for')} ${buyoraProductName(context, product.title)}.')),
      );
    }
  }

  Future<void> _showHistory(BuildContext context, ProductModel product) async {
    final logs = watchTable('inventory_logs',
        orderBy: 'createdAt', descending: true, limit: 50);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.75,
        child: Column(
          children: [
            ListTile(
                title: Text(
                    '${buyoraText(context, 'Stock history')} · ${buyoraProductName(context, product.title)}')),
            Expanded(
              child: StreamBuilder<DataSnapshot>(
                stream: logs,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                        child: Text(buyoraText(
                            context, 'Could not load stock history.')));
                  }
                  final entries = snapshot.data?.docs
                          .where((entry) =>
                              entry.data()['productId'] == product.id)
                          .toList() ??
                      const [];
                  if (entries.isEmpty) {
                    return Center(
                        child: Text(buyoraText(
                            context, 'No inventory updates recorded.')));
                  }
                  return ListView.builder(
                    itemCount: entries.length,
                    itemBuilder: (context, index) {
                      final data = entries[index].data();
                      final change =
                          (data['quantityChange'] as num?)?.toInt() ?? 0;
                      return ListTile(
                        leading: Icon(
                            change >= 0
                                ? Icons.add_circle_outline
                                : Icons.remove_circle_outline,
                            color: change >= 0
                                ? AppTheme.primary
                                : const Color(0xFFD94F45)),
                        title: Text(
                            '${change >= 0 ? '+' : ''}$change · ${data['reason'] ?? 'adjustment'}'),
                        subtitle: Text(_date(data['createdAt'])),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InventoryProduct extends StatelessWidget {
  const _InventoryProduct(
      {required this.product, required this.onAdjust, required this.onHistory});

  final ProductModel product;
  final VoidCallback onAdjust;
  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) {
    final low = product.stock <= _InventoryScreenState.lowStockThreshold;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: (low ? const Color(0xFFD94F45) : AppTheme.primary)
              .withValues(alpha: 0.12),
          child: Icon(
              low ? Icons.warning_amber_rounded : Icons.inventory_2_outlined,
              color: low ? const Color(0xFFD94F45) : AppTheme.primary),
        ),
        title: Text(buyoraProductName(context, product.title),
            maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
            '${product.stock} in stock${product.stock == 0 ? ' · Out of stock' : ''}'),
        trailing: PopupMenuButton<String>(
          onSelected: (value) => value == 'adjust' ? onAdjust() : onHistory(),
          itemBuilder: (context) => [
            PopupMenuItem(
                value: 'adjust',
                child: Text(buyoraText(context, 'Adjust stock'))),
            PopupMenuItem(
                value: 'history',
                child: Text(buyoraText(context, 'View history'))),
          ],
        ),
      ),
    );
  }
}

class _InventoryMessage extends StatelessWidget {
  const _InventoryMessage({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Center(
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
      );
}

String _date(Object? value) {
  final date = value is DateTime ? value : DateTime.tryParse('$value');
  if (date == null) return 'Just now';
  return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}
