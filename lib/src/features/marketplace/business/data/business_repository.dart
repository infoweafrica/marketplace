import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/network/supabase_database_datasource.dart';
import '../domain/entities/business_entities.dart';
import '../../product/domain/entities/product.dart';
import '../../product/data/models/product_model.dart';

class BusinessRepository {
  final SupabaseDatabaseDataSource _db;
  BusinessRepository({SupabaseDatabaseDataSource? db})
      : _db = db ?? SupabaseDatabaseDataSource(dio: Dio());

  Future<BusinessProfile?> getBusinessProfile(String userId) async {
    final row = await _db.fetchOne('users', userId);
    if (row == null) return null;
    return BusinessProfile.fromJson(row);
  }

  /// Directory listing: only users who've actually set up a business
  /// profile (is_business = true) show up here — a regular buyer or casual
  /// seller isn't a "business" just because they posted one product.
  Future<List<BusinessProfile>> searchBusinesses({
    String? query,
    String? category,
    int limit = 50,
  }) async {
    final filters = <String, String>{'is_business': 'eq.true'};
    if (category != null && category.isNotEmpty) {
      filters['business_category'] = 'eq.$category';
    }
    if (query != null && query.isNotEmpty) {
      filters['business_name'] = 'ilike.%$query%';
    }
    final rows = await _db.fetch(
      'users',
      filters: filters,
      orderBy: 'business_name.asc',
      limit: limit,
    );
    return rows.map(BusinessProfile.fromJson).toList();
  }

  Future<void> updateBusinessProfile({
    required String userId,
    required String businessName,
    required String description,
    String? category,
    required String address,
    required String hours,
    String? whatsapp,
    String? website,
    String? bannerUrl,
    List<String>? photos,
    double? latitude,
    double? longitude,
  }) async {
    await _db.update('users', userId, {
      'business_name': businessName,
      'business_description': description,
      'business_category': category,
      'business_address': address,
      'business_hours': hours,
      'business_whatsapp': whatsapp,
      'business_website': website,
      if (bannerUrl != null) 'store_banner_url': bannerUrl,
      if (photos != null) 'business_photos': photos,
      'business_latitude': latitude,
      'business_longitude': longitude,
      'is_business': true,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  /// Active listings for a given seller — product_repository's getProducts
  /// has no sellerId filter, so this queries directly rather than widening
  /// that shared interface for one use case.
  Future<List<Product>> getBusinessListings(String sellerId, {int limit = 50}) async {
    final rows = await _db.fetch(
      'products',
      filters: {'seller_id': 'eq.$sellerId', 'is_available': 'eq.true', 'is_deleted': 'eq.false'},
      orderBy: 'created_at.desc',
      limit: limit,
    );
    return rows.map((r) => ProductModel.fromJson(r).toEntity()).toList();
  }

  Future<List<Review>> getReviewsForUser(String userId, {int limit = 50}) async {
    final rows = await _db.fetch(
      'reviews',
      filters: {'reviewed_user_id': 'eq.$userId'},
      orderBy: 'created_at.desc',
      limit: limit,
    );
    return rows.map(Review.fromJson).toList();
  }

  double averageRating(List<Review> reviews) {
    if (reviews.isEmpty) return 0;
    return reviews.map((r) => r.rating).reduce((a, b) => a + b) / reviews.length;
  }

  /// Orders between the current user and [sellerId] that are completed and
  /// don't already have a review from the current user — i.e. what they're
  /// actually eligible to review right now.
  Future<List<Map<String, dynamic>>> getReviewableOrders(String sellerId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];
    final orders = await _db.fetch(
      'orders',
      filters: {
        'buyer_id': 'eq.${user.uid}',
        'seller_id': 'eq.$sellerId',
        'status': 'eq.completed',
      },
      orderBy: 'created_at.desc',
      limit: 20,
    );
    final existingReviews = await _db.fetch(
      'reviews',
      filters: {'reviewer_user_id': 'eq.${user.uid}'},
      limit: 200,
    );
    final reviewedOrderIds = existingReviews.map((r) => r['order_id']).toSet();
    return orders.where((o) => !reviewedOrderIds.contains(o['id'])).toList();
  }

  Future<void> submitReview({
    required String reviewedUserId,
    required String orderId,
    required int rating,
    required String comment,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('You must be signed in to leave a review.');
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
