import 'package:dio/dio.dart';
import 'package:weafrica_marketplace/src/core/constants/api_constants.dart';
import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import '../../domain/entities/payment.dart';

/// PayChangu — Malawi & Zambia mobile money payment gateway.
///
/// API docs: https://paychangu.com/developers
///
/// Supports:
///   - Airtel Money (MW)
///   - TNM Mpamba (MW)
///   - MTN Mobile Money (ZM)
///   - Airtel Money (ZM)
class PayChanguDataSource {
  final Dio _dio;
  final String _publicKey;

  PayChanguDataSource({required Dio dio, required String publicKey})
    : _dio = dio,
      _publicKey = publicKey;

  Options get _authHeaders => Options(
    headers: {
      'Authorization': 'Bearer $_publicKey',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  );

  // ──────────── Initiate payment ────────────

  /// Initiate a mobile money / card charge via PayChangu.
  ///
  /// [phoneNumber] should be in the format 265XXXXXXXXX or 260XXXXXXXXX
  /// [currency] MWK or ZMW
  /// [paymentMethod] one of 'mobile-money', 'card'
  Future<Map<String, dynamic>> initiateCharge({
    required String phoneNumber,
    required double amount,
    required String currency,
    required String orderId,
    required String customerName,
    required String customerEmail,
    String paymentMethod = 'mobile-money',
  }) async {
    try {
      final chargeData = {
        'amount': amount.toStringAsFixed(2),
        'currency': currency,
        'email': customerEmail.isNotEmpty
            ? customerEmail
            : 'customer@weafrica.app',
        'first_name': customerName.split(' ').firstOrNull ?? 'Customer',
        'last_name': customerName.split(' ').skip(1).join(' ') ?? '',
        'callback_url': 'https://weafrica.app/payment/callback',
        'return_url': 'https://weafrica.app/payment/return',
        'tx_ref': 'WEAFRICA-$orderId-${DateTime.now().millisecondsSinceEpoch}',
        'customization': {
          'title': 'WeAfrica Order',
          'description': 'Order #$orderId',
        },
      };

      // For mobile money, include the wallet / phone
      if (paymentMethod == 'mobile-money') {
        final normalizedPhone = _normalizePhone(phoneNumber, currency);
        final walletName = _walletName(phoneNumber, currency);
        chargeData['mobile'] = normalizedPhone;
        chargeData['wallet'] = walletName;
      }

      final response = await _dio.post(
        '${ApiConstants.paychanguBaseUrl}${ApiConstants.paychanguCharge}',
        data: chargeData,
        options: _authHeaders,
      );

      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      final msg = (e.response?.data is Map)
          ? (e.response?.data as Map)['message']?.toString()
          : null;
      throw PaymentException(
        message: msg ?? e.message ?? 'PayChangu charge failed',
        code: 'paychangu_error',
      );
    }
  }

  // ──────────── Verify transaction ────────────

  /// Verify a charge by transaction reference (tx_ref).
  Future<PaymentResult> verifyCharge(String txRef) async {
    try {
      final response = await _dio.get(
        '${ApiConstants.paychanguBaseUrl}/verify-payment/$txRef',
        options: _authHeaders,
      );

      final data = response.data as Map<String, dynamic>;
      final status = data['status'] as String? ?? 'error';

      return PaymentResult(
        success: status == 'success' || status == 'successful',
        transactionId: data['tx_ref']?.toString() ?? txRef,
        status: _mapStatus(status),
        message: data['message'] as String?,
        rawResponse: data,
      );
    } on DioException catch (e) {
      throw PaymentException(
        message:
            (e.response?.data is Map
                ? (e.response?.data as Map)['message']?.toString()
                : null) ??
            e.message ??
            'PayChangu verification failed',
        code: 'paychangu_error',
      );
    }
  }

  // ──────────── Helpers ────────────

  /// Map PayChangu status string to our internal enum.
  PaymentStatus _mapStatus(String status) {
    switch (status.toLowerCase()) {
      case 'success':
      case 'successful':
      case 'completed':
        return PaymentStatus.success;
      case 'pending':
        return PaymentStatus.pending;
      case 'processing':
      case 'in_progress':
        return PaymentStatus.processing;
      case 'failed':
      case 'cancelled':
      case 'error':
        return PaymentStatus.failed;
      case 'refunded':
        return PaymentStatus.refunded;
      default:
        return PaymentStatus.failed;
    }
  }

  /// Guess the wallet name from the phone prefix.
  ///
  /// Malawi (MWK):
  ///   088 / 098 → Airtel Money
  ///   088 / 099 → TNM Mpamba
  /// Zambia (ZMW):
  ///   076 / 077 → MTN
  ///   097 / 096 → Airtel (ZM)
  String _walletName(String phone, String currency) {
    final p = _stripPhone(phone);

    if (currency == 'MWK') {
      // Airtel Malawi: 088, 098 prefixes
      if (p.startsWith('088') || p.startsWith('098')) return 'airtel';
      // TNM: 088*, 099* (some 088 go to TNM — we default TNM for 099)
      if (p.startsWith('099')) return 'tnm';
      // Default to TNM for Malawi
      return 'tnm';
    }

    if (currency == 'ZMW') {
      if (p.startsWith('076')) return 'mtn';
      if (p.startsWith('077')) return 'mtn';
      if (p.startsWith('097')) return 'airtel_zm';
      if (p.startsWith('096')) return 'airtel_zm';
      return 'mtn';
    }

    return 'mobile_money';
  }

  /// Remove all non-digit characters from phone.
  String _stripPhone(String phone) {
    return phone.replaceAll(RegExp(r'\D'), '');
  }

  /// Return phone with country code (265, 260), no leading '+'.
  String _normalizePhone(String phone, String currency) {
    final stripped = _stripPhone(phone);
    final code = currency == 'ZMW' ? '260' : '265';

    if (stripped.startsWith(code)) return stripped;
    if (stripped.startsWith('0')) return '$code${stripped.substring(1)}';
    return '$code$stripped';
  }
}
