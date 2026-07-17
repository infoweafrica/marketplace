import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/service_repository.dart';
import '../../domain/entities/service_entities.dart';

final myServiceProfileProvider = FutureProvider.family<ServiceProfile?, String>((ref, userId) {
  return ref.watch(serviceRepositoryProvider).getMyProfile(userId);
});

final publicServiceListingsProvider =
    FutureProvider.family<List<ServiceListing>, String?>((ref, category) {
  return ref.watch(serviceRepositoryProvider).getPublicListings(category: category);
});

final serviceListingDetailProvider = FutureProvider.family<ServiceListing?, String>((ref, id) {
  return ref.watch(serviceRepositoryProvider).getListingById(id);
});

final myServiceListingsProvider = FutureProvider.family<List<ServiceListing>, String>((ref, providerId) {
  return ref.watch(serviceRepositoryProvider).getMyListings(providerId);
});

final myBookingsAsCustomerProvider = FutureProvider.family<List<ServiceBooking>, String>((ref, userId) {
  return ref.watch(serviceRepositoryProvider).getBookingsAsCustomer(userId);
});

final myBookingsAsProviderProvider = FutureProvider.family<List<ServiceBooking>, String>((ref, userId) {
  return ref.watch(serviceRepositoryProvider).getBookingsAsProvider(userId);
});
