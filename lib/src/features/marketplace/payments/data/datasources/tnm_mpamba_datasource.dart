import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

/// TNM Mpamba Mobile Money direct integration.
///
/// TNM Mpamba is the second-largest mobile money provider in Malawi.
/// This datasource handles USSD push payments and status verification.
///
/// API reference: Requires direct partnership with TNM Malawi.
/// Endpoints shown are based on standard mobile money API patterns.
class TnmMpambaDatasource {
  final Dio _dio;
  final String _apiKey;
  final String _apiSecret;
  final String _merchantCode;
  final String _baseUrl;
  String? _accessToken;
  DateTime? _tokenExpiresAt;

  TnmMpambaDatasource({
    required Dio dio,
    required String apiKey,
    required String apiSecret,
    required String merchantCode,
    String baseUrl = 'https://api.tnmmpamba.mw/v1',
  })  : _dio = dio,
        _apiKey = apiKey,
        _apiSecret = apiSecret,
        _merchantCode = merchantCode,
        _baseUrl = baseUrl;

  /// Generate HMAC-SHA256 signature for requests
  String _generateSignature(String body, String timestamp) {
    final hmac = Hmac(sha256, utf8.encode(_apiSecret));
    final digest = hmac.convert(utf8.encode('$_merchantCode$timestamp$body'));
    return base64.encode(digest.bytes);
  }

  /// Initiate USSD push payment to customer's Mpamba wallet.
  ///
  /// [phoneNumber] - customer phone in format 088XXXXXXX or 098XXXXXXX
  /// [amount] - amount in MWK
  /// [reference] - unique transaction reference (max 20 chars)
  Future<MpambaPaymentResponse> initiatePayment({
    required String phoneNumber,
    required double amount,
    required String reference,
    String? narration,
  }) async {
    final timestamp = DateTime.now().toIso8601String();
    final body = jsonEncode({
      'amount': amount.toStringAsFixed(2),
      'currency': 'MWK',
      'msisdn': phoneNumber,
      'reference': reference.substring(0, reference.length > 20 ? 20 : reference.length),
      'narration': narration ?? 'WeAfrica Purchase',
      'merchant_code': _merchantCode,
    });

    final signature = _generateSignature(body, timestamp);

    try {
      final response = await _dio.post(
        '$_baseUrl/payments/request',
        data: body,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'X-API-Key': _apiKey,
            'X-Timestamp': timestamp,
            'X-Signature': signature,
          },
        ),
      );

      final data = response.data as Map<String, dynamic>? ?? {};

      return MpambaPaymentResponse(
        success: data['status'] == 'success',
        transactionId: data['transaction_id'] as String? ?? reference,
        status: data['status'] as String? ?? 'pending',
        message: data['message'] as String? ?? 'Payment request sent',
      );
    } on DioException catch (e) {
      return MpambaPaymentResponse(
        success: false,
        message: e.response?.data?['message'] as String? ?? e.message ?? 'Payment failed',
      );
    }
  }

  /// Check transaction status
  Future<MpambaPaymentResponse> checkStatus(String transactionId) async {
    final timestamp = DateTime.now().toIso8601String();
    final body = jsonEncode({'transaction_id': transactionId});
    final signature = _generateSignature(body, timestamp);

    try {
      final response = await _dio.get(
        '$_baseUrl/payments/status/$transactionId',
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'X-API-Key': _apiKey,
            'X-Timestamp': timestamp,
            'X-Signature': signature,
          },
        ),
      );

      final data = response.data as Map<String, dynamic>? ?? {};

      return MpambaPaymentResponse(
        success: true,
        transactionId: transactionId,
        status: data['status'] as String? ?? 'unknown',
        message: 'Status checked',
      );
    } on DioException catch (e) {
      return MpambaPaymentResponse(
        success: false,
        message: e.message ?? 'Failed to check status',
      );
    }
  }

  /// Request refund / disbursement back to customer
  Future<MpambaPaymentResponse> refund({
    required String originalTransactionId,
    required double amount,
    required String recipientPhone,
    String reason = 'WeAfrica refund',
  }) async {
    final timestamp = DateTime.now().toIso8601String();
    final body = jsonEncode({
      'original_transaction_id': originalTransactionId,
      'amount': amount.toStringAsFixed(2),
      'msisdn': recipientPhone,
      'reference': 'REFUND-${originalTransactionId.substring(0, 8)}',
      'narration': reason,
      'merchant_code': _merchantCode,
    });

    final signature = _generateSignature(body, timestamp);

    try {
      final response = await _dio.post(
        '$_baseUrl/disbursements/refund',
        data: body,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'X-API-Key': _apiKey,
            'X-Timestamp': timestamp,
            'X-Signature': signature,
          },
        ),
      );

      final data = response.data as Map<String, dynamic>? ?? {};

      return MpambaPaymentResponse(
        success: data['status'] == 'success',
        transactionId: data['transaction_id'] as String?,
        status: 'refunded',
        message: data['message'] as String? ?? 'Refund initiated',
      );
    } on DioException catch (e) {
      return MpambaPaymentResponse(
        success: false,
        message: e.message ?? 'Refund failed',
      );
    }
  }
}

class MpambaPaymentResponse {
  final bool success;
  final String? transactionId;
  final String? status;
  final String? message;

  const MpambaPaymentResponse({
    required this.success,
    this.transactionId,
    this.status,
    this.message,
  });

  bool get isCompleted => status == 'success' || status == 'completed';
  bool get isPending => status == 'pending' || status == 'processing';
}