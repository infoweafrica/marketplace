import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/business_repository.dart';
import '../../domain/entities/business_entities.dart';
import '../../../product/domain/entities/product.dart';

final businessRepositoryProvider = Provider<BusinessRepository>((ref) => BusinessRepository());

final businessProfileProvider =
    FutureProvider.family<BusinessProfile?, String>((ref, userId) async {
  return ref.watch(businessRepositoryProvider).getBusinessProfile(userId);
});

final businessListingsProvider =
    FutureProvider.family<List<Product>, String>((ref, userId) async {
  return ref.watch(businessRepositoryProvider).getBusinessListings(userId);
});

final businessReviewsProvider =
    FutureProvider.family<List<Review>, String>((ref, userId) async {
  return ref.watch(businessRepositoryProvider).getReviewsForUser(userId);
});

class BusinessSearchParams {
  final String? query;
  final String? category;
  const BusinessSearchParams({this.query, this.category});

  @override
  bool operator ==(Object other) =>
      other is BusinessSearchParams && other.query == query && other.category == category;

  @override
  int get hashCode => Object.hash(query, category);
}

final businessDirectoryProvider =
    FutureProvider.family<List<BusinessProfile>, BusinessSearchParams>((ref, params) async {
  return ref.watch(businessRepositoryProvider).searchBusinesses(
        query: params.query,
        category: params.category,
      );
});
