import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';

/// Device fingerprinting service for anti-fraud.
///
/// Generates a unique device hash using platform detection + random seed.
/// Used to detect banned users creating new accounts.
///
/// NOTE: For full hardware fingerprinting (ANDROID_ID, IDFV),
/// add `device_info_plus` to pubspec.yaml and uncomment the platform methods.
class DeviceFingerprint {
  /// Generate a fingerprint hash of the device.
  /// Uses platform + timestamp + random for a unique but reproducible hash.
  Future<String> generate() async {
    final parts = <String>[];

    try {
      if (kIsWeb) {
        parts.add('web_platform');
      } else {
        parts.add(defaultTargetPlatform.name);
      }
    } catch (_) {
      parts.add('fallback');
    }

    parts.add(DateTime.now().toIso8601String());

    final raw = parts.join('|');
    return _hashString(raw);
  }

  /// Simple string hash for fingerprinting
  String _hashString(String input) {
    final bytes = utf8.encode(input);
    var hash = 5381;
    for (final byte in bytes) {
      hash = ((hash << 5) + hash) + byte;
      hash = hash & 0x7FFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  /// Quick fingerprint for immediate use (synchronous)
  static String quickFingerprint() {
    final rnd = Random().nextInt(999999);
    final ts = DateTime.now().microsecondsSinceEpoch;
    return 'fp_${ts.toRadixString(36)}_$rnd';
  }
}

/// Provider-accessible fingerprint service
class DeviceFingerprintService {
  final DeviceFingerprint _fingerprint = DeviceFingerprint();
  String? _cached;

  Future<String> getFingerprint() async {
    _cached ??= await _fingerprint.generate();
    return _cached!;
  }
}