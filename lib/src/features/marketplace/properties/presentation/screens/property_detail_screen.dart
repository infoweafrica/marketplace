import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/theme.dart';
import '../../domain/entities/property.dart';
import '../providers/property_provider.dart';

class PropertyDetailScreen extends ConsumerWidget {
  final String propertyId;
  const PropertyDetailScreen({super.key, required this.propertyId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final propertyAsync = ref.watch(propertyDetailProvider(propertyId));
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/property'),
        ),
        title: const Text('Property Details'),
      ),
      body: propertyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (property) {
          if (property == null) {
            return const Center(child: Text('Property not found'));
          }
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (property.imageUrls.isNotEmpty)
                  SizedBox(
                    height: 260,
                    child: PageView(
                      children: property.imageUrls
                          .map((url) => CachedNetworkImage(
                                imageUrl: url,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                errorWidget: (_, __, ___) => Container(
                                  color: const Color(0xFFE8F0E4),
                                  child: const Icon(Icons.home_work, size: 48, color: Color(0xFFA0B89A)),
                                ),
                              ))
                          .toList(),
                    ),
                  )
                else
                  Container(
                    height: 260,
                    color: const Color(0xFFE8F0E4),
                    child: const Icon(Icons.home_work, size: 48, color: Color(0xFFA0B89A)),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(property.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(
                        '${property.currency} ${property.price.toStringAsFixed(0)}'
                        '${property.isForRent ? '/month' : ''}'
                        '${property.isNegotiable ? ' (negotiable)' : ''}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: WeAfricaTheme.accentDark),
                      ),
                      const SizedBox(height: 16),
                      _specGrid(property),
                      if (property.amenities.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text('Amenities', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: property.amenities.map((a) => Chip(label: Text(a))).toList(),
                        ),
                      ],
                      if (property.description.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text('Description', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(property.description),
                      ],
                      const SizedBox(height: 16),
                      const Text('Agent', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(property.agentName.isNotEmpty ? property.agentName : 'WeAfrica Agent'),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => _showInquiryDialog(context, ref, property.id),
                          icon: const Icon(Icons.message_outlined),
                          label: const Text('Send Inquiry'),
                          style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _specGrid(Property property) {
    final specs = <String, String>{
      'Type': property.propertyType,
      'Listing': property.isForRent ? 'For Rent' : 'For Sale',
      if (property.bedrooms != null) 'Bedrooms': property.bedrooms.toString(),
      if (property.bathrooms != null) 'Bathrooms': property.bathrooms.toString(),
      if (property.sizeSqm != null) 'Size': '${property.sizeSqm} sqm',
      'Furnished': property.furnished ? 'Yes' : 'No',
      if (property.location.isNotEmpty) 'Location': property.location,
      if (property.area.isNotEmpty) 'Area': property.area,
    };
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: specs.entries
          .map((e) => SizedBox(
                width: 150,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.key, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                    Text(e.value, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
              ))
          .toList(),
    );
  }

  void _showInquiryDialog(BuildContext context, WidgetRef ref, String propertyId) {
    final messageCtrl = TextEditingController();
    final offerCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send Inquiry'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: messageCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Message', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: offerCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Your Offer (optional)', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final user = ref.read(currentUserProvider);
              if (user == null) {
                Navigator.pop(ctx);
                return;
              }
              try {
                await ref.read(propertyRepositoryProvider).sendInquiry({
                  'property_id': propertyId,
                  'buyer_id': user.uid,
                  'buyer_name': user.displayName ?? '',
                  'buyer_phone': user.phoneNumber,
                  'message': messageCtrl.text.trim(),
                  'offer_price': double.tryParse(offerCtrl.text.trim()),
                });
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Inquiry sent!'), backgroundColor: Colors.green),
                  );
                }
              } catch (e) {
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to send inquiry: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }
}
