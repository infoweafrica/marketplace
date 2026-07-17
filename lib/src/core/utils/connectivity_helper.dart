import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Helper for monitoring network connectivity
class ConnectivityHelper {
  final Connectivity _connectivity;

  ConnectivityHelper(this._connectivity);

  /// Check if device is currently online
  Future<bool> get isConnected async {
    final results = await _connectivity.checkConnectivity();
    return !results.contains(ConnectivityResult.none);
  }

  /// Stream of connectivity changes
  Stream<bool> get onConnectivityChanged {
    return _connectivity.onConnectivityChanged.map(
      (results) => !results.contains(ConnectivityResult.none),
    );
  }

  /// Check specific connection type
  Future<bool> get isWifi async {
    final results = await _connectivity.checkConnectivity();
    return results.contains(ConnectivityResult.wifi);
  }

  Future<bool> get isMobile async {
    final results = await _connectivity.checkConnectivity();
    return results.contains(ConnectivityResult.mobile);
  }
}

/// Wraps an API call with offline fallback behavior
class OfflineAwareCall<T> {
  final ConnectivityHelper _connectivity;

  OfflineAwareCall(this._connectivity);

  /// Execute a network call with offline fallback
  /// Returns [Left(Failure)] on error, [Right(T)] on success
  Future<T> execute({
    required Future<T> Function() online,
    required T Function()? offline,
    String offlineMessage = 'You are offline. Showing cached data.',
  }) async {
    final isConnected = await _connectivity.isConnected;

    if (isConnected) {
      try {
        return await online();
      } catch (e) {
        // If online call fails, try offline fallback
        if (offline != null) {
          return offline();
        }
        rethrow;
      }
    } else {
      // Offline
      if (offline != null) {
        return offline();
      }
      throw OfflineException(offlineMessage);
    }
  }
}

class OfflineException implements Exception {
  final String message;
  const OfflineException(this.message);

  @override
  String toString() => 'OfflineException: $message';
}
