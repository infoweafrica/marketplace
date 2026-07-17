import '../entities/payment.dart';

abstract class PaymentRepository {
  Future<PaymentResult> initiatePayment(PaymentRequest request);
  Future<PaymentResult> checkTransactionStatus(String transactionId);
  Future<void> handleCallback(Map<String, dynamic> callbackData);
}
