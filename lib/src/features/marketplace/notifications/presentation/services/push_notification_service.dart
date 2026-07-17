import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Central push notification service — handles FCM + local display
/// Ensures notifications ring + vibrate even when app is closed
final pushNotificationServiceProvider = Provider<PushNotificationService>((
  ref,
) {
  return PushNotificationService();
});

class PushNotificationService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  // ─── Android ring/vibrate channels ───
  static const String _chatChannelId = 'weafrica_chat';
  static const String _ordersChannelId = 'weafrica_orders';
  static const String _generalChannelId = 'weafrica_general';

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  // Stream controller so the app can react to notification taps
  final _onMessageTap = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onMessageTap => _onMessageTap.stream;

  Future<void> initialize() async {
    // ─── Platform settings ───
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    final initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _local.initialize(settings: initSettings);

    // Handle notification taps when app is in foreground
    _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();

    // ─── Create Android notification channels with ring + vibrate ───
    if (!kIsWeb && Platform.isAndroid) {
      await _createChannel(
        id: _chatChannelId,
        name: 'Chat Messages',
        description: 'Message notifications from buyers and sellers',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );
      await _createChannel(
        id: _ordersChannelId,
        name: 'Orders',
        description: 'Order confirmations and updates',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );
      await _createChannel(
        id: _generalChannelId,
        name: 'General',
        description: 'Other marketplace notifications',
        importance: Importance.defaultImportance,
        playSound: true,
        enableVibration: true,
      );
    }

    // ─── Request permissions (iOS) ───
    await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      criticalAlert: true,
    );

    // ─── Get FCM token ───
    _fcmToken = await _fcm.getToken();
    debugPrint('FCM Token: $_fcmToken');

    // ─── Listen for token refresh ───
    _fcm.onTokenRefresh.listen((token) {
      _fcmToken = token;
      debugPrint('FCM Token refreshed: $token');
    });

    // ─── Handle notification tap when app in background ───
    await _configureNotificationTap();

    // ─── Foreground messages → show local notification ───
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // ─── App opened from terminated state via notification tap ───
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _onMessageTap.add(message.data);
    });

    // ─── Check if app was opened from terminated state ───
    final initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      Future.delayed(const Duration(milliseconds: 500), () {
        _onMessageTap.add(initialMessage.data);
      });
    }
  }

  Future<void> _configureNotificationTap() async {
    final details = await _local.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp ?? false) {
      final payload = details!.notificationResponse?.payload;
      if (payload != null) {
        final data = jsonDecode(payload) as Map<String, dynamic>;
        _onMessageTap.add(data);
      }
    }
  }

  Future<void> _createChannel({
    required String id,
    required String name,
    required String description,
    Importance importance = Importance.max,
    bool playSound = true,
    bool enableVibration = true,
  }) async {
    final androidChannel = AndroidNotificationChannel(
      id,
      name,
      description: description,
      importance: importance,
      playSound: playSound,
      enableVibration: enableVibration,
      vibrationPattern: Int64List.fromList([0, 400, 200, 400]),
    );

    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(androidChannel);
  }

  /// Show a local notification (for in-app triggers like chat)
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String type = 'general',
    String? payload,
  }) async {
    final channelId = _channelForType(type);
    await _local.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelId == _chatChannelId ? 'Chat Messages' : 'Notifications',
          channelDescription: 'Notification',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 400, 200, 400]),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: payload,
    );
  }

  /// Handle a foreground FCM message — show local notification with ring+vibrate
  void _handleForegroundMessage(RemoteMessage message) {
    final data = message.data;
    final title = message.notification?.title ?? data['title'] ?? 'New Message';
    final body = message.notification?.body ?? data['body'] ?? '';
    final type = data['type'] ?? 'general';

    showLocalNotification(
      title: title,
      body: body,
      type: type,
      payload: jsonEncode(data),
    );
  }

  String _channelForType(String type) {
    switch (type) {
      case 'chat':
      case 'message':
        return _chatChannelId;
      case 'order':
      case 'payment':
        return _ordersChannelId;
      default:
        return _generalChannelId;
    }
  }

  Future<void> dispose() async {
    await _onMessageTap.close();
  }
}

/// Provider that exposes the FCM token once available
final fcmTokenProvider = FutureProvider<String?>((ref) async {
  final service = ref.read(pushNotificationServiceProvider);
  return service.fcmToken;
});
