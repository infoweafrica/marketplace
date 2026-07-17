import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/admin_provider.dart';

class AdminCategoriesScreen extends ConsumerStatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  ConsumerState<AdminCategoriesScreen> createState() =>
      _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends ConsumerState<AdminCategoriesScreen> {
  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(adminCategoriesProvider);
    final theme = Theme.of(context);

    return categoriesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text('Error: $e'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => ref.invalidate(adminCategoriesProvider),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
      data: (categories) {
        return Stack(
          children: [
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Text(
                      'Categories (${categories.length})',
                      style: theme.textTheme.titleSmall,
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.refresh, size: 20),
                      onPressed: () => ref.invalidate(adminCategoriesProvider),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...categories.map((cat) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Icon(
                          _categoryIcon(cat['name'] as String? ?? ''),
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      title: Text(
                        cat['name'] as String? ?? 'Unnamed',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Sort order: ${cat['sort_order'] ?? 0}  •  Products: ${cat['product_count'] ?? 0}',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) {
                          final id = cat['id'] as String;
                          if (action == 'edit') {
                            _showEditDialog(cat);
                          } else if (action == 'delete') {
                            _confirmDelete(id, cat['name'] as String? ?? '');
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: ListTile(
                              leading: Icon(Icons.edit),
                              title: Text('Edit'),
                              dense: true,
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: ListTile(
                              leading: const Icon(
                                Icons.delete,
                                color: Colors.red,
                              ),
                              title: const Text(
                                'Delete',
                                style: TextStyle(color: Colors.red),
                              ),
                              dense: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
            Positioned(
              bottom: 16,
              right: 16,
              child: FloatingActionButton.extended(
                heroTag: 'createCategory',
                icon: const Icon(Icons.add),
                label: const Text('Add Category'),
                onPressed: _showCreateDialog,
              ),
            ),
          ],
        );
      },
    );
  }

  IconData _categoryIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('phone') || lower.contains('electronic')) {
      return Icons.phone_android;
    }
    if (lower.contains('fashion') || lower.contains('cloth')) {
      return Icons.checkroom;
    }
    if (lower.contains('food') || lower.contains('agriculture')) {
      return Icons.restaurant;
    }
    if (lower.contains('vehicle') || lower.contains('car')) {
      return Icons.directions_car;
    }
    if (lower.contains('property') || lower.contains('home')) {
      return Icons.home;
    }
    if (lower.contains('job') || lower.contains('service')) {
      return Icons.work;
    }
    if (lower.contains('health') || lower.contains('beauty')) {
      return Icons.spa;
    }
    if (lower.contains('baby') || lower.contains('kid')) {
      return Icons.child_care;
    }
    if (lower.contains('pet')) {
      return Icons.pets;
    }
    if (lower.contains('event')) {
      return Icons.event;
    }
    if (lower.contains('education') || lower.contains('train')) {
      return Icons.school;
    }
    if (lower.contains('financial') || lower.contains('finance')) {
      return Icons.account_balance;
    }
    if (lower.contains('tourism') || lower.contains('travel')) {
      return Icons.flight;
    }
    if (lower.contains('construction')) {
      return Icons.construction;
    }
    if (lower.contains('mining')) {
      return Icons.diamond;
    }
    if (lower.contains('repair') || lower.contains('technician')) {
      return Icons.build;
    }
    if (lower.contains('freelance')) {
      return Icons.laptop;
    }
    if (lower.contains('ngo') || lower.contains('community')) {
      return Icons.groups;
    }
    return Icons.category;
  }

  void _showCreateDialog() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final sortCtrl = TextEditingController(text: '0');
    final iconCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Category'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Category Name',
                  hintText: 'e.g. Electronics',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  hintText: 'Brief description',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: sortCtrl,
                decoration: const InputDecoration(
                  labelText: 'Sort Order',
                  hintText: '0',
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: iconCtrl,
                decoration: const InputDecoration(
                  labelText: 'Icon URL (optional)',
                  hintText: 'https://...',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;

              await ref.read(adminRepositoryProvider).createCategory({
                'name': name,
                'description': descCtrl.text.trim().isEmpty
                    ? null
                    : descCtrl.text.trim(),
                'sort_order': int.tryParse(sortCtrl.text) ?? 0,
                'icon_url': iconCtrl.text.trim().isEmpty
                    ? null
                    : iconCtrl.text.trim(),
                'product_count': 0,
              });

              if (ctx.mounted) Navigator.pop(ctx);
              ref.invalidate(adminCategoriesProvider);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(Map<String, dynamic> cat) {
    final nameCtrl = TextEditingController(text: cat['name'] as String? ?? '');
    final descCtrl = TextEditingController(
      text: cat['description'] as String? ?? '',
    );
    final sortCtrl = TextEditingController(
      text: (cat['sort_order'] ?? 0).toString(),
    );
    final iconCtrl = TextEditingController(
      text: cat['icon_url'] as String? ?? '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Category'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Category Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: sortCtrl,
                decoration: const InputDecoration(labelText: 'Sort Order'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: iconCtrl,
                decoration: const InputDecoration(
                  labelText: 'Icon URL (optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;

              await ref
                  .read(adminRepositoryProvider)
                  .updateCategory(cat['id'] as String, {
                    'name': name,
                    'description': descCtrl.text.trim().isEmpty
                        ? null
                        : descCtrl.text.trim(),
                    'sort_order': int.tryParse(sortCtrl.text) ?? 0,
                    'icon_url': iconCtrl.text.trim().isEmpty
                        ? null
                        : iconCtrl.text.trim(),
                  });

              if (ctx.mounted) Navigator.pop(ctx);
              ref.invalidate(adminCategoriesProvider);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(String id, String name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Category'),
        content: Text('Are you sure you want to delete "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await ref.read(adminRepositoryProvider).deleteCategory(id);
              if (ctx.mounted) Navigator.pop(ctx);
              ref.invalidate(adminCategoriesProvider);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
