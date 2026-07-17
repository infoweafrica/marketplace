import 'package:intl/intl.dart';

/// Multi-currency formatter for African currencies
class CurrencyFormatter {
  CurrencyFormatter._();

  static final Map<String, NumberFormat> _formatters = {};

  /// Format amount with currency symbol
  static String format(double amount, String currencyCode) {
    final formatter = _getFormatter(currencyCode);
    return formatter.format(amount);
  }

  /// Format amount without currency symbol
  static String formatAmount(double amount) {
    final formatter = NumberFormat('#,##0.00', 'en_US');
    return formatter.format(amount);
  }

  /// Parse a formatted currency string back to double
  static double parse(String formatted, String currencyCode) {
    final formatter = _getFormatter(currencyCode);
    final number = formatter.parse(
      formatted.replaceAll(RegExp(r'[^\d.,]'), ''),
    );
    return number.toDouble();
  }

  /// Get currency symbol
  static String getSymbol(String currencyCode) {
    return switch (currencyCode.toUpperCase()) {
      'KES' => 'KSh',
      'NGN' => '₦',
      'GHS' => 'GH₵',
      'UGX' => 'USh',
      'TZS' => 'TSh',
      'RWF' => 'RF',
      'MWK' => 'MK',
      'ZMW' => 'ZK',
      'ZAR' => 'R',
      'USD' => '\$',
      _ => currencyCode,
    };
  }

  /// Get full currency name
  static String getCurrencyName(String currencyCode) {
    return switch (currencyCode.toUpperCase()) {
      'KES' => 'Kenyan Shilling',
      'NGN' => 'Nigerian Naira',
      'GHS' => 'Ghanaian Cedi',
      'UGX' => 'Ugandan Shilling',
      'TZS' => 'Tanzanian Shilling',
      'RWF' => 'Rwandan Franc',
      'MWK' => 'Malawian Kwacha',
      'ZMW' => 'Zambian Kwacha',
      'ZAR' => 'South African Rand',
      'USD' => 'US Dollar',
      _ => currencyCode,
    };
  }

  /// Get number of decimal places for a currency
  static int getDecimalPlaces(String currencyCode) {
    return switch (currencyCode.toUpperCase()) {
      'UGX' || 'TZS' || 'RWF' || 'MWK' => 0, // No decimal places for these
      _ => 2,
    };
  }

  /// Convert between currencies (simplified - use real rates in production)
  static double convert(double amount, String from, String to) {
    if (from == to) return amount;
    // In production, fetch real exchange rates from API
    return amount;
  }

  static NumberFormat _getFormatter(String currencyCode) {
    if (!_formatters.containsKey(currencyCode)) {
      final symbol = getSymbol(currencyCode);
      final decimalPlaces = getDecimalPlaces(currencyCode);

      _formatters[currencyCode] = NumberFormat.currency(
        symbol: symbol,
        decimalDigits: decimalPlaces,
        locale: 'en_US',
      );
    }
    return _formatters[currencyCode]!;
  }
}
