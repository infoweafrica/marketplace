/// African phone number validator supporting +254, +233, +234, +265, and more formats
class PhoneValidator {
  PhoneValidator._();

  /// Country phone patterns (after country code)
  static const Map<String, _PhonePattern> _patterns = {
    'KE': _PhonePattern(prefix: '+254', length: 12, localLength: 9),
    'NG': _PhonePattern(prefix: '+234', length: 13, localLength: 10),
    'GH': _PhonePattern(prefix: '+233', length: 12, localLength: 9),
    'UG': _PhonePattern(prefix: '+256', length: 12, localLength: 9),
    'TZ': _PhonePattern(prefix: '+255', length: 12, localLength: 9),
    'RW': _PhonePattern(prefix: '+250', length: 12, localLength: 9),
    'MW': _PhonePattern(prefix: '+265', length: 12, localLength: 9),
    'ZM': _PhonePattern(prefix: '+260', length: 12, localLength: 9),
    'ZA': _PhonePattern(prefix: '+27', length: 11, localLength: 9),
  };

  /// Validate a phone number for a given country code
  static bool isValid(String phone, String countryCode) {
    try {
      final normalized = normalize(phone, countryCode);
      final pattern = _patterns[countryCode.toUpperCase()];
      if (pattern == null) return false;
      return normalized.length == pattern.length &&
          normalized.startsWith(pattern.prefix);
    } catch (_) {
      return false;
    }
  }

  /// Normalize a phone number to E.164 format (+XXXYYYYYYYYY)
  static String normalize(String phone, String countryCode) {
    // Remove all non-digit characters
    String digits = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final pattern = _patterns[countryCode.toUpperCase()];

    if (pattern == null) {
      throw FormatException('Unsupported country code: $countryCode');
    }

    // If number starts with country prefix, strip it
    if (digits.startsWith('+')) {
      return digits;
    }

    // If it starts with 00 (international), replace with +
    if (digits.startsWith('00')) {
      return '+${digits.substring(2)}';
    }

    // If it starts with country code without +, add +
    if (digits.startsWith(pattern.prefix.substring(1))) {
      return '+$digits';
    }

    // If it starts with local 0, strip leading 0 and add prefix
    if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }

    return '${pattern.prefix}$digits';
  }

  /// Extract country code from phone number
  static String? detectCountry(String phone) {
    String digits = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (!digits.startsWith('+')) {
      digits = '+$digits';
    }

    for (final entry in _patterns.entries) {
      if (digits.startsWith(entry.value.prefix)) {
        return entry.key;
      }
    }
    return null;
  }

  /// Get the country code prefix for a given country
  static String getPrefix(String countryCode) {
    final pattern = _patterns[countryCode.toUpperCase()];
    return pattern?.prefix ?? '';
  }

  /// Format a phone number for display
  static String formatForDisplay(String phone, String countryCode) {
    final normalized = normalize(phone, countryCode);
    final prefix = getPrefix(countryCode);
    final local = normalized.substring(prefix.length);

    // Format as: +254 712 345 678
    if (local.length == 9) {
      return '$prefix ${local.substring(0, 3)} ${local.substring(3, 6)} ${local.substring(6, 9)}';
    } else if (local.length == 10) {
      return '$prefix ${local.substring(0, 3)} ${local.substring(3, 6)} ${local.substring(6, 10)}';
    }

    return normalized;
  }
}

class _PhonePattern {
  final String prefix;
  final int length;
  final int localLength;

  const _PhonePattern({
    required this.prefix,
    required this.length,
    required this.localLength,
  });
}
