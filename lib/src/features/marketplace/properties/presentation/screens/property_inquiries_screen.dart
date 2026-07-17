import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../domain/entities/property.dart';
import '../providers/property_provider.dart';

/// Agent reviews inquiries for a specific property listing
class PropertyInquiriesScreen extends ConsumerStatefulWidget {
  final String propertyId;
  final String propertyTitle;
  const PropertyInquiriesScreen({
    super.key,
    required this.propertyId,
    required this.propertyTitle,
  });
  @override
  ConsumerState<PropertyInquiriesScreen> createState() =>
      _PropertyInquiriesScreenState();
}

class _PropertyInquiriesScreenState extends ConsumerState<PropertyInquiriesScreen> {
  String _filter = 'all'; // all, pending, replied, scheduled_viewing, closed

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final async = ref.watch(propertyInquiriesProvider(widget.propertyId));

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: Text(widget.propertyTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(propertyInquiriesProvider(widget.propertyId)),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterRow(theme),
          Expanded(
            child: async.when(
              data: (inquiries) {
                final filtered = _filter == 'all'
                    ? inquiries
                    : inquiries.where((i) => i.status == _filter).toList();
                if (filtered.isEmpty) {
                  return const Center(child: Text('No inquiries yet'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (ctx, i) {
                    final inq = filtered[i];
                    final st = inq.status;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: _pipeColor(st).withValues(alpha: 0.15),
                        child: Icon(_pipeIcon(st), color: _pipeColor(st), size: 20),
                      ),
                      title: Text(
                        inq.buyerName.isNotEmpty ? inq.buyerName : 'Buyer',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (inq.message.isNotEmpty)
                            Text(inq.message, maxLines: 2, style: const TextStyle(fontSize: 11)),
                          if (inq.offerPrice != null)
                            Text(
                              'Offer: ${inq.offerPrice!.toStringAsFixed(0)}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          Text(
                            'Received: ${_fmt(inq.createdAt)}',
                            style: const TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _pipeChip(st),
                          const SizedBox(width: 4),
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert, size: 18),
                            onSelected: (act) => _handleAction(inq, act),
                            itemBuilder: (_) => [
                              if (st == 'pending')
                                const PopupMenuItem(value: 'replied', child: Text('Mark Replied')),
                              if (st == 'pending' || st == 'replied')
                                const PopupMenuItem(value: 'scheduled_viewing', child: Text('Schedule Viewing')),
                              if (st != 'closed')
                                const PopupMenuItem(value: 'closed', child: Text('Close')),
                            ],
                          ),
                        ],
                      ),
                      onTap: () => _showInquiryDetail(inq),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow(ThemeData theme) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _filterChip('All', 'all'),
          const SizedBox(width: 6),
          _filterChip('Pending', 'pending'),
          const SizedBox(width: 6),
          _filterChip('Replied', 'replied'),
          const SizedBox(width: 6),
          _filterChip('Scheduled', 'scheduled_viewing'),
          const SizedBox(width: 6),
          _filterChip('Closed', 'closed'),
        ],
      ),
    ),
  );

  Widget _filterChip(String label, String value) => FilterChip(
    label: Text(label, style: const TextStyle(fontSize: 11)),
    selected: _filter == value,
    onSelected: (_) => setState(() => _filter = value),
  );

  Future<void> _handleAction(PropertyInquiry inq, String action) async {
    try {
      await ref.read(propertyRepositoryProvider).updateInquiryStatus(inq.id, action);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${inq.buyerName.isNotEmpty ? inq.buyerName : 'Buyer'} → ${action.replaceAll('_', ' ')}'),
          backgroundColor: Colors.green,
        ),
      );
      ref.invalidate(propertyInquiriesProvider(widget.propertyId));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update status: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _callBuyer(String phone) async {
    final uri = Uri.tryParse('tel:$phone');
    if (uri == null) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not start call.')),
      );
    }
  }

  void _showInquiryDetail(PropertyInquiry inq) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(inq.buyerName.isNotEmpty ? inq.buyerName : 'Buyer'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (inq.buyerPhone.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.phone),
                  title: Text(inq.buyerPhone),
                  dense: true,
                  trailing: const Icon(Icons.call, size: 16),
                  onTap: () => _callBuyer(inq.buyerPhone),
                ),
              if (inq.offerPrice != null)
                ListTile(
                  leading: const Icon(Icons.local_offer),
                  title: Text('Offer: ${inq.offerPrice!.toStringAsFixed(0)}'),
                  dense: true,
                ),
              const Divider(),
              if (inq.message.isNotEmpty)
                Text(inq.message, style: const TextStyle(fontSize: 13)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          if (inq.status == 'pending')
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                _handleAction(inq, 'replied');
              },
              child: const Text('Mark Replied'),
            ),
        ],
      ),
    );
  }

  Color _pipeColor(String s) => switch (s) {
    'replied' => Colors.blue,
    'scheduled_viewing' => Colors.purple,
    'closed' => Colors.green,
    _ => Colors.grey,
  };
  IconData _pipeIcon(String s) => switch (s) {
    'replied' => Icons.reply,
    'scheduled_viewing' => Icons.event,
    'closed' => Icons.check_circle,
    _ => Icons.pending,
  };
  Widget _pipeChip(String s) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: _pipeColor(s).withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      s.replaceAll('_', ' '),
      style: TextStyle(color: _pipeColor(s), fontSize: 10, fontWeight: FontWeight.w600),
    ),
  );
  String _fmt(DateTime d) => '${d.day}/${d.month}/${d.year}';
}
