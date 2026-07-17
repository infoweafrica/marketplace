import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';

/// Secure storage wrapper using Hive (encrypted in production)
/// For production, use flutter_secure_storage for sensitive data
class SecureStorage {
  final Box _box;

  SecureStorage._(this._box);

  static Future<SecureStorage> create(String boxName) async {
    final box = await Hive.openBox(boxName);
    return SecureStorage._(box);
  }

  /// Store a string value
  Future<void> put(String key, String value) async {
    await _box.put(key, value);
  }

  /// Read a string value
  String? get(String key) {
    return _box.get(key);
  }

  /// Store an object as JSON
  Future<void> putJson(String key, Map<String, dynamic> value) async {
    await _box.put(key, jsonEncode(value));
  }

  /// Read an object from JSON
  Map<String, dynamic>? getJson(String key) {
    final value = _box.get(key);
    if (value == null) return null;
    return jsonDecode(value as String);
  }

  /// Remove a value
  Future<void> remove(String key) async {
    await _box.delete(key);
  }

  /// Clear all values
  Future<void> clear() async {
    await _box.clear();
  }

  /// Check if key exists
  bool containsKey(String key) {
    return _box.containsKey(key);
  }

  // Common keys
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userIdKey = 'user_id';
  static const String userPhoneKey = 'user_phone';
  static const String userRoleKey = 'user_role';
  static const String selectedCountryKey = 'selected_country';
  static const String selectedCurrencyKey = 'selected_currency';
}

/// In-memory storage for non-persistent data (sessions, etc.)
class SessionStorage {
  final Map<String, dynamic> _data = {};

  void put(String key, dynamic value) {
    _data[key] = value;
  }

  T? get<T>(String key) {
    final value = _data[key];
    if (value is T) return value;
    return null;
  }

  void remove(String key) {
    _data.remove(key);
  }

  void clear() {
    _data.clear();
  }

  bool containsKey(String key) {
    return _data.containsKey(key);
  }
}
