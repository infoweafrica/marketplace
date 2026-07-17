import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/repositories/vehicle_repository.dart';

class VehicleRepositoryImpl implements VehicleRepository {
  final SupabaseDatabaseDataSource _supabase;

  VehicleRepositoryImpl(this._supabase);

  static const _vehicles = 'vehicles';
  static const _inquiries = 'vehicle_inquiries';

  @override
  Future<List<Vehicle>> getVehicles({
    String? make,
    String? bodyType,
    int page = 1,
    int limit = 20,
  }) async {
    final filters = <String, String>{
      'moderation_status': 'eq.approved',
      'is_active': 'eq.true',
      'is_sold': 'eq.false',
    };
    if (make != null) filters['make'] = 'ilike.%$make%';
    if (bodyType != null) filters['body_type'] = 'eq.$bodyType';
    final rows = await _supabase.fetch(
      _vehicles,
      filters: filters,
      orderBy: 'created_at.desc',
      limit: limit,
      offset: (page - 1) * limit,
    );
    return rows.map((r) => Vehicle.fromJson(r)).toList();
  }

  @override
  Future<List<Vehicle>> getDealerVehicles(String sellerId) async {
    final rows = await _supabase.fetch(
      _vehicles,
      filters: {'seller_id': 'eq.$sellerId', 'is_active': 'eq.true'},
      orderBy: 'created_at.desc',
    );
    return rows.map((r) => Vehicle.fromJson(r)).toList();
  }

  @override
  Future<Vehicle?> getVehicleById(String id) async {
    final row = await _supabase.fetchOne(_vehicles, id);
    return row != null ? Vehicle.fromJson(row) : null;
  }

  @override
  Future<Vehicle> createVehicleListing(Map<String, dynamic> data) async {
    final row = await _supabase.insert(_vehicles, {
      'currency': 'MWK',
      ...data,
      'moderation_status': 'pending',
      'is_active': true,
      'is_sold': false,
      'is_featured': false,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });
    return Vehicle.fromJson(row);
  }

  @override
  Future<void> updateVehicleListing(String id, Map<String, dynamic> data) async {
    await _supabase.update(_vehicles, id, {
      ...data,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> deleteVehicleListing(String id) async {
    await _supabase.update(_vehicles, id, {'is_active': false});
  }

  @override
  Future<List<VehicleInquiry>> getInquiriesForVehicle(String vehicleId) async {
    final rows = await _supabase.fetch(
      _inquiries,
      filters: {'vehicle_id': 'eq.$vehicleId'},
      orderBy: 'created_at.desc',
    );
    return rows.map((r) => VehicleInquiry.fromJson(r)).toList();
  }

  @override
  Future<List<VehicleInquiry>> getInquiriesByBuyer(String buyerId) async {
    final rows = await _supabase.fetch(
      _inquiries,
      filters: {'buyer_id': 'eq.$buyerId'},
      orderBy: 'created_at.desc',
    );
    return rows.map((r) => VehicleInquiry.fromJson(r)).toList();
  }

  @override
  Future<VehicleInquiry> sendInquiry(Map<String, dynamic> data) async {
    final row = await _supabase.insert(_inquiries, {
      ...data,
      'created_at': DateTime.now().toIso8601String(),
    });
    return VehicleInquiry.fromJson(row);
  }

  @override
  Future<void> updateInquiryStatus(String inquiryId, String status) async {
    await _supabase.update(_inquiries, inquiryId, {'status': status});
  }
}
