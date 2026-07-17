class ApiConstants {
  ApiConstants._();

  // Base URLs
  static const String baseUrl = 'https://api.weafrica.app/v1';
  static const String flutterwaveBaseUrl = 'https://api.flutterwave.com/v3';
  static const String mpesaBaseUrl = 'https://api.safaricom.co.ke';
  static const String supabaseUrl = 'https://lboozifkhxuknllmnqhp.supabase.co';
  static const String supabaseStorageBucket = 'products';

  // Timeouts
  static const Duration connectionTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
  static const Duration sendTimeout = Duration(seconds: 15);

  // Endpoints
  static const String products = '/products';
  static const String productDetail = '/products/{id}';
  static const String categories = '/categories';
  static const String orders = '/orders';
  static const String orderDetail = '/orders/{id}';
  static const String payments = '/payments';
  static const String paymentCallback = '/payments/callback';
  static const String users = '/users';
  static const String userProfile = '/users/{id}';
  static const String search = '/search';
  static const String sellerProducts = '/sellers/{id}/products';
  static const String sellerDashboard = '/sellers/{id}/dashboard';

  // Flutterwave
  static const String flutterwaveCharge = '/charges';
  static const String flutterwaveVerify = '/transactions/verify';
  static const String flutterwaveTransfer = '/transfers';

  // PayChangu (Malawi & Zambia mobile money)
  static const String paychanguBaseUrl = 'https://api.paychangu.com';
  static const String paychanguCharge = '/payment';
  static const String paychanguVerify = '/payment';

  // M-Pesa
  static const String mpesaStkPush = '/mpesa/stkpush/v1/processrequest';
  static const String mpesaQuery = '/mpesa/stkpushquery/v1/query';
}
