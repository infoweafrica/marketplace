import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:weafrica_marketplace/src/theme.dart';
import '../../domain/entities/vehicle.dart';

/// Card for a dealer-listed vehicle (public.vehicles table) — visually
/// consistent with ProductCard but built for Vehicle's own fields
/// (make/model/year) instead of forcing it through the Product entity.
class VehicleCard extends StatelessWidget {
  final Vehicle vehicle;
  final VoidCallback? onTap;

  const VehicleCard({super.key, required this.vehicle, this.onTap});

  @override
  Widget build(BuildContext context) {
    final imageUrl = vehicle.imageUrls.isNotEmpty ? vehicle.imageUrls.first : null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(WeAfricaTheme.rMd),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(WeAfricaTheme.rMd),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  imageUrl != null
                      ? CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          placeholder: (_, __) => Container(color: Colors.grey.shade100),
                          errorWidget: (_, __, ___) => Container(
                            color: const Color(0xFFE8F0E4),
                            child: const Icon(Icons.directions_car, size: 32, color: Color(0xFFA0B89A)),
                          ),
                        )
                      : Container(
                          color: const Color(0xFFE8F0E4),
                          child: const Icon(Icons.directions_car, size: 32, color: Color(0xFFA0B89A)),
                        ),
                  if (vehicle.isFeatured)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade700,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('Featured', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vehicle.title.isNotEmpty ? vehicle.title : '${vehicle.make} ${vehicle.model}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${vehicle.year > 0 ? '${vehicle.year} · ' : ''}${vehicle.mileageKm > 0 ? '${vehicle.mileageKm}km' : vehicle.condition}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${vehicle.currency} ${vehicle.price.toStringAsFixed(0)}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: WeAfricaTheme.accentDark),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
