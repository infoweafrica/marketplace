import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_action_dialog.dart';

/// Product listing review: every product is created with is_available=false
/// until an admin approves it here. Without this screen, nothing a seller
/// posts ever becomes visible to buyers, no matter how it looks in the app.
class AdminProductsScreen extends ConsumerStatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  ConsumerState<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends ConsumerState<AdminProductsScreen> {
  String _filter = 'pending';
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminProductsProvider(null));

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Product Listings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(adminProductsProvider(null)),
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (items) {
          var filtered = items.where((p) {
            final status = p['moderation_status'] as String? ?? 'pending';
            if (_filter != 'all' && status != _filter) return false;
            if (_search.isNotEmpty) {
              final txt = '${p['name'] ?? ''} ${p['seller_name'] ?? ''}'.toLowerCase();
              if (!txt.contains(_search.toLowerCase())) return false;
            }
            return true;
          }).toList();

          final pendingCount = items.where((p) => (p['moderation_status'] as String? ?? 'pending') == 'pending').length;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: 'Search by name or seller...',
                          prefixIcon: const Icon(Icons.search, size: 20),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onChanged: (v) => setState(() => _search = v),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SegmentedButton<String>(
                  segments: [
                    const ButtonSegment(value: 'pending', label: Text('Pending', style: TextStyle(fontSize: 12))),
                    const ButtonSegment(value: 'approved', label: Text('Approved', style: TextStyle(fontSize: 12))),
                    const ButtonSegment(value: 'rejected', label: Text('Rejected', style: TextStyle(fontSize: 12))),
                    const ButtonSegment(value: 'all', label: Text('All', style: TextStyle(fontSize: 12))),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (v) => setState(() => _filter = v.first),
                ),
              ),
              if (pendingCount > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      '$pendingCount listing${pendingCount == 1 ? '' : 's'} waiting for review — buyers cannot see these yet.',
                      style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.w600, fontSize: 12),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(child: Text('No listings match this filter.'))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) => _productTile(filtered[i]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _productTile(Map<String, dynamic> p) {
    final id = p['id'] as String;
    final status = p['moderation_status'] as String? ?? 'pending';
    final images = (p['image_urls'] as List?)?.cast<String>() ?? const [];
    final statusColor = switch (status) {
      'approved' => Colors.green,
      'rejected' => Colors.red,
      _ => Colors.orange,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: images.isNotEmpty
                      ? Image.network(images.first, width: 56, height: 56, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(width: 56, height: 56, color: Colors.grey[200], child: const Icon(Icons.image_not_supported)))
                      : Container(width: 56, height: 56, color: Colors.grey[200], child: const Icon(Icons.inventory_2_outlined)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p['name'] as String? ?? 'Untitled', style: const TextStyle(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text('${p['category_name'] ?? p['category_id'] ?? ''} · by ${p['seller_name'] ?? 'Unknown'}',
                          style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                      Text('${p['currency'] ?? 'MWK'} ${p['price'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                  child: Text(status, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            if (status == 'pending') ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.close, size: 18, color: Colors.red),
                      label: const Text('Reject', style: TextStyle(color: Colors.red)),
                      onPressed: () => _reject(id),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Approve'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                      onPressed: () => _approve(id),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _approve(String id) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.approveProduct(id);
    ref.invalidate(adminProductsProvider(null));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Listing approved — now visible to buyers.'), backgroundColor: Colors.green),
      );
    }
  }

  void _reject(String id) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Reject Listing',
        icon: Icons.cancel,
        iconColor: Colors.red,
        confirmLabel: 'Reject',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.rejectProduct(id, ctrl.text);
          ref.invalidate(adminProductsProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
        },
        children: [
          TextField(
            controller: ctrl,
            decoration: const InputDecoration(labelText: 'Reason', hintText: 'e.g. Blurry photos, misleading price', border: OutlineInputBorder()),
            maxLines: 2,
          ),
        ],
      ),
    );
  }
}
