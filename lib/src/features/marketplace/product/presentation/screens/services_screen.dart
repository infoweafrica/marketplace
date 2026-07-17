import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/shared_widgets/listing_recommendation_bar.dart';
import 'package:weafrica_marketplace/src/features/marketplace/services/presentation/providers/service_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/services/domain/entities/service_entities.dart';

/// Real bookable services (not generic product listings) — browses
/// service_listings directly, so what shows here can actually be booked
/// with a date/time, not just messaged about.
class ServicesScreen extends ConsumerWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servicesAsync = ref.watch(publicServiceListingsProvider(null));

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Services'),
        actions: [
          IconButton(
            icon: const Icon(Icons.storefront_outlined),
            tooltip: 'Offer a service',
            onPressed: () => context.push('/services/my-listings'),
          ),
        ],
      ),
      body: servicesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading services: $e')),
        data: (services) {
          if (services.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('No services available yet'),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Offer a Service'),
                    onPressed: () => context.push('/services/my-listings'),
                  ),
                ],
              ),
            );
          }
          return Column(
            children: [
              const ListingRecommendationBar(
                categoryLabel: 'Services',
                targetType: 'service',
                seeAllRoute: '/services',
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: services.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemBuilder: (context, index) => _ServiceCard(listing: services[index]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final ServiceListing listing;
  const _ServiceCard({required this.listing});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/services/${listing.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                child: Text(ServiceTypes.labelFor(listing.category), style: const TextStyle(fontSize: 11, color: Colors.blue, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 8),
              Text(listing.title, style: const TextStyle(fontWeight: FontWeight.w700), maxLines: 2, overflow: TextOverflow.ellipsis),
              const Spacer(),
              Text(
                '${listing.currency} ${listing.price.toStringAsFixed(0)}${listing.priceType == 'hourly' ? '/hr' : ''}',
                style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.green),
              ),
              if (listing.location.isNotEmpty)
                Text(listing.location, style: TextStyle(fontSize: 12, color: Colors.grey[600]), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}
