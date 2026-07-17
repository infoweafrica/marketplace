import '../entities/property.dart';

abstract class PropertyRepository {
  Future<List<Property>> getProperties({
    String? propertyType,
    String? listingType,
    int page = 1,
    int limit = 20,
  });
  Future<List<Property>> getAgentProperties(String agentId);
  Future<Property?> getPropertyById(String id);
  Future<Property> createPropertyListing(Map<String, dynamic> data);
  Future<void> updatePropertyListing(String id, Map<String, dynamic> data);
  Future<void> deletePropertyListing(String id);
  Future<List<PropertyInquiry>> getInquiriesForProperty(String propertyId);
  Future<List<PropertyInquiry>> getInquiriesByBuyer(String buyerId);
  Future<PropertyInquiry> sendInquiry(Map<String, dynamic> data);
  Future<void> updateInquiryStatus(String inquiryId, String status);
}
