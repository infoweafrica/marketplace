import '../entities/vehicle.dart';

abstract class VehicleRepository {
  Future<List<Vehicle>> getVehicles({
    String? make,
    String? bodyType,
    int page = 1,
    int limit = 20,
  });
  Future<List<Vehicle>> getDealerVehicles(String sellerId);
  Future<Vehicle?> getVehicleById(String id);
  Future<Vehicle> createVehicleListing(Map<String, dynamic> data);
  Future<void> updateVehicleListing(String id, Map<String, dynamic> data);
  Future<void> deleteVehicleListing(String id);
  Future<List<VehicleInquiry>> getInquiriesForVehicle(String vehicleId);
  Future<List<VehicleInquiry>> getInquiriesByBuyer(String buyerId);
  Future<VehicleInquiry> sendInquiry(Map<String, dynamic> data);
  Future<void> updateInquiryStatus(String inquiryId, String status);
}
