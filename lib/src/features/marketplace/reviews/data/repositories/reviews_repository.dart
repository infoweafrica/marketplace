import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../../core/network/supabase_database_datasource.dart';

class ReviewsRepository {
  final SupabaseDatabaseDataSource _db = SupabaseDatabaseDataSource(dio: Dio());

  Future<List<Map<String, dynamic>>> fetchMyReviews() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];

    return _db.fetch(
      'reviews',
      filters: {'reviewed_user_id': 'eq.${user.uid}'},
      orderBy: 'created_at.desc',
      limit: 100,
    );
  }

  Future<List<Map<String, dynamic>>> fetchPendingReviews() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];

    final completedOrders = await _db.fetch(
      'orders',
      filters: {'buyer_id': 'eq.${user.uid}', 'status': 'eq.completed'},
      orderBy: 'updated_at.desc',
      limit: 100,
    );
    if (completedOrders.isEmpty) return completedOrders;

    // Exclude orders this buyer already reviewed — without this, "Pending"
    // would keep showing an order forever and let the same order be
    // reviewed repeatedly.
    final myReviews = await _db.fetch(
      'reviews',
      columns: ['order_id'],
      filters: {'reviewer_user_id': 'eq.${user.uid}'},
      limit: 500,
    );
    final reviewedOrderIds = myReviews.map((r) => r['order_id']?.toString()).toSet();
    return completedOrders.where((o) => !reviewedOrderIds.contains(o['id']?.toString())).toList();
  }

  Future<bool> hasReviewedOrder(String orderId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    final rows = await _db.fetch(
      'reviews',
      filters: {'reviewer_user_id': 'eq.${user.uid}', 'order_id': 'eq.$orderId'},
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> submitReview({
    required String reviewedUserId,
    required String orderId,
    required int rating,
    required String comment,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (await hasReviewedOrder(orderId)) {
      throw StateError('You have already reviewed this order.');
    }

    await _db.insert('reviews', {
      'reviewer_user_id': user.uid,
      'reviewed_user_id': reviewedUserId,
      'order_id': orderId,
      'rating': rating,
      'comment': comment,
      'created_at': DateTime.now().toIso8601String(),
    });
  }
}
