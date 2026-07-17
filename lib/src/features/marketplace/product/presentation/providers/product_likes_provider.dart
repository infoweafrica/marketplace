import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/repositories/product_likes_repository.dart';
import '../../../chat/data/repositories/chat_repository_impl.dart';
import '../../../chat/presentation/providers/chat_provider.dart';

final productLikesRepositoryProvider = Provider<ProductLikesRepository>((ref) {
  return ProductLikesRepository(
    db: SupabaseDatabaseDataSource(dio: Dio()),
  );
});

/// Like count for a specific product
final productLikeCountProvider =
    FutureProvider.family<int, String>((ref, productId) async {
  return ref.read(productLikesRepositoryProvider).getLikeCount(productId);
});

/// Inquiry count (chats started) for a specific product
final productInquiryCountProvider =
    FutureProvider.family<int, String>((ref, productId) async {
  return ref.read(chatRepositoryProvider).getInquiryCount(productId);
});

/// Whether the current user has liked a specific product
final productLikedProvider =
    FutureProvider.family<bool, String>((ref, productId) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return false;
  return ref
      .read(productLikesRepositoryProvider)
      .hasLiked(user.uid, productId);
});

/// Set of all product IDs liked by the current user (for bulk card display)
final userLikedProductIdsProvider =
    FutureProvider<Set<String>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return {};
  return ref
      .read(productLikesRepositoryProvider)
      .getUserLikedProductIds(user.uid);
});

/// Like/unlike a product, returns the new liked state
final toggleLikeProvider =
    FutureProvider.family<bool, String>((ref, productId) async {
  return false; // This is a mutation provider - use ref.read().toggleLike instead
});

/// Notifier for toggling likes with optimistic updates
class ProductLikeNotifier extends StateNotifier<Map<String, bool>> {
  final ProductLikesRepository _repository;
  final String _userId;

  ProductLikeNotifier(this._repository, this._userId) : super({});

  /// Get cached like state (falls back to false)
  bool isLiked(String productId) => state[productId] ?? false;

  /// Set initial liked states from a set of product IDs
  void setInitialLiked(Set<String> likedIds) {
    final map = <String, bool>{};
    for (final id in likedIds) {
      map[id] = true;
    }
    state = map;
  }

  /// Toggle like for a product with optimistic update
  Future<bool> toggleLike(String productId) async {
    if (_userId.isEmpty || _userId == '__NO_USER__') {
      throw Exception('Login required');
    }
    print('LIKE user=$_userId product=$productId');
    final currentlyLiked = isLiked(productId);
    // Optimistic update
    state = {...state, productId: !currentlyLiked};
    try {
      final newState =
          await _repository.toggleLike(_userId, productId);
      // Confirm with server state
      state = {...state, productId: newState};
      return newState;
    } catch (_) {
      // Revert on failure
      state = {...state, productId: currentlyLiked};
      return currentlyLiked;
    }
  }
}

final productLikeNotifierProvider =
    StateNotifierProvider<ProductLikeNotifier, Map<String, bool>>((ref) {
  final user = ref.watch(currentUserProvider);
  final repo = ref.watch(productLikesRepositoryProvider);
  final notifier = ProductLikeNotifier(
    repo,
    user == null ? '__NO_USER__' : user.uid,
  );
  // Load initial data when user is available
  if (user != null) {
    ref.watch(userLikedProductIdsProvider).whenData((likedIds) {
      notifier.setInitialLiked(likedIds);
    });
  }
  return notifier;
});
