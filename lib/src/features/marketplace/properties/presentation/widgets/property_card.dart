import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:weafrica_marketplace/src/theme.dart';
import '../../domain/entities/property.dart';

/// Card for an agent-listed property (public.properties table) — visually
/// consistent with ProductCard but built for Property's own fields
/// (bedrooms/bathrooms/type) instead of forcing it through the Product entity.
class PropertyCard extends StatelessWidget {
  final Property property;
  final VoidCallback? onTap;

  const PropertyCard({super.key, required this.property, this.onTap});

  @override
  Widget build(BuildContext context) {
    final imageUrl = property.imageUrls.isNotEmpty ? property.imageUrls.first : null;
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
                            child: const Icon(Icons.home_work, size: 32, color: Color(0xFFA0B89A)),
                          ),
                        )
                      : Container(
                          color: const Color(0xFFE8F0E4),
                          child: const Icon(Icons.home_work, size: 32, color: Color(0xFFA0B89A)),
                        ),
                  Positioned(
                    left: 6,
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: property.isForRent ? Colors.blue.shade700 : Colors.green.shade700,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        property.isForRent ? 'For Rent' : 'For Sale',
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                      ),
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
                    property.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (property.bedrooms != null) '${property.bedrooms} bed',
                      if (property.bathrooms != null) '${property.bathrooms} bath',
                      if (property.bedrooms == null && property.bathrooms == null) property.propertyType,
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${property.currency} ${property.price.toStringAsFixed(0)}',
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
