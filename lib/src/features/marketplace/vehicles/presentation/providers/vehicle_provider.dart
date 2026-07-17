import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/repositories/vehicle_repository.dart';
import '../../data/repositories/vehicle_repository_impl.dart';

final vehicleRepositoryProvider = Provider<VehicleRepository>((ref) {
  return VehicleRepositoryImpl(SupabaseDatabaseDataSource(dio: Dio()));
});

final vehiclesProvider = FutureProvider.autoDispose<List<Vehicle>>((ref) {
  return ref.watch(vehicleRepositoryProvider).getVehicles();
});

final dealerVehiclesProvider =
    FutureProvider.family<List<Vehicle>, String>((ref, sellerId) {
  return ref.watch(vehicleRepositoryProvider).getDealerVehicles(sellerId);
});

final vehicleDetailProvider =
    FutureProvider.family<Vehicle?, String>((ref, id) {
  return ref.watch(vehicleRepositoryProvider).getVehicleById(id);
});

final vehicleInquiriesProvider =
    FutureProvider.family<List<VehicleInquiry>, String>((ref, vehicleId) {
  return ref.watch(vehicleRepositoryProvider).getInquiriesForVehicle(vehicleId);
});

final vehicleInquiriesByBuyerProvider =
    FutureProvider.family<List<VehicleInquiry>, String>((ref, buyerId) {
  return ref.watch(vehicleRepositoryProvider).getInquiriesByBuyer(buyerId);
});
