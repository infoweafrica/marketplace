import 'package:dio/dio.dart';

/// Airtel Money Malawi direct integration.
///
/// Uses Airtel Africa Open API for merchant payments.
/// Documentation: https://openapi.airtel.africa/
///
/// Flow:
/// 1. Get access token (client_credentials grant)
/// 2. Initiate USSD push to customer's phone
/// 3. Customer enters PIN to confirm
/// 4. Verify transaction status
class AirtelMoneyDatasource {
  final Dio _dio;
  final String _clientId;
  final String _clientSecret;
  final String _baseUrl;
  String? _accessToken;
  DateTime? _tokenExpiresAt;

  AirtelMoneyDatasource({
    required Dio dio,
    required String clientId,
    required String clientSecret,
    String baseUrl = 'https://openapi.airtel.africa',
  })  : _dio = dio,
        _clientId = clientId,
        _clientSecret = clientSecret,
        _baseUrl = baseUrl;

  /// Get or refresh OAuth2 access token
  Future<String> _getToken() async {
    if (_accessToken != null && _tokenExpiresAt != null && DateTime.now().isBefore(_tokenExpiresAt!)) {
      return _accessToken!;
    }

    final response = await _dio.post(
      '$_baseUrl/auth/oauth2/token',
      data: {
        'client_id': _clientId,
        'client_secret': _clientSecret,
        'grant_type': 'client_credentials',
      },
      options: Options(headers: {'Content-Type': 'application/json'}),
    );

    _accessToken = response.data['access_token'] as String;
    final expiresIn = (response.data['expires_in'] as num?)?.toInt() ?? 3600;
    _tokenExpiresAt = DateTime.now().add(Duration(seconds: expiresIn - 60));
    return _accessToken!;
  }

  /// Initiate USSD push payment.
  ///
  /// [phoneNumber] - customer phone in format 265XXXXXXXXX (no +)
  /// [amount] - amount in MWK
  /// [reference] - unique transaction reference
  Future<AirtelPaymentResponse> initiatePayment({
    required String phoneNumber,
    required double amount,
    required String reference,
    String currency = 'MWK',
    String? notifyUrl,
  }) async {
    final token = await _getToken();

    try {
      final response = await _dio.post(
        '$_baseUrl/merchant/v1/payments/',
        data: {
          'reference': reference,
          'subscriber': {
            'country': 'MW',
            'currency': currency,
            'msisdn': phoneNumber,
          },
          'transaction': {
            'amount': amount.toStringAsFixed(2),
            'country': 'MW',
            'currency': currency,
            'id': reference,
          },
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'X-Country': 'MW',
            'X-Currency': currency,
          },
        ),
      );

      final data = response.data['data'] as Map<String, dynamic>? ?? {};

      return AirtelPaymentResponse(
        success: true,
        transactionId: data['transaction']?['id'] as String? ?? reference,
        status: data['transaction']?['status'] as String? ?? 'PENDING',
        message: response.data['status']?['message'] as String? ?? 'Payment initiated',
      );
    } on DioException catch (e) {
      return AirtelPaymentResponse(
        success: false,
        message: e.response?.data?['status']?['message'] as String? ?? e.message ?? 'Payment failed',
      );
    }
  }

  /// Check payment status
  Future<AirtelPaymentResponse> checkStatus(String transactionId) async {
    final token = await _getToken();

    try {
      final response = await _dio.get(
        '$_baseUrl/standard/v1/payments/$transactionId',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'X-Country': 'MW',
          },
        ),
      );

      final data = response.data['data'] as Map<String, dynamic>? ?? {};

      return AirtelPaymentResponse(
        success: true,
        transactionId: transactionId,
        status: data['transaction']?['status'] as String? ?? 'UNKNOWN',
        message: 'Status checked',
      );
    } on DioException catch (e) {
      return AirtelPaymentResponse(
        success: false,
        message: e.message ?? 'Failed to check status',
      );
    }
  }

  /// Initiate refund (if supported by Airtel Money API)
  Future<AirtelPaymentResponse> refund({
    required String originalTransactionId,
    required double amount,
    String reason = 'Customer refund',
  }) async {
    final token = await _getToken();

    try {
      final response = await _dio.post(
        '$_baseUrl/standard/v1/disbursements/',
        data: {
          'payments': [
            {
              'id': 'REFUND-${DateTime.now().millisecondsSinceEpoch}',
              'amount': amount.toStringAsFixed(2),
              'reference': 'Refund for $originalTransactionId',
            },
          ],
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'X-Country': 'MW',
            'X-Currency': 'MWK',
          },
        ),
      );

      return AirtelPaymentResponse(
        success: true,
        transactionId: originalTransactionId,
        status: 'REFUNDED',
        message: 'Refund initiated',
      );
    } on DioException catch (e) {
      return AirtelPaymentResponse(
        success: false,
        message: e.message ?? 'Refund failed',
      );
    }
  }
}

class AirtelPaymentResponse {
  final bool success;
  final String? transactionId;
  final String? status;
  final String? message;

  const AirtelPaymentResponse({
    required this.success,
    this.transactionId,
    this.status,
    this.message,
  });

  bool get isCompleted => status == 'SUCCESS' || status == 'COMPLETED';
  bool get isPending => status == 'PENDING' || status == 'PROCESSING';
}