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
import '../providers/domain_cache_invalidation.dart';
import '../router/notification_route_helper.dart';

final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  final opts = DefaultFirebaseOptions.currentPlatform;
  if (opts.projectId.isEmpty || opts.appId.isEmpty || opts.messagingSenderId.isEmpty) return;
  await Firebase.initializeApp(options: opts);
}

class PushNotificationsService {
  PushNotificationsService(this._ref);
  final WidgetRef _ref;

  Future<void> initialize({GoRouter? router}) async {
    try {
      final opts = DefaultFirebaseOptions.currentPlatform;
      if (opts.projectId.isEmpty || opts.appId.isEmpty || opts.messagingSenderId.isEmpty) return;

      await Firebase.initializeApp(options: opts);
      await _setupLocalNotifications();

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      final token = await messaging.getToken();
      if (token != null) await _registerToken(token);
      FirebaseMessaging.instance.onTokenRefresh.listen(_registerToken);

      FirebaseMessaging.onMessage.listen((message) async {
        await _showLocalNotification(message);
        applyAdminRealtimeScopesFromFcm(_ref, message.data['scopes']?.toString());
      });

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        applyAdminRealtimeScopesFromFcm(_ref, message.data['scopes']?.toString());
        _handleNavigation(router, message.data);
      });

      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handleNavigation(router, initial.data);
        });
      }
    } catch (e, st) {
      debugPrint('Push init failed: $e\n$st');
    }
  }

  Future<void> _registerToken(String token) async {
    final dio = _ref.read(apiClientProvider).dio;
    try {
      await dio.post(
        ApiEndpoints.usersDeviceTokens,
        data: {'token': token, 'platform': kIsWeb ? 'web' : (Platform.isIOS ? 'ios' : 'android')},
      );
    } catch (e) {
      debugPrint('Failed to register FCM token: $e');
    }
  }

  Future<void> _setupLocalNotifications() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _localNotifications.initialize(const InitializationSettings(android: android, iOS: ios));

    const channel = AndroidNotificationChannel(
      'admin_high',
      'Alertas Admin',
      importance: Importance.high,
      description: 'Notificacoes administrativas prioritarias',
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    final title = message.notification?.title ?? message.data['title']?.toString() ?? 'OX Admin';
    final body = message.notification?.body ?? message.data['body']?.toString() ?? '';
    if (title.isEmpty && body.isEmpty) return;

    await _localNotifications.show(
      message.hashCode,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'admin_high',
          'Alertas Admin',
          channelDescription: 'Notificacoes administrativas prioritarias',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  void _handleNavigation(GoRouter? router, Map<String, dynamic> data) {
    if (router == null) return;
    if (handleAdminFcmAssignmentRoutes(router, data)) return;

    final type = data['type']?.toString();
    final entityId = data['entityId']?.toString() ?? data['projectId']?.toString() ?? '';

    switch (type) {
      case 'project_created':
      case 'phase_validated':
        if (entityId.isNotEmpty) {
          goThenPushDetail(router, basePath: '/projects', detailPath: '/projects/$entityId');
          return;
        }
        break;
      case 'project_matched':
        if (entityId.isNotEmpty) {
          router.go('/matching/$entityId');
          return;
        }
        break;
      case 'worker_rated':
        if (entityId.isNotEmpty) {
          goThenPushDetail(router, basePath: '/workers', detailPath: '/workers/$entityId');
          return;
        }
        break;
      case 'escrow_released':
      case 'payment_transferred':
        router.go('/payments');
        return;
      default:
        break;
    }
    router.go('/notifications');
  }
}
