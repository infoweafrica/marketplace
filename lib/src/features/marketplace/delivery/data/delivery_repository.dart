import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../domain/entities/delivery_entities.dart';

class DeliveryRepository {
  final SupabaseDatabaseDataSource _supabase;
  static const _drivers = 'drivers';
  static const _deliveries = 'deliveries';

  DeliveryRepository(this._supabase);

  // ── Driver profile ────────────────────────────────────────────────────
  Future<DriverProfile?> getMyDriverProfile(String userId) async {
    final rows = await _supabase.fetch(_drivers, filters: {'user_id': 'eq.$userId'});
    if (rows.isEmpty) return null;
    return DriverProfile.fromJson(rows.first);
  }

  Future<DriverProfile> createOrUpdateDriverProfile(String userId, Map<String, dynamic> data) async {
    final existing = await getMyDriverProfile(userId);
    if (existing == null) {
      final row = await _supabase.insert(_drivers, {
        'country_code': 'MW',
        ...data,
        'user_id': userId,
      });
      return DriverProfile.fromJson(row);
    }
    final row = await _supabase.update(_drivers, existing.id, data);
    return DriverProfile.fromJson(row);
  }

  Future<void> setOnlineStatus(String driverId, bool isOnline) async {
    await _supabase.update(_drivers, driverId, {'is_online': isOnline});
  }

  // ── Deliveries ─────────────────────────────────────────────────────────
  /// Orders that need a driver and haven't been claimed yet — the open pool
  /// any active, online driver can pick from.
  Future<List<Delivery>> getAvailableDeliveries() async {
    final rows = await _supabase.fetch(_deliveries, filters: {
      'status': 'eq.pending',
      'driver_id': 'is.null',
    }, orderBy: 'created_at.desc');
    return rows.map(Delivery.fromJson).toList();
  }

  Future<List<Delivery>> getMyDeliveries(String driverId) async {
    final rows = await _supabase.fetch(_deliveries, filters: {'driver_id': 'eq.$driverId'}, orderBy: 'created_at.desc');
    return rows.map(Delivery.fromJson).toList();
  }

  Future<void> claimDelivery(String deliveryId, String driverId) async {
    await _supabase.update(_deliveries, deliveryId, {
      'driver_id': driverId,
      'status': 'accepted',
    });
  }

  Future<void> updateDeliveryStatus(String deliveryId, String status) async {
    await _supabase.update(_deliveries, deliveryId, {
      'status': status,
      if (status == 'delivered') 'delivered_at': DateTime.now().toIso8601String(),
    });
  }

  /// Called from checkout when a buyer picks driver delivery — creates the
  /// unclaimed delivery request that then shows up in the available pool.
  Future<Delivery> createDeliveryRequest(Map<String, dynamic> data) async {
    final row = await _supabase.insert(_deliveries, {
      'currency': 'MWK',
      ...data,
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });
    return Delivery.fromJson(row);
  }
}

final deliveryRepositoryProvider = Provider<DeliveryRepository>((ref) {
  return DeliveryRepository(SupabaseDatabaseDataSource(dio: Dio()));
});
