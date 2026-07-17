import 'dart:collection';

/// In-memory rate limiter for spam velocity lock.
///
/// Tracks user actions (listing creation, chat messages) and locks
/// accounts that exceed thresholds within time windows.
///
/// Spec thresholds:
/// - Max 5 listings in 10 minutes for unverified users
/// - Max 4 identical chat messages to different sellers in 10 minutes
class RateLimiter {
  final Map<String, List<DateTime>> _userActions = {};
  final int _maxActions;
  final Duration _window;
  final Map<String, DateTime> _restrictedUsers = {};

  /// [maxActions] - max events allowed in [window]
  /// [window] - sliding time window
  RateLimiter({
    int maxActions = 5,
    Duration window = const Duration(minutes: 10),
  })  : _maxActions = maxActions,
        _window = window;

  /// Check if an action should be allowed.
  /// Returns true if rate limited (blocked).
  bool checkAndRecord(String userId, String actionType, {int? customMax, Duration? customWindow}) {
    final max = customMax ?? _maxActions;
    final window = customWindow ?? _window;

    // Check if user is already banned/restricted
    if (_restrictedUsers.containsKey(userId)) {
      final restrictedAt = _restrictedUsers[userId]!;
      if (DateTime.now().difference(restrictedAt) < const Duration(hours: 24)) {
        return true; // Still restricted
      }
      // Restriction expired
      _restrictedUsers.remove(userId);
    }

    final key = '$userId:$actionType';
    final now = DateTime.now();

    _userActions[key] ??= [];
    // Clean old entries outside the window
    _userActions[key]!.removeWhere((t) => now.difference(t) > window);

    if (_userActions[key]!.length >= max) {
      // Auto-restrict user for 24 hours
      _restrictedUsers[userId] = now;
      return true;
    }

    _userActions[key]!.add(now);
    return false;
  }

  /// Get remaining actions for this user/action type in the current window
  int remainingActions(String userId, String actionType, {int? customMax}) {
    final max = customMax ?? _maxActions;
    final key = '$userId:$actionType';
    final now = DateTime.now();

    _userActions[key] ??= [];
    _userActions[key]!.removeWhere((t) => now.difference(t) > _window);

    return (max - _userActions[key]!.length).clamp(0, max);
  }

  /// Explicitly restrict a user (admin ban or auto-detected fraud)
  void restrictUser(String userId) {
    _restrictedUsers[userId] = DateTime.now();
  }

  /// Remove restriction
  void unrestrictUser(String userId) {
    _restrictedUsers.remove(userId);
    // Clear their action history too
    _userActions.removeWhere((key, _) => key.startsWith('$userId:'));
  }

  /// Check if user is currently restricted
  bool isRestricted(String userId) {
    if (!_restrictedUsers.containsKey(userId)) return false;
    final restrictedAt = _restrictedUsers[userId]!;
    if (DateTime.now().difference(restrictedAt) > const Duration(hours: 24)) {
      _restrictedUsers.remove(userId);
      return false;
    }
    return true;
  }

  /// Clear all data (useful for testing)
  void reset() {
    _userActions.clear();
    _restrictedUsers.clear();
  }
}

/// LRU cache for tracking identical chat messages
class DuplicateMessageDetector {
  final int _maxCacheSize;
  final LinkedHashMap<String, List<String>> _messageCache = LinkedHashMap();

  DuplicateMessageDetector({int maxCacheSize = 100}) : _maxCacheSize = maxCacheSize;

  /// Returns how many times this exact message has been sent by this user recently
  int recentCount(String userId, String messageText) {
    final messages = _messageCache[userId];
    if (messages == null) return 0;
    return messages.where((m) => m == messageText).length;
  }

  /// Record a message being sent
  void record(String userId, String messageText) {
    _messageCache.putIfAbsent(userId, () => []);
    _messageCache[userId]!.add(messageText);

    // Trim old entries if cache grows too large
    if (_messageCache.length > _maxCacheSize) {
      final oldestKey = _messageCache.keys.first;
      _messageCache.remove(oldestKey);
    }

    // Keep only last 20 messages per user
    if (_messageCache[userId]!.length > 20) {
      _messageCache[userId] = _messageCache[userId]!.sublist(_messageCache[userId]!.length - 20);
    }
  }

  void clear() => _messageCache.clear();
}