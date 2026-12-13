import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/supabase_client.dart';
import '../../../core/services/supabase_data.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/entrance_animation.dart';
import '../../../shared/widgets/language_toggle_button.dart';
import '../../../shared/utils/buyora_text.dart';

class CategoryManagementScreen extends StatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  State<CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<CategoryManagementScreen> {
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(buyoraText(context, 'Categories')),
            actions: const [LanguageToggleButton()]),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _editCategory(context),
          icon: const Icon(Icons.add_rounded),
          label: Text(buyoraText(context, 'Add category')),
        ),
        body: StreamBuilder<DataSnapshot>(
          stream: watchTable('categories', orderBy: 'name'),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return const _CategoryMessage(
                title: 'Categories unavailable',
                subtitle:
                    'Check the Supabase project and administrator permissions.',
              );
            }
            final categories = snapshot.data?.docs ?? const [];
            if (categories.isEmpty) {
              return const _CategoryMessage(
                title: 'No categories yet',
                subtitle: 'Add a category before creating products.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
              itemCount: categories.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final doc = categories[index];
                final data = doc.data();
                final imageUrl = data['imageUrl'] as String? ?? '';
                return EntranceAnimation(
                  delay: Duration(milliseconds: (index < 6 ? index : 6) * 42),
                  child: Card(
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: imageUrl.isEmpty
                              ? const _CategoryImageFallback()
                              : CachedNetworkImage(
                                  imageUrl: imageUrl,
                                  fit: BoxFit.cover,
                                  errorWidget: (context, url, error) =>
                                      const _CategoryImageFallback(),
                                ),
                        ),
                      ),
                      title: Text(buyoraCategoryName(
                        context,
                        data['slug'] as String? ??
                            data['name'] as String? ??
                            doc.id,
                      )),
                      subtitle: Text(
                          data['isActive'] == true ? 'Active' : 'Inactive'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch.adaptive(
                            value: data['isActive'] == true,
                            onChanged: (_) => _toggleActive(doc.id, data),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (value) async {
                              if (value == 'edit') {
                                _editCategory(context, id: doc.id, data: data);
                              } else {
                                await _deleteCategory(context, doc.id, data);
                              }
                            },
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                  value: 'edit',
                                  child: Text(buyoraText(context, 'Edit'))),
                              PopupMenuItem(
                                  value: 'delete',
                                  child: Text(buyoraText(context, 'Delete'))),
                            ],
                          ),
                        ],
                      ),
                      onTap: () =>
                          _editCategory(context, id: doc.id, data: data),
                    ),
                  ),
                );
              },
            );
          },
        ),
      );

  Future<void> _editCategory(
    BuildContext context, {
    String? id,
    Map<String, dynamic>? data,
  }) async {
    final nameController =
        TextEditingController(text: data?['name'] as String? ?? '');
    XFile? selectedImage;
    var isActive = data?['isActive'] as bool? ?? true;
    var isSaving = false;
    String? error;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(id == null ? 'Add category' : 'Edit category'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                      labelText: buyoraText(context, 'Category name')),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: isSaving
                      ? null
                      : () async {
                          selectedImage = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            imageQuality: 88,
                          );
                          setDialogState(() {});
                        },
                  icon: const Icon(Icons.image_outlined),
                  label: Text(selectedImage?.name ??
                      ((data?['imageUrl'] as String?)?.isNotEmpty == true
                          ? 'Replace category image'
                          : 'Choose category image')),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: isActive,
                  title: Text(buyoraText(context, 'Active')),
                  onChanged: (value) => setDialogState(() => isActive = value),
                ),
                if (error != null)
                  Text(error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
              ],
            ),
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
                      final name = nameController.text.trim();
                      if (name.length < 2) {
                        setDialogState(() => error = 'Enter a category name.');
                        return;
                      }
                      setDialogState(() {
                        isSaving = true;
                        error = null;
                      });
                      try {
                        final slug = id ?? _slug(name);
                        var imageUrl = data?['imageUrl'] as String? ?? '';
                        if (selectedImage != null) {
                          final storage = SupabaseConfig.client.storage
                              .from('product-images');
                          final path =
                              'categories/$slug/${DateTime.now().microsecondsSinceEpoch}_${selectedImage!.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}';
                          final bytes = await selectedImage!.readAsBytes();
                          await storage.uploadBinary(
                            path,
                            bytes,
                            fileOptions: FileOptions(
                                contentType: _contentType(selectedImage!.name)),
                          );
                          imageUrl = storage.getPublicUrl(path);
                        }
                        await SupabaseConfig.client.from('categories').upsert({
                          'name': name,
                          'slug': slug,
                          'image_url': imageUrl,
                          'is_active': isActive,
                          'updated_at':
                              DateTime.now().toUtc().toIso8601String(),
                          if (id == null)
                            'created_at':
                                DateTime.now().toUtc().toIso8601String(),
                        }, onConflict: 'slug');
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                      } catch (exception) {
                        setDialogState(() {
                          isSaving = false;
                          error = 'Could not save category: $exception';
                        });
                      }
                    },
              child: Text(isSaving ? 'Saving…' : 'Save'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
  }

  Future<void> _toggleActive(String id, Map<String, dynamic> data) =>
      SupabaseConfig.client.from('categories').update({
        'is_active': data['isActive'] != true,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('slug', id);

  Future<void> _deleteCategory(
    BuildContext context,
    String id,
    Map<String, dynamic> data,
  ) async {
    final product = await SupabaseConfig.client
        .from('products')
        .select('id')
        .eq('category', id)
        .limit(1);
    if (!context.mounted) return;
    if (product.isNotEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(buyoraText(context,
                  'Reassign or remove products before deleting this category.'))),
        );
      }
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(buyoraText(context, 'Delete category?')),
        content: Text('“${data['name'] ?? id}” will be removed.'),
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
    if (confirmed == true) {
      await SupabaseConfig.client.from('categories').delete().eq('slug', id);
    }
  }
}

String _slug(String value) => value
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

String _contentType(String filename) =>
    switch (filename.split('.').last.toLowerCase()) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };

class _CategoryImageFallback extends StatelessWidget {
  const _CategoryImageFallback();

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.category_outlined, color: AppTheme.primary),
      );
}

class _CategoryMessage extends StatelessWidget {
  const _CategoryMessage({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.category_outlined,
                size: 42, color: AppTheme.primary),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(subtitle, textAlign: TextAlign.center),
          ],
        ),
      );
}
