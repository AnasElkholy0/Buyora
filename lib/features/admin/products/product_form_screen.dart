import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/product_model.dart';
import '../../../shared/widgets/language_toggle_button.dart';
import '../../../shared/utils/buyora_text.dart';
import '../../customer/products/product_repository.dart';
import 'admin_product_repository.dart';

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product});

  final ProductModel? product;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _repository = AdminProductRepository();
  late final Future<List<String>> _categories;
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _brand;
  late final TextEditingController _price;
  late final TextEditingController _discount;
  late final TextEditingController _stock;
  late String? _category;
  late bool _isFeatured;
  late bool _isActive;
  final List<XFile> _newImages = [];
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _categories = ProductRepository().getCategories();
    final product = widget.product;
    _title = TextEditingController(text: product?.title ?? '');
    _description = TextEditingController(text: product?.description ?? '');
    _brand = TextEditingController(text: product?.brand ?? '');
    _price = TextEditingController(text: product?.price.toString() ?? '');
    _discount = TextEditingController(
        text: product?.discountPercentage.toString() ?? '0');
    _stock = TextEditingController(text: product?.stock.toString() ?? '0');
    _category = product?.category.isEmpty == true ? null : product?.category;
    _isFeatured = product?.isFeatured ?? false;
    _isActive = product?.isActive ?? true;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _brand.dispose();
    _price.dispose();
    _discount.dispose();
    _stock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(buyoraText(context,
              widget.product == null ? 'Add product' : 'Edit product')),
          actions: const [LanguageToggleButton()],
        ),
        body: SafeArea(
          child: FutureBuilder<List<String>>(
            future: _categories,
            builder: (context, categoriesSnapshot) {
              if (categoriesSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final categories = [
                ...(categoriesSnapshot.data ?? const <String>[])
              ];
              if (_category != null && !categories.contains(_category)) {
                categories.add(_category!);
              }
              return Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _ImagesEditor(
                      existing: widget.product?.images ?? const [],
                      selected: _newImages,
                      onPick: _pickImages,
                    ),
                    const SizedBox(height: 22),
                    TextFormField(
                      controller: _title,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                          labelText: buyoraText(context, 'Product name')),
                      validator: (value) =>
                          value == null || value.trim().length < 2
                              ? 'Enter a product name.'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _description,
                      minLines: 3,
                      maxLines: 6,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                          labelText: buyoraText(context, 'Description')),
                      validator: (value) =>
                          value == null || value.trim().length < 5
                              ? 'Add a short product description.'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _brand,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                          labelText: buyoraText(context, 'Brand')),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue:
                          _category != null && categories.contains(_category)
                              ? _category
                              : null,
                      decoration: InputDecoration(
                          labelText: buyoraText(context, 'Category')),
                      items: [
                        for (final category in categories)
                          DropdownMenuItem(
                              value: category,
                              child:
                                  Text(buyoraCategoryName(context, category))),
                      ],
                      onChanged: (value) => setState(() => _category = value),
                      validator: (value) =>
                          value == null ? 'Choose a category.' : null,
                    ),
                    if (categoriesSnapshot.hasError || categories.isEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        buyoraText(context,
                            'Create a category before saving products.'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.error,
                            ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _price,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: InputDecoration(
                                labelText: buyoraText(context, 'Price (USD)')),
                            validator: (value) =>
                                _validateNumber(value, maximum: 1000000),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _discount,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: InputDecoration(
                                labelText: buyoraText(context, 'Discount %')),
                            validator: (value) =>
                                _validateNumber(value, maximum: 100),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _stock,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                          labelText: buyoraText(context, 'Stock quantity')),
                      validator: (value) {
                        final quantity = int.tryParse(value ?? '');
                        return quantity == null || quantity < 0
                            ? 'Enter a whole quantity of 0 or more.'
                            : null;
                      },
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(buyoraText(context, 'Featured product')),
                      value: _isFeatured,
                      onChanged: (value) => setState(() => _isFeatured = value),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title:
                          Text(buyoraText(context, 'Available in the store')),
                      value: _isActive,
                      onChanged: (value) => setState(() => _isActive = value),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(_error!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error)),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 52,
                      child: FilledButton(
                        onPressed:
                            _isSaving || categories.isEmpty ? null : _save,
                        child: _isSaving
                            ? const SizedBox.square(
                                dimension: 22,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(widget.product == null
                                ? 'Create product'
                                : 'Save changes'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

  Future<void> _pickImages() async {
    final images =
        await _picker.pickMultiImage(imageQuality: 88, maxWidth: 2000);
    if (images.isNotEmpty && mounted) setState(() => _newImages.addAll(images));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    final productId = widget.product?.id ?? _repository.newProductId();
    try {
      final uploaded = await _repository.uploadImages(productId, _newImages);
      final images = [...?widget.product?.images, ...uploaded];
      await _repository.saveProduct(
        id: productId,
        isNew: widget.product == null,
        data: {
          'id': productId,
          'title': _title.text.trim(),
          'description': _description.text.trim(),
          'brand': _brand.text.trim(),
          'category': _category,
          'price': double.parse(_price.text),
          'discountPercentage': double.parse(_discount.text),
          'stock': int.parse(_stock.text),
          'images': images,
          'thumbnail': images.isEmpty ? '' : images.first,
          'rating': widget.product?.rating ?? 0,
          'isFeatured': _isFeatured,
          'isActive': _isActive,
        },
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      setState(() => _error = 'Could not save product: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String? _validateNumber(String? value, {required double maximum}) {
    final number = double.tryParse(value ?? '');
    if (number == null || number < 0 || number > maximum) {
      return 'Enter a number from 0 to $maximum.';
    }
    return null;
  }
}

class _ImagesEditor extends StatelessWidget {
  const _ImagesEditor({
    required this.existing,
    required this.selected,
    required this.onPick,
  });

  final List<String> existing;
  final List<XFile> selected;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(buyoraText(context, 'Product images'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        )),
              ),
              OutlinedButton.icon(
                onPressed: onPick,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(buyoraText(context, 'Choose')),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 88,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final url in existing)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CachedNetworkImage(
                        imageUrl: url,
                        width: 88,
                        height: 88,
                        fit: BoxFit.cover,
                        errorWidget: (context, error, stack) =>
                            const _ImageFallback(),
                      ),
                    ),
                  ),
                for (final image in selected)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FutureBuilder<Uint8List>(
                      future: image.readAsBytes(),
                      builder: (context, snapshot) => ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: snapshot.hasData
                            ? Image.memory(snapshot.data!,
                                width: 88, height: 88, fit: BoxFit.cover)
                            : const _ImageFallback(),
                      ),
                    ),
                  ),
                if (existing.isEmpty && selected.isEmpty)
                  const SizedBox(
                      width: 88, height: 88, child: _ImageFallback()),
              ],
            ),
          ),
        ],
      );
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.image_outlined, color: AppTheme.primary),
      );
}
