import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Offline-capable sync action types.
enum SyncActionType {
  createListing,
  updateListing,
  deleteListing,
  sendMessage,
  createOrder,
  reportListing,
  saveAlert,
  updateProfile,
}

/// A queued action that will be executed when connectivity returns.
class SyncAction {
  final String id;
  final SyncActionType type;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  int retryCount;
  DateTime? lastAttemptAt;

  SyncAction({
    required this.id,
    required this.type,
    required this.payload,
    DateTime? createdAt,
    this.retryCount = 0,
    this.lastAttemptAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'payload': payload,
        'created_at': createdAt.toIso8601String(),
        'retry_count': retryCount,
        'last_attempt_at': lastAttemptAt?.toIso8601String(),
      };

  factory SyncAction.fromJson(Map<String, dynamic> json) => SyncAction(
        id: json['id'] as String,
        type: SyncActionType.values.firstWhere((e) => e.name == json['type']),
        payload: Map<String, dynamic>.from(json['payload'] as Map),
        createdAt: DateTime.parse(json['created_at'] as String),
        retryCount: (json['retry_count'] as num?)?.toInt() ?? 0,
        lastAttemptAt: json['last_attempt_at'] != null
            ? DateTime.parse(json['last_attempt_at'] as String)
            : null,
      );
}

/// Offline-first sync queue service.
///
/// When the device is offline, user actions are queued locally in Hive.
/// When connectivity returns, queued actions are processed in FIFO order.
/// Failed actions are retried up to 3 times.
class SyncQueueService {
  static const _boxName = 'sync_queue';
  static const _maxRetries = 3;

  final Connectivity _connectivity;
  Box<Map>? _box;
  StreamSubscription? _connectivitySub;
  bool _isProcessing = false;

  final Map<SyncActionType, Future<Map<String, dynamic>> Function(SyncAction)> _handlers = {};

  SyncQueueService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  Future<void> init({
    required Map<SyncActionType, Future<Map<String, dynamic>> Function(SyncAction)> handlers,
  }) async {
    _box = await Hive.openBox<Map>(_boxName);
    _handlers.addAll(handlers);
    await processQueue();
    _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
      final hasConnection = results.any((r) => r != ConnectivityResult.none);
      if (hasConnection) processQueue();
    });
  }

  Future<void> enqueue(SyncActionType type, Map<String, dynamic> payload) async {
    final action = SyncAction(
      id: '${DateTime.now().millisecondsSinceEpoch}_${type.name}',
      type: type,
      payload: payload,
    );
    await _box?.put(action.id, action.toJson());
    if (await _hasConnection()) await processQueue();
  }

  Future<int> processQueue() async {
    if (_isProcessing) return 0;
    _isProcessing = true;
    var processed = 0;
    try {
      final actions = _getQueuedActions();
      for (final action in actions) {
        final handler = _handlers[action.type];
        if (handler == null) {
          await _box?.delete(action.id);
          continue;
        }
        try {
          await handler(action).timeout(const Duration(seconds: 30));
          await _box?.delete(action.id);
          processed++;
        } catch (_) {
          action.retryCount++;
          action.lastAttemptAt = DateTime.now();
          if (action.retryCount >= _maxRetries) {
            await _box?.delete(action.id);
          } else {
            await _box?.put(action.id, action.toJson());
          }
          break;
        }
      }
    } finally {
      _isProcessing = false;
    }
    return processed;
  }

  int get pendingCount => _box?.length ?? 0;

  List<SyncAction> _getQueuedActions() {
    if (_box == null) return [];
    return _box!.values
        .map((m) => SyncAction.fromJson(Map<String, dynamic>.from(m)))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<bool> _hasConnection() async {
    final result = await _connectivity.checkConnectivity();
    return result.any((r) => r != ConnectivityResult.none);
  }

  Future<void> dispose() async {
    await _connectivitySub?.cancel();
    await _box?.close();
  }
}