import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../firebase_options.dart';
import '../api/api_client.dart';
import '../api/api_endpoints.dart';

final FlutterLocalNotificationsPlugin _localNotifications =
    FlutterLocalNotificationsPlugin();

bool _firebaseReady(FirebaseOptions o) {
  return o.projectId.isNotEmpty &&
      o.apiKey.isNotEmpty &&
      o.appId.isNotEmpty &&
      o.messagingSenderId.isNotEmpty;
}

String _devicePlatform() {
  if (kIsWeb) return 'web';
  if (Platform.isIOS) return 'ios';
  return 'android';
}

Future<void> registerInspectorFcmToken(String token, WidgetRef ref) async {
  try {
    final dio = ref.read(apiClientProvider).dio;
    final me = await dio.get<Map<String, dynamic>>(ApiEndpoints.authMe);
    final userId = me.data?['id'] as String?;
    if (userId == null || userId.isEmpty) return;
    await dio.post(
      ApiEndpoints.usersDeviceTokens,
      data: {'token': token, 'platform': _devicePlatform()},
    );
  } catch (e) {
    debugPrint('Inspector FCM register token failed: $e');
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  final opts = DefaultFirebaseOptions.currentPlatform;
  if (!_firebaseReady(opts)) return;
  await Firebase.initializeApp(options: opts);
}

class PushNotificationsService {
  PushNotificationsService(this._ref);

  final WidgetRef _ref;

  Future<void> initialize({GoRouter? router}) async {
    try {
      final opts = DefaultFirebaseOptions.currentPlatform;
      if (!_firebaseReady(opts)) {
        debugPrint(
          'Inspector PushNotifications: Firebase não configurado — '
          'registar o app no Firebase Console e fornecer FIREBASE_ANDROID_APP_ID via --dart-define.',
        );
        return;
      }

      await Firebase.initializeApp(options: opts);

      await _setupLocalNotifications();

      final messaging = FirebaseMessaging.instance;
      if (Platform.isIOS) {
        await messaging.requestPermission(alert: true, badge: true, sound: true);
      } else if (Platform.isAndroid) {
        await messaging.requestPermission();
      }

      final token = await messaging.getToken();
      if (token != null) {
        await registerInspectorFcmToken(token, _ref);
      }

      FirebaseMessaging.instance.onTokenRefresh.listen((t) {
        registerInspectorFcmToken(t, _ref);
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage msg) async {
        await _showLocalNotification(msg);
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage msg) {
        _handleNavigation(router, msg.data);
      });

      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handleNavigation(router, initial.data);
        });
      }
    } catch (e, st) {
      debugPrint('Inspector PushNotifications init error: $e\n$st');
    }
  }

  Future<void> _setupLocalNotifications() async {
    const android = AndroidInitializationSettings('ic_stat_ox');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _localNotifications.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.requestNotificationsPermission();

    final channel = AndroidNotificationChannel(
      'ox_inspector',
      'OX Inspector',
      description: 'Notificações do inspetor de qualidade OX',
      importance: Importance.high,
    );
    await androidPlugin?.createNotificationChannel(channel);
  }

  Future<void> _showLocalNotification(RemoteMessage msg) async {
    final n = msg.notification;
    final title = n?.title ?? msg.data['title'] as String? ?? 'OX Inspector';
    final body = n?.body ?? msg.data['body'] as String? ?? '';
    if (title.isEmpty && body.isEmpty) return;

    await _localNotifications.show(
      msg.hashCode,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'ox_inspector',
          'OX Inspector',
          channelDescription: 'Notificações do inspetor de qualidade OX',
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_stat_ox',
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: msg.data.isNotEmpty ? msg.data.toString() : null,
    );
  }

  void _handleNavigation(GoRouter? router, Map<String, dynamic> data) {
    if (router == null) return;
    final entityType = data['entityType'] as String? ?? '';
    final entityId = data['entityId'] as String? ?? '';

    if (entityId.isEmpty) {
      router.push('/notifications');
      return;
    }

    switch (entityType) {
      case 'phase':
        router.push('/reviews/$entityId');
        break;
      case 'project':
        router.go('/home');
        break;
      default:
        router.push('/notifications');
    }
  }
}
