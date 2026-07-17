import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../domain/entities/property.dart';
import '../../domain/repositories/property_repository.dart';

class PropertyRepositoryImpl implements PropertyRepository {
  final SupabaseDatabaseDataSource _supabase;

  PropertyRepositoryImpl(this._supabase);

  static const _properties = 'properties';
  static const _inquiries = 'property_inquiries';

  @override
  Future<List<Property>> getProperties({
    String? propertyType,
    String? listingType,
    int page = 1,
    int limit = 20,
  }) async {
    final filters = <String, String>{
      'moderation_status': 'eq.approved',
      'is_active': 'eq.true',
      'is_sold_or_rented': 'eq.false',
    };
    if (propertyType != null) filters['property_type'] = 'eq.$propertyType';
    if (listingType != null) filters['listing_type'] = 'eq.$listingType';
    final rows = await _supabase.fetch(
      _properties,
      filters: filters,
      orderBy: 'created_at.desc',
      limit: limit,
      offset: (page - 1) * limit,
    );
    return rows.map((r) => Property.fromJson(r)).toList();
  }

  @override
  Future<List<Property>> getAgentProperties(String agentId) async {
    final rows = await _supabase.fetch(
      _properties,
      filters: {'agent_id': 'eq.$agentId', 'is_active': 'eq.true'},
      orderBy: 'created_at.desc',
    );
    return rows.map((r) => Property.fromJson(r)).toList();
  }

  @override
  Future<Property?> getPropertyById(String id) async {
    final row = await _supabase.fetchOne(_properties, id);
    return row != null ? Property.fromJson(row) : null;
  }

  @override
  Future<Property> createPropertyListing(Map<String, dynamic> data) async {
    final row = await _supabase.insert(_properties, {
      'currency': 'MWK',
      ...data,
      'moderation_status': 'pending',
      'is_active': true,
      'is_sold_or_rented': false,
      'is_featured': false,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });
    return Property.fromJson(row);
  }

  @override
  Future<void> updatePropertyListing(String id, Map<String, dynamic> data) async {
    await _supabase.update(_properties, id, {
      ...data,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> deletePropertyListing(String id) async {
    await _supabase.update(_properties, id, {'is_active': false});
  }

  @override
  Future<List<PropertyInquiry>> getInquiriesForProperty(String propertyId) async {
    final rows = await _supabase.fetch(
      _inquiries,
      filters: {'property_id': 'eq.$propertyId'},
      orderBy: 'created_at.desc',
    );
    return rows.map((r) => PropertyInquiry.fromJson(r)).toList();
  }

  @override
  Future<List<PropertyInquiry>> getInquiriesByBuyer(String buyerId) async {
    final rows = await _supabase.fetch(
      _inquiries,
      filters: {'buyer_id': 'eq.$buyerId'},
      orderBy: 'created_at.desc',
    );
    return rows.map((r) => PropertyInquiry.fromJson(r)).toList();
  }

  @override
  Future<PropertyInquiry> sendInquiry(Map<String, dynamic> data) async {
    final row = await _supabase.insert(_inquiries, {
      ...data,
      'created_at': DateTime.now().toIso8601String(),
    });
    return PropertyInquiry.fromJson(row);
  }

  @override
  Future<void> updateInquiryStatus(String inquiryId, String status) async {
    await _supabase.update(_inquiries, inquiryId, {'status': status});
  }
}
