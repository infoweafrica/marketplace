/// WeAfrica VAT Calculator — 17.5% Malawi Digital Service Tax (MRA Compliance)
///
/// Formula (from Master Product Specification):
///   VAT Component  = Gross Amount × (1 - 1/1.175)
///   Net Revenue    = Gross Amount - VAT Component
class VatCalculator {
  VatCalculator._();

  /// MRA digital service tax rate (17.5%)
  static const double vatRate = 0.175;

  /// The VAT divisor from spec: 1.175
  static const double vatDivisor = 1.175;

  /// Calculate VAT component from gross amount
  /// VAT = Gross × (1 - 1/1.175)
  static double calculateVat(double grossAmountMwk) {
    final vat = grossAmountMwk * (1.0 - 1.0 / vatDivisor);
    return double.parse(vat.toStringAsFixed(2));
  }

  /// Calculate net revenue after VAT deduction
  /// Net = Gross - VAT
  static double calculateNetRevenue(double grossAmountMwk) {
    final vat = calculateVat(grossAmountMwk);
    return double.parse((grossAmountMwk - vat).toStringAsFixed(2));
  }

  /// Get full VAT split as a record
  /// Returns (vatComponent, netRevenue)
  static (double vat, double net) calculateSplit(double grossAmountMwk) {
    final vat = calculateVat(grossAmountMwk);
    final net = calculateNetRevenue(grossAmountMwk);
    return (vat, net);
  }

  /// Format MWK amount for display (e.g., "MK 1,500")
  static String formatMwk(double amount) {
    return 'MK ${amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';
  }

  /// Format MWK with decimal (e.g., "MK 1,500.00")
  static String formatMwkDecimal(double amount) {
    return 'MK ${amount.toStringAsFixed(2).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';
  }
}

/// Spec-accurate pricing matrix for all monetization products
enum MonetizationProduct {
  spotlight3Day,
  spotlight7Day,
  urgent7Day,
  bumpUp5Pack,
  silverMonthly,
  goldMonthly,
}

extension MonetizationProductExtension on MonetizationProduct {
  /// Display name matching the spec
  String get displayName {
    switch (this) {
      case MonetizationProduct.spotlight3Day:
        return 'Spotlight Ad (Top Feed 3 Days)';
      case MonetizationProduct.spotlight7Day:
        return 'Spotlight Ad (Top Feed 7 Days)';
      case MonetizationProduct.urgent7Day:
        return 'High-Visibility Urgent Badge';
      case MonetizationProduct.bumpUp5Pack:
        return 'Automated Bump-Up (5-Day Pack)';
      case MonetizationProduct.silverMonthly:
        return 'Silver Merchant Suite';
      case MonetizationProduct.goldMonthly:
        return 'Gold Enterprise Workspace';
    }
  }

  /// Short tagline
  String get tagline {
    switch (this) {
      case MonetizationProduct.spotlight3Day:
        return 'Pin your ad to the top of search results';
      case MonetizationProduct.spotlight7Day:
        return 'Maximum top visibility for a full week';
      case MonetizationProduct.urgent7Day:
        return 'Red 🔴 URGENT badge on your listing card';
      case MonetizationProduct.bumpUp5Pack:
        return 'Auto-refresh to top of feed daily for 5 days';
      case MonetizationProduct.silverMonthly:
        return 'Up to 100 listings + CSV bulk upload tool';
      case MonetizationProduct.goldMonthly:
        return 'Unlimited listings + API access + branded store';
    }
  }

  /// Pricing from Master Product Specification
  double get priceMwk {
    switch (this) {
      case MonetizationProduct.spotlight3Day:
        return 3500.00;
      case MonetizationProduct.spotlight7Day:
        return 6000.00;
      case MonetizationProduct.urgent7Day:
        return 1500.00;
      case MonetizationProduct.bumpUp5Pack:
        return 4500.00;
      case MonetizationProduct.silverMonthly:
        return 35000.00;
      case MonetizationProduct.goldMonthly:
        return 75000.00;
    }
  }

  /// Duration in days
  int get durationDays {
    switch (this) {
      case MonetizationProduct.spotlight3Day:
        return 3;
      case MonetizationProduct.spotlight7Day:
        return 7;
      case MonetizationProduct.urgent7Day:
        return 7;
      case MonetizationProduct.bumpUp5Pack:
        return 5;
      case MonetizationProduct.silverMonthly:
        return 30;
      case MonetizationProduct.goldMonthly:
        return 30;
    }
  }

  /// Database product key
  String get productKey {
    switch (this) {
      case MonetizationProduct.spotlight3Day:
        return 'spotlight_3day';
      case MonetizationProduct.spotlight7Day:
        return 'spotlight_7day';
      case MonetizationProduct.urgent7Day:
        return 'urgent_7day';
      case MonetizationProduct.bumpUp5Pack:
        return 'bump_up_5pack';
      case MonetizationProduct.silverMonthly:
        return 'silver_monthly';
      case MonetizationProduct.goldMonthly:
        return 'gold_monthly';
    }
  }

  /// Purchase allocation enum for financial ledger
  String get allocationEnum {
    switch (this) {
      case MonetizationProduct.spotlight3Day:
      case MonetizationProduct.spotlight7Day:
        return 'spotlight_ad';
      case MonetizationProduct.urgent7Day:
        return 'urgent_tag';
      case MonetizationProduct.bumpUp5Pack:
        return 'bump_up_pack';
      case MonetizationProduct.silverMonthly:
        return 'silver_sub';
      case MonetizationProduct.goldMonthly:
        return 'gold_sub';
    }
  }

  /// Whether this is an individual ad upgrade (vs merchant subscription)
  bool get isAdUpgrade {
    switch (this) {
      case MonetizationProduct.spotlight3Day:
      case MonetizationProduct.spotlight7Day:
      case MonetizationProduct.urgent7Day:
      case MonetizationProduct.bumpUp5Pack:
        return true;
      case MonetizationProduct.silverMonthly:
      case MonetizationProduct.goldMonthly:
        return false;
    }
  }

  /// Whether this is a merchant subscription
  bool get isSubscription => !isAdUpgrade;

  /// Premium tier enum value for products table
  String get premiumTierEnum {
    switch (this) {
      case MonetizationProduct.spotlight3Day:
      case MonetizationProduct.spotlight7Day:
        return 'spotlight';
      case MonetizationProduct.urgent7Day:
        return 'urgent';
      case MonetizationProduct.bumpUp5Pack:
        return 'bump_up';
      case MonetizationProduct.silverMonthly:
      case MonetizationProduct.goldMonthly:
        return 'none'; // subscriptions don't set premium_status on individual products
    }
  }
}