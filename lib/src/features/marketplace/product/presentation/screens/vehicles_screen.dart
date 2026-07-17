import 'package:weafrica_marketplace/src/shared_widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:weafrica_marketplace/src/shared_widgets/listing_recommendation_bar.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/presentation/providers/vehicle_provider.dart';
import '../../../vehicles/presentation/widgets/vehicle_card.dart';
import '../../domain/entities/product.dart';
import '../providers/product_provider.dart';

class VehiclesScreen extends ConsumerWidget {
  const VehiclesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(
      productsProvider(
        const ProductFilter(
          categoryId: 'vehicles',
          limit: 50,
          sortBy: 'newest',
        ),
      ),
    );
    // Dealer-listed vehicles (public.vehicles table) are a separate, richer
    // data source from generic products with categoryId='vehicles' — merged
    // here rather than replacing the generic feed, so existing sellers who
    // listed a car as a plain product don't lose visibility.
    final dealerVehiclesAsync = ref.watch(vehiclesProvider);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Vehicles'),
      ),
      body: productsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading vehicles: $e')),
        data: (products) {
          final dealerVehicles = dealerVehiclesAsync.valueOrNull ?? const [];
          if (products.isEmpty && dealerVehicles.isEmpty) {
            return const Center(child: Text('No vehicles available'));
          }
          final items = <_VehicleListItem>[
            ...products.map(_VehicleListItem.product),
            ...dealerVehicles.map(_VehicleListItem.dealer),
          ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

          return Column(
            children: [
              const ListingRecommendationBar(
                categoryLabel: 'Vehicles',
                targetType: 'vehicle',
                seeAllRoute: '/vehicles',
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: items.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.72,
                  ),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    if (item.product != null) {
                      final product = item.product!;
                      return ProductCard(
                        product: product,
                        onTap: () => context.push('/product/${product.id}'),
                      );
                    }
                    final vehicle = item.vehicle!;
                    return VehicleCard(
                      vehicle: vehicle,
                      onTap: () => context.push('/vehicles/${vehicle.id}'),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _VehicleListItem {
  final Product? product;
  final Vehicle? vehicle;
  final DateTime createdAt;

  _VehicleListItem._(this.product, this.vehicle, this.createdAt);

  factory _VehicleListItem.product(Product p) => _VehicleListItem._(p, null, p.createdAt);
  factory _VehicleListItem.dealer(Vehicle v) => _VehicleListItem._(null, v, v.createdAt);
}
