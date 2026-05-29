import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../firebase_options.dart';
import '../api/api_client.dart';
import '../api/api_endpoints.dart';
import '../router/notification_route_helper.dart';
import '../providers/domain_cache_invalidation.dart';

/// Instância compartilhada — usada pelo serviço de push E pelo de upload.
final sharedLocalNotifications = FlutterLocalNotificationsPlugin();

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

String? _fcmScopesString(Map<String, dynamic> data) {
  final s = data['scopes'];
  if (s is String && s.isNotEmpty) return s;
  return null;
}

/// POST /users/device-tokens só depois de existir perfil em GET /auth/me.
Future<void> registerFcmTokenWithBackend(Dio dio, String token) async {
  try {
    final me = await dio.get<Map<String, dynamic>>(ApiEndpoints.authMe);
    final appUserId = me.data?['id'] as String?;
    if (appUserId == null || appUserId.isEmpty) {
      debugPrint(
        'Register FCM token skipped: perfil ainda não existe (faça POST /auth/sync).',
      );
      return;
    }
    await dio.post(
      ApiEndpoints.usersDeviceTokens,
      data: {
        'token': token,
        'platform': _devicePlatform(),
      },
    );
  } catch (e) {
    debugPrint('Register FCM token failed: $e');
  }
}

/// Após login/registo/sync OAuth, envia o token FCM ao backend.
Future<void> syncFcmTokenAfterAuthSync(Dio dio) async {
  try {
    final opts = DefaultFirebaseOptions.currentPlatform;
    if (!_firebaseReady(opts)) return;
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: opts);
    }
    if (Platform.isAndroid) {
      await Permission.notification.request();
    }
    final messaging = FirebaseMessaging.instance;
    if (Platform.isIOS) {
      await messaging.requestPermission(alert: true, badge: true, sound: true);
    } else if (Platform.isAndroid) {
      await messaging.requestPermission();
    }
    final token = await messaging.getToken();
    if (token != null) await registerFcmTokenWithBackend(dio, token);
  } catch (e) {
    debugPrint('syncFcmTokenAfterAuthSync: $e');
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

  Future<void> initialize({
    GoRouter? router,
    String channelName = 'OX Notificações',
    String channelDescription = 'Notificações do OX Field Services',
  }) async {
    try {
      final opts = DefaultFirebaseOptions.currentPlatform;
      if (!_firebaseReady(opts)) {
        debugPrint(
          'PushNotifications: Firebase options incompletas — defina FIREBASE_* via --dart-define ou flutterfire configure.',
        );
        return;
      }

      await Firebase.initializeApp(options: opts);

      await _setupLocalNotifications(
        channelName: channelName,
        channelDescription: channelDescription,
      );

      if (Platform.isAndroid) {
        await Permission.notification.request();
      }

      final messaging = FirebaseMessaging.instance;
      if (Platform.isIOS) {
        await messaging.requestPermission(alert: true, badge: true, sound: true);
      } else if (Platform.isAndroid) {
        await messaging.requestPermission();
      }

      final token = await messaging.getToken();
      if (token != null) {
        await _registerToken(token);
      }

      FirebaseMessaging.instance.onTokenRefresh.listen(_registerToken);

      FirebaseMessaging.onMessage.listen((RemoteMessage msg) async {
        await _showLocalNotification(
          msg,
          channelName: channelName,
          channelDescription: channelDescription,
        );
        applyWorkerRealtimeScopesFromFcm(
          _ref.invalidate,
          _fcmScopesString(msg.data),
          resourceId: msg.data['resourceId'] as String?,
        );
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage msg) {
        applyWorkerRealtimeScopesFromFcm(
          _ref.invalidate,
          _fcmScopesString(msg.data),
          resourceId: msg.data['resourceId'] as String?,
        );
        _handleNavigation(router, msg.data);
      });

      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          applyWorkerRealtimeScopesFromFcm(
            _ref.invalidate,
            _fcmScopesString(initial.data),
            resourceId: initial.data['resourceId'] as String?,
          );
          _handleNavigation(router, initial.data);
        });
      }
    } catch (e, st) {
      debugPrint('PushNotifications init error: $e\n$st');
    }
  }

  Future<void> _registerToken(String token) async {
    try {
      final dio = _ref.read(apiClientProvider).dio;
      await registerFcmTokenWithBackend(dio, token);
    } catch (e) {
      debugPrint('Failed to register FCM token: $e');
    }
  }

  Future<void> _setupLocalNotifications({
    required String channelName,
    required String channelDescription,
  }) async {
    const android = AndroidInitializationSettings('ic_stat_ox');
    const ios = DarwinInitializationSettings();
    await sharedLocalNotifications.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    final androidImpl = sharedLocalNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidImpl?.createNotificationChannel(AndroidNotificationChannel(
      'ox_default',
      channelName,
      description: channelDescription,
      importance: Importance.high,
    ));

    // Canal silencioso para progresso de upload (sem som/vibração).
    await androidImpl?.createNotificationChannel(
      const AndroidNotificationChannel(
        'ox_upload',
        'File Uploads',
        importance: Importance.low,
        enableVibration: false,
        playSound: false,
        showBadge: false,
      ),
    );
  }

  Future<void> _showLocalNotification(
    RemoteMessage msg, {
    required String channelName,
    required String channelDescription,
  }) async {
    final n = msg.notification;
    final title = n?.title ?? msg.data['title'] ?? 'OX';
    final body = n?.body ?? msg.data['body'] ?? '';
    if (title.isEmpty && body.isEmpty) return;

    await sharedLocalNotifications.show(
      msg.hashCode,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'ox_default',
          channelName,
          channelDescription: channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_stat_ox',
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: msg.data.isNotEmpty ? msg.data.toString() : null,
    );
  }

  void _handleNavigation(GoRouter? router, Map<String, dynamic> data) {
    if (router == null) return;
    if (handleWorkerFcmAssignmentRoutes(router, data)) return;

    final entityType = '${data['entityType'] ?? ''}';
    final entityId = '${data['entityId'] ?? ''}';
    if (entityId.isEmpty) {
      router.push('/notifications');
      return;
    }

    switch (entityType) {
      case 'project':
        goThenPushDetail(
          router,
          basePath: '/home',
          detailPath: '/jobs/$entityId',
        );
        break;
      case 'phase':
        goThenPushDetail(
          router,
          basePath: '/home',
          detailPath: '/execution/$entityId',
        );
        break;
      case 'contract':
      case 'escrow':
        router.go('/payments');
        break;
      default:
        router.push('/notifications');
    }
  }
}
