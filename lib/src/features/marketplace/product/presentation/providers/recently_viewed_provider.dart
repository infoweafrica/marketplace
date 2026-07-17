import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Persisted list of recently viewed product IDs.
///
/// - Max 20 IDs, most recent first
/// - No duplicates (existing ID gets moved to front)
/// - Stored in Hive box 'recently_viewed' under key 'ids'
class RecentlyViewedNotifier extends StateNotifier<List<String>> {
  static const _boxName = 'recently_viewed';
  static const _key = 'ids';
  static const int _maxItems = 20;

  RecentlyViewedNotifier() : super([]) {
    _loadFromDisk();
  }

  Box<dynamic>? _box;

  Future<void> _loadFromDisk() async {
    try {
      _box = await Hive.openBox<dynamic>(_boxName);
      final raw = _box?.get(_key);
      if (raw is String && raw.isNotEmpty) {
        final decoded = (jsonDecode(raw) as List<dynamic>).cast<String>();
        // Keep only at most _maxItems from storage
        state = decoded.take(_maxItems).toList();
      } else if (raw is List) {
        state = raw.cast<String>().take(_maxItems).toList();
      }
    } catch (_) {
      state = [];
    }
  }

  Future<void> _saveToDisk() async {
    try {
      await _box?.put(_key, jsonEncode(state));
    } catch (_) {
      // Silently fail — this is a non-critical UX feature
    }
  }

  /// Record a viewed product ID. Moves to front, removes duplicates, caps at 20.
  void recordView(String productId) {
    if (productId.isEmpty) return;

    final updated = List<String>.from(state);
    updated.remove(productId); // Remove duplicate if exists
    updated.insert(0, productId); // Push to front
    if (updated.length > _maxItems) {
      updated.removeRange(_maxItems, updated.length);
    }
    state = updated;
    _saveToDisk(); // fire-and-forget persistence
  }

  /// Returns the current list of recently viewed product IDs.
  List<String> get recentIds => state;
}

final recentlyViewedProvider =
    StateNotifierProvider<RecentlyViewedNotifier, List<String>>((ref) {
  return RecentlyViewedNotifier();
});