import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/reviews_repository.dart';

final reviewsRepositoryProvider = Provider((ref) {
  return ReviewsRepository();
});

final myReviewsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  return ref.read(reviewsRepositoryProvider).fetchMyReviews();
});

final pendingReviewsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  return ref.read(reviewsRepositoryProvider).fetchPendingReviews();
});
