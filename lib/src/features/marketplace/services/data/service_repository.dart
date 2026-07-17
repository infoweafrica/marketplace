import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../domain/entities/service_entities.dart';

class ServiceRepository {
  final SupabaseDatabaseDataSource _supabase;
  static const _profiles = 'service_profiles';
  static const _listings = 'service_listings';
  static const _bookings = 'service_bookings';

  ServiceRepository(this._supabase);

  // ── Provider profile ──────────────────────────────────────────────────
  Future<ServiceProfile?> getMyProfile(String userId) async {
    final rows = await _supabase.fetch(_profiles, filters: {'user_id': 'eq.$userId'});
    if (rows.isEmpty) return null;
    return ServiceProfile.fromJson(rows.first);
  }

  Future<ServiceProfile> createOrUpdateProfile(String userId, Map<String, dynamic> data) async {
    final existing = await getMyProfile(userId);
    if (existing == null) {
      final row = await _supabase.insert(_profiles, {...data, 'user_id': userId});
      return ServiceProfile.fromJson(row);
    }
    final row = await _supabase.update(_profiles, existing.id, data);
    return ServiceProfile.fromJson(row);
  }

  // ── Listings ───────────────────────────────────────────────────────────
  /// Public browse: only approved + active listings, so a listing pending
  /// review never appears to customers until an admin approves it.
  Future<List<ServiceListing>> getPublicListings({String? category, String? location, int limit = 50}) async {
    final filters = <String, String>{
      'is_active': 'eq.true',
      'moderation_status': 'eq.approved',
    };
    if (category != null) filters['category'] = 'eq.$category';
    if (location != null) filters['location'] = 'ilike.%$location%';
    final rows = await _supabase.fetch(_listings, filters: filters, orderBy: 'created_at.desc', limit: limit);
    return rows.map(ServiceListing.fromJson).toList();
  }

  Future<ServiceListing?> getListingById(String id) async {
    final row = await _supabase.fetchOne(_listings, id);
    if (row == null) return null;
    return ServiceListing.fromJson(row);
  }

  Future<List<ServiceListing>> getMyListings(String providerId) async {
    final rows = await _supabase.fetch(_listings, filters: {'provider_id': 'eq.$providerId'}, orderBy: 'created_at.desc');
    return rows.map(ServiceListing.fromJson).toList();
  }

  Future<ServiceListing> createListing(Map<String, dynamic> data) async {
    final row = await _supabase.insert(_listings, {
      ...data,
      'moderation_status': 'pending',
      'is_active': false,
    });
    return ServiceListing.fromJson(row);
  }

  Future<ServiceListing> updateListing(String id, Map<String, dynamic> data) async {
    final row = await _supabase.update(_listings, id, data);
    return ServiceListing.fromJson(row);
  }

  Future<void> deleteListing(String id) => _supabase.delete(_listings, id);

  // ── Bookings ───────────────────────────────────────────────────────────
  Future<ServiceBooking> createBooking(Map<String, dynamic> data) async {
    final row = await _supabase.insert(_bookings, {...data, 'status': 'pending'});
    return ServiceBooking.fromJson(row);
  }

  Future<List<ServiceBooking>> getBookingsAsCustomer(String customerId) async {
    final rows = await _supabase.fetch(_bookings, filters: {'customer_id': 'eq.$customerId'}, orderBy: 'created_at.desc');
    return rows.map(ServiceBooking.fromJson).toList();
  }

  Future<List<ServiceBooking>> getBookingsAsProvider(String providerId) async {
    final rows = await _supabase.fetch(_bookings, filters: {'provider_id': 'eq.$providerId'}, orderBy: 'created_at.desc');
    return rows.map(ServiceBooking.fromJson).toList();
  }

  Future<void> updateBookingStatus(String id, String status, {String? providerNotes}) async {
    await _supabase.update(_bookings, id, {
      'status': status,
      if (providerNotes != null) 'provider_notes': providerNotes,
    });
  }
}

final serviceRepositoryProvider = Provider<ServiceRepository>((ref) {
  return ServiceRepository(SupabaseDatabaseDataSource(dio: Dio()));
});
