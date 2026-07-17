import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../domain/entities/payment.dart';
import '../../domain/repositories/payment_repository.dart';
import '../datasources/flutterwave_datasource.dart';
import '../datasources/paychangu_datasource.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  final FlutterwaveDataSource _flutterwave;
  final PayChanguDataSource _payChangu;
  final SupabaseDatabaseDataSource _supabase;

  PaymentRepositoryImpl(this._flutterwave, this._payChangu, this._supabase);

  static const String _paymentsTable = 'payments';
  static const String _ordersTable = 'orders';

  @override
  Future<PaymentResult> initiatePayment(PaymentRequest request) async {
    if (request.provider == PaymentProvider.paychangu) {
      return _initiatePayChanguPayment(request);
    }
    return _initiateFlutterwavePayment(request);
  }

  Future<PaymentResult> _initiatePayChanguPayment(
    PaymentRequest request,
  ) async {
    try {
      final response = await _payChangu.initiateCharge(
        phoneNumber: request.phoneNumber,
        amount: request.amount,
        currency: request.currency,
        orderId: request.orderId ?? request.referenceId ?? '',
        customerName: request.customerName ?? 'WeAfrica Customer',
        customerEmail: request.customerEmail ?? 'customer@weafrica.app',
        paymentMethod: 'mobile-money',
      );

      final status = response['status'] as String? ?? 'error';
      final transactionId = response['tx_ref']?.toString() ?? '';

      await _supabase.insert(_paymentsTable, {
        'transaction_id': transactionId,
        // order_id keeps its foreign key for real orders; anything else
        // (boosts, subscriptions...) goes through reference_type/reference_id
        // instead, which has no FK and won't fail on insert.
        'order_id': request.referenceType == 'order' ? request.orderId : null,
        'reference_type': request.referenceType,
        'reference_id': request.referenceId ?? request.orderId,
        'amount': request.amount,
        'currency': request.currency,
        'phone_number': request.phoneNumber,
        'provider': request.provider.name,
        'status': status,
        'raw_response': response,
        'created_at': DateTime.now().toIso8601String(),
      });

      return PaymentResult(
        success:
            status == 'success' ||
            status == 'pending' ||
            status == 'processing',
        transactionId: transactionId,
        status: status == 'success' || status == 'successful'
            ? PaymentStatus.success
            : status == 'processing' || status == 'in_progress'
            ? PaymentStatus.processing
            : PaymentStatus.pending,
        message: response['message'] as String?,
        rawResponse: response,
      );
    } on PaymentException {
      rethrow;
    } catch (e) {
      return PaymentResult(
        success: false,
        transactionId: '',
        status: PaymentStatus.failed,
        message: userFacingMessage(e),
      );
    }
  }

  Future<PaymentResult> _initiateFlutterwavePayment(
    PaymentRequest request,
  ) async {
    try {
      final response = await _flutterwave.initiateMobileMoneyPayment(
        phoneNumber: request.phoneNumber,
        amount: request.amount,
        currency: request.currency,
        orderId: request.orderId ?? request.referenceId ?? '',
        customerName: request.customerName ?? 'WeAfrica Customer',
        customerEmail: request.customerEmail ?? 'customer@weafrica.app',
      );

      final status = response['status'] as String? ?? 'error';
      final transactionId =
          response['data']?['id']?.toString() ??
          response['tx_ref']?.toString() ??
          '';

      await _supabase.insert(_paymentsTable, {
        'transaction_id': transactionId,
        'order_id': request.referenceType == 'order' ? request.orderId : null,
        'reference_type': request.referenceType,
        'reference_id': request.referenceId ?? request.orderId,
        'amount': request.amount,
        'currency': request.currency,
        'phone_number': request.phoneNumber,
        'provider': request.provider.name,
        'status': status,
        'raw_response': response,
        'created_at': DateTime.now().toIso8601String(),
      });

      return PaymentResult(
        success: status == 'success' || status == 'pending',
        transactionId: transactionId,
        status: status == 'success'
            ? PaymentStatus.success
            : PaymentStatus.pending,
        message: response['message'] as String?,
        rawResponse: response,
      );
    } on PaymentException {
      rethrow;
    } catch (e) {
      return PaymentResult(
        success: false,
        transactionId: '',
        status: PaymentStatus.failed,
        message: userFacingMessage(e),
      );
    }
  }

  @override
  Future<PaymentResult> checkTransactionStatus(String transactionId) async {
    if (transactionId.isEmpty) {
      return const PaymentResult(
        success: false,
        transactionId: '',
        status: PaymentStatus.failed,
        message: 'Invalid transaction ID',
      );
    }

    try {
      // Try PayChangu verification first (tx_ref format: WEAFRICA-...)
      final result = transactionId.startsWith('WEAFRICA-')
          ? await _payChangu.verifyCharge(transactionId)
          : await _flutterwave.verifyTransaction(transactionId);

      // `transactionId` is the gateway's tx_ref, not this table's own `id`
      // column — updating by id here would silently touch zero rows, so this
      // has to match on the transaction_id column instead.
      final updatedRows = await _supabase.updateWhere(
        _paymentsTable,
        {'transaction_id': 'eq.$transactionId'},
        {
          'status': result.status.name,
          'verified_at': DateTime.now().toIso8601String(),
        },
      );

      if (result.status == PaymentStatus.success && updatedRows.isNotEmpty) {
        final orderId = updatedRows.first['order_id']?.toString();
        if (orderId != null && orderId.isNotEmpty) {
          await _markOrderPaid(orderId);
        }
      }

      return result;
    } catch (e) {
      try {
        final row = await _supabase.fetchOne(_paymentsTable, transactionId);
        if (row != null) {
          return PaymentResult(
            success: row['status'] == 'success',
            transactionId: transactionId,
            status: row['status'] == 'success'
                ? PaymentStatus.success
                : row['status'] == 'failed'
                ? PaymentStatus.failed
                : PaymentStatus.pending,
            message: 'Retrieved from local record',
          );
        }
      } catch (_) {}
      return PaymentResult(
        success: false,
        transactionId: transactionId,
        status: PaymentStatus.failed,
        message: userFacingMessage(e),
      );
    }
  }

  @override
  Future<void> handleCallback(Map<String, dynamic> callbackData) async {
    final transactionId = callbackData['transaction_id'] as String?;
    final status = callbackData['status'] as String?;

    if (transactionId != null && status != null) {
      await _supabase.updateWhere(
        _paymentsTable,
        {'transaction_id': 'eq.$transactionId'},
        {
          'status': status,
          'callback_data': callbackData,
          'callback_received_at': DateTime.now().toIso8601String(),
        },
      );

      if (status == 'successful') {
        final orderId = callbackData['order_id'] as String?;
        if (orderId != null) {
          await _markOrderPaid(orderId);
        }
      }
    }
  }

  Future<void> _markOrderPaid(String orderId) async {
    await _supabase.update(_ordersTable, orderId, {
      'payment_status': 'paid',
      'paid_at': DateTime.now().toIso8601String(),
      'status': 'confirmed',
    });
  }
}
