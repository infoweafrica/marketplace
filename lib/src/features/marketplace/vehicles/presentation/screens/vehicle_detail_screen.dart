import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/theme.dart';
import '../../domain/entities/vehicle.dart';
import '../providers/vehicle_provider.dart';

class VehicleDetailScreen extends ConsumerWidget {
  final String vehicleId;
  const VehicleDetailScreen({super.key, required this.vehicleId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicleAsync = ref.watch(vehicleDetailProvider(vehicleId));
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/vehicles'),
        ),
        title: const Text('Vehicle Details'),
      ),
      body: vehicleAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (vehicle) {
          if (vehicle == null) {
            return const Center(child: Text('Vehicle not found'));
          }
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (vehicle.imageUrls.isNotEmpty)
                  SizedBox(
                    height: 260,
                    child: PageView(
                      children: vehicle.imageUrls
                          .map((url) => CachedNetworkImage(
                                imageUrl: url,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                errorWidget: (_, __, ___) => Container(
                                  color: const Color(0xFFE8F0E4),
                                  child: const Icon(Icons.directions_car, size: 48, color: Color(0xFFA0B89A)),
                                ),
                              ))
                          .toList(),
                    ),
                  )
                else
                  Container(
                    height: 260,
                    color: const Color(0xFFE8F0E4),
                    child: const Icon(Icons.directions_car, size: 48, color: Color(0xFFA0B89A)),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle.title.isNotEmpty ? vehicle.title : '${vehicle.make} ${vehicle.model}',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${vehicle.currency} ${vehicle.price.toStringAsFixed(0)}${vehicle.isNegotiable ? ' (negotiable)' : ''}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: WeAfricaTheme.accentDark),
                      ),
                      const SizedBox(height: 16),
                      _specGrid(vehicle),
                      if (vehicle.description.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text('Description', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(vehicle.description),
                      ],
                      const SizedBox(height: 16),
                      const Text('Seller', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(vehicle.sellerName.isNotEmpty ? vehicle.sellerName : 'WeAfrica Seller'),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => _showInquiryDialog(context, ref, vehicle.id),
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

  Widget _specGrid(Vehicle vehicle) {
    final specs = <String, String>{
      'Make': vehicle.make,
      'Model': vehicle.model,
      if (vehicle.year > 0) 'Year': vehicle.year.toString(),
      if (vehicle.mileageKm > 0) 'Mileage': '${vehicle.mileageKm} km',
      'Condition': vehicle.condition,
      if (vehicle.transmission.isNotEmpty) 'Transmission': vehicle.transmission,
      if (vehicle.fuelType.isNotEmpty) 'Fuel Type': vehicle.fuelType,
      if (vehicle.bodyType.isNotEmpty) 'Body Type': vehicle.bodyType,
      if (vehicle.color.isNotEmpty) 'Color': vehicle.color,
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

  void _showInquiryDialog(BuildContext context, WidgetRef ref, String vehicleId) {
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
                await ref.read(vehicleRepositoryProvider).sendInquiry({
                  'vehicle_id': vehicleId,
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
