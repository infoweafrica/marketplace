import 'package:dio/dio.dart';
import 'package:weafrica_marketplace/src/core/constants/api_constants.dart';
import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import '../../domain/entities/payment.dart';

class FlutterwaveDataSource {
  final Dio _dio;

  FlutterwaveDataSource(this._dio);

  Future<Map<String, dynamic>> initiateMobileMoneyPayment({
    required String phoneNumber,
    required double amount,
    required String currency,
    required String orderId,
    required String customerName,
    required String customerEmail,
  }) async {
    try {
      final response = await _dio.post(
        '${ApiConstants.flutterwaveBaseUrl}${ApiConstants.flutterwaveCharge}?type=mobile_money_${_getCountryCode(currency)}',
        data: {
          'tx_ref':
              'WEAFRICA-$orderId-${DateTime.now().millisecondsSinceEpoch}',
          'amount': amount.toString(),
          'currency': currency,
          'phone_number': phoneNumber,
          'network': _getNetwork(phoneNumber, currency),
          'redirect_url': 'https://weafrica.app/payment/callback',
          'payment_type': 'mobilemoney',
          'customer': {
            'name': customerName,
            'email': customerEmail,
            'phonenumber': phoneNumber,
          },
          'meta': {'order_id': orderId},
        },
      );
      return response.data;
    } on DioException catch (e) {
      throw PaymentException(
        message: e.response?.data?['message'] ?? 'Payment initiation failed',
        code: 'flutterwave_error',
      );
    }
  }

  Future<PaymentResult> verifyTransaction(String transactionId) async {
    try {
      final response = await _dio.get(
        '${ApiConstants.flutterwaveBaseUrl}${ApiConstants.flutterwaveVerify}/$transactionId',
      );
      final data = response.data;
      final status = data['status'] as String? ?? 'error';
      return PaymentResult(
        success: status == 'successful',
        transactionId: transactionId,
        status: _mapStatus(data['status'] as String? ?? 'pending'),
        message: data['message'] as String?,
        rawResponse: data,
      );
    } on DioException catch (e) {
      throw PaymentException(
        message:
            e.response?.data?['message'] ?? 'Transaction verification failed',
        code: 'flutterwave_error',
      );
    }
  }

  String _getCountryCode(String currency) {
    if (currency == 'KES') return 'kenya';
    if (currency == 'NGN') return 'nigeria';
    if (currency == 'GHS') return 'ghana';
    if (currency == 'UGX') return 'uganda';
    if (currency == 'RWF') return 'rwanda';
    if (currency == 'TZS') return 'tanzania';
    if (currency == 'MWK') return 'malawi';
    if (currency == 'ZMW') return 'zambia';
    return 'ghana';
  }

  String _getNetwork(String phone, String currency) {
    if (currency == 'KES') return 'SAFARICOM';
    if (currency == 'NGN') return 'MTN';
    if (currency == 'GHS') {
      if (phone.startsWith('024') || phone.startsWith('054')) return 'MTN';
      if (phone.startsWith('026') || phone.startsWith('056')) return 'AIRTEL';
    }
    if (currency == 'UGX') return 'MTN';
    if (currency == 'RWF') return 'MTN';
    if (currency == 'TZS') return 'VODACOM';
    if (currency == 'MWK') return 'TNM';
    if (currency == 'ZMW') return 'MTN';
    return 'MTN';
  }

  PaymentStatus _mapStatus(String status) {
    if (status == 'successful') return PaymentStatus.success;
    if (status == 'pending') return PaymentStatus.pending;
    if (status == 'processing') return PaymentStatus.processing;
    if (status == 'failed') return PaymentStatus.failed;
    if (status == 'refunded') return PaymentStatus.refunded;
    return PaymentStatus.failed;
  }
}
