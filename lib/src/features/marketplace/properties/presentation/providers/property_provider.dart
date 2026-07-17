import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../domain/entities/property.dart';
import '../../domain/repositories/property_repository.dart';
import '../../data/repositories/property_repository_impl.dart';

final propertyRepositoryProvider = Provider<PropertyRepository>((ref) {
  return PropertyRepositoryImpl(SupabaseDatabaseDataSource(dio: Dio()));
});

final propertiesProvider = FutureProvider.autoDispose<List<Property>>((ref) {
  return ref.watch(propertyRepositoryProvider).getProperties();
});

final agentPropertiesProvider =
    FutureProvider.family<List<Property>, String>((ref, agentId) {
  return ref.watch(propertyRepositoryProvider).getAgentProperties(agentId);
});

final propertyDetailProvider =
    FutureProvider.family<Property?, String>((ref, id) {
  return ref.watch(propertyRepositoryProvider).getPropertyById(id);
});

final propertyInquiriesProvider =
    FutureProvider.family<List<PropertyInquiry>, String>((ref, propertyId) {
  return ref.watch(propertyRepositoryProvider).getInquiriesForProperty(propertyId);
});

final propertyInquiriesByBuyerProvider =
    FutureProvider.family<List<PropertyInquiry>, String>((ref, buyerId) {
  return ref.watch(propertyRepositoryProvider).getInquiriesByBuyer(buyerId);
});
