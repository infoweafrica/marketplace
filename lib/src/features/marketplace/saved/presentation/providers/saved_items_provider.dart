import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import '../../data/repositories/saved_items_repository.dart';

final savedItemsRepositoryProvider = Provider((ref) {
  return SavedItemsRepository();
});

/// List of saved items (backwards compat with old saved_items table)
final savedItemsProvider = FutureProvider.family<List<Map<String, dynamic>>, String>((ref, userId) async {
  return ref.read(savedItemsRepositoryProvider).fetchSavedItems(userId);
});

/// Liked product IDs (new product_likes table)
final likedProductIdsProvider = FutureProvider<List<String>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return ref.read(savedItemsRepositoryProvider).fetchLikedProductIds(user.uid);
});

/// Liked products (full product data from product_likes)
final likedProductsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  final ids = await ref.read(likedProductIdsProvider.future);
  if (ids.isEmpty) return [];
  return ref.read(savedItemsRepositoryProvider).fetchProductsByIds(ids);
});

/// Whether the current user has a given product bookmarked (saved_items table).
final isProductSavedProvider = FutureProvider.autoDispose.family<bool, String>((ref, productId) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Future.value(false);
  return ref.read(savedItemsRepositoryProvider).isSaved(user.uid, productId);
});
