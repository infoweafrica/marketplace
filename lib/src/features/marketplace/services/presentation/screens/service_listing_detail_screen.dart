import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/entities/service_entities.dart';
import '../providers/service_provider.dart';

class ServiceListingDetailScreen extends ConsumerWidget {
  final String listingId;
  const ServiceListingDetailScreen({super.key, required this.listingId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(serviceListingDetailProvider(listingId));

    return Scaffold(
      appBar: AppBar(title: const Text('Service Details')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (listing) {
          if (listing == null) {
            return const Center(child: Text('This listing is no longer available.'));
          }
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(listing.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(ServiceTypes.labelFor(listing.category), style: TextStyle(color: Colors.grey[600])),
                      const SizedBox(height: 12),
                      Text(
                        '${listing.currency} ${listing.price.toStringAsFixed(0)}'
                        '${listing.priceType == 'hourly' ? '/hr' : listing.priceType == 'daily' ? '/day' : ''}',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.green),
                      ),
                      if (listing.priceType == 'negotiable')
                        const Text('Price is negotiable', style: TextStyle(fontStyle: FontStyle.italic)),
                      const SizedBox(height: 16),
                      if (listing.location.isNotEmpty) ...[
                        Row(children: [
                          const Icon(Icons.location_on_outlined, size: 18),
                          const SizedBox(width: 4),
                          Text(listing.location),
                        ]),
                        const SizedBox(height: 16),
                      ],
                      const Text('Description', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(listing.description.isEmpty ? 'No description provided.' : listing.description),
                    ],
                  ),
                ),
              ),
              SafeArea(
                minimum: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () => context.push('/services/${listing.id}/book'),
                    child: const Text('Book Now', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
