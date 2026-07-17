import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';

/// Central notification trigger — call from anywhere in the app
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(SupabaseDatabaseDataSource(dio: Dio()));
});

class NotificationService {
  final SupabaseDatabaseDataSource _supabase;
  static const _table = 'notifications';

  NotificationService(this._supabase);

  /// Send a notification to a specific user
  Future<void> send({
    required String userId,
    required String title,
    String body = '',
    String type = 'info',
    String category = 'general',
    String? actionId,
    String? actionType,
  }) async {
    await _supabase.insert(_table, {
      'user_id': userId,
      'title': title,
      'body': body,
      'type': type,
      'category': category,
      'action_id': actionId,
      'action_type': actionType,
      'read': false,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // ─── Pre-built triggers ───────────────────────────────────

  /// Seller: Product approved
  Future<void> productApproved(
    String sellerId,
    String productName,
    String productId,
  ) async {
    await send(
      userId: sellerId,
      title: 'Product Approved',
      body: 'Your product "$productName" has been approved and is now live.',
      type: 'success',
      category: 'product',
      actionId: productId,
      actionType: 'product',
    );
  }

  /// Seller: Product rejected
  Future<void> productRejected(
    String sellerId,
    String productName,
    String reason,
  ) async {
    await send(
      userId: sellerId,
      title: 'Product Rejected',
      body: 'Your product "$productName" was rejected. Reason: $reason',
      type: 'warning',
      category: 'product',
    );
  }

  /// Employer: New job application
  Future<void> newJobApplication(
    String employerId,
    String jobTitle,
    String applicantName,
    String applicationId,
  ) async {
    await send(
      userId: employerId,
      title: 'New Application',
      body: '$applicantName applied for "$jobTitle".',
      type: 'info',
      category: 'job',
      actionId: applicationId,
      actionType: 'application',
    );
  }

  /// Job seeker: Application received confirmation
  Future<void> applicationReceived(String applicantId, String jobTitle) async {
    await send(
      userId: applicantId,
      title: 'Application Received',
      body: 'Your application for "$jobTitle" has been submitted successfully.',
      type: 'success',
      category: 'job',
    );
  }

  /// Buyer: Order confirmed
  Future<void> orderConfirmed(String buyerId, String orderId) async {
    await send(
      userId: buyerId,
      title: 'Order Confirmed',
      body:
          'Your order #${orderId.length > 8 ? orderId.substring(0, 8) : orderId} has been confirmed.',
      type: 'success',
      category: 'order',
      actionId: orderId,
      actionType: 'order',
    );
  }

  /// Seller: New order received
  Future<void> newOrderReceived(String sellerId, String orderId) async {
    await send(
      userId: sellerId,
      title: 'New Order',
      body:
          'You have received a new order #${orderId.length > 8 ? orderId.substring(0, 8) : orderId}.',
      type: 'info',
      category: 'order',
      actionId: orderId,
      actionType: 'order',
    );
  }

  /// General: Welcome notification
  Future<void> welcomeUser(String userId, String displayName) async {
    await send(
      userId: userId,
      title: 'Welcome to WeAfrica',
      body: 'Hi $displayName! Start exploring the marketplace.',
      type: 'info',
      category: 'general',
    );
  }
}
