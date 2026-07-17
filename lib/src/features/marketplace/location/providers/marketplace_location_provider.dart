import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Supported marketplace cities in Malawi.
const supportedCities = <String>[
  'Lilongwe',
  'Blantyre',
  'Mzuzu',
  'Zomba',
  'Mangochi',
];

/// Persisted selected city state.
///
/// Default: 'Lilongwe'
/// Stored in Hive box 'marketplace_location' under key 'selected_city'.
class MarketplaceLocationNotifier extends StateNotifier<String> {
  static const _boxName = 'marketplace_location';
  static const _key = 'selected_city';
  static const _defaultCity = 'Lilongwe';

  MarketplaceLocationNotifier() : super(_defaultCity) {
    _loadFromDisk();
  }

  Box<dynamic>? _box;

  Future<void> _loadFromDisk() async {
    try {
      _box = await Hive.openBox<dynamic>(_boxName);
      final stored = _box?.get(_key);
      if (stored is String && supportedCities.contains(stored)) {
        state = stored;
      }
    } catch (_) {
      state = _defaultCity;
    }
  }

  Future<void> _saveToDisk() async {
    try {
      await _box?.put(_key, state);
    } catch (_) {
      // non-critical — silently fail
    }
  }

  /// Change the selected city. Only accepts supported cities.
  Future<void> setCity(String city) async {
    if (!supportedCities.contains(city)) return;
    if (city == state) return;
    state = city;
    await _saveToDisk();
  }

  /// Formatted display string for the top bar.
  String get displayLabel => '📍 $state, Malawi';
}

final marketplaceLocationProvider =
    StateNotifierProvider<MarketplaceLocationNotifier, String>((ref) {
  return MarketplaceLocationNotifier();
});