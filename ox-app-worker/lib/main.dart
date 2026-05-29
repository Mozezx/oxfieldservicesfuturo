import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app.dart';
import 'core/api/api_endpoints.dart';
import 'core/location/background_location_service.dart';
import 'core/notifications/push_notifications_service.dart';
import 'core/storage/local_db.dart';

const _supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://wobqqoqovtevhosvdxxb.supabase.co',
);
const _supabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue:
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6IndvYnFxb3FvdnRldmhvc3ZkeHhiIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzgzNDk0NjEsImV4cCI6MjA5MzkyNTQ2MX0.5i7BqO2j3lTauUGZLtNfc4ZfMwCmiDsT6loTZ9EwvOM',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ignore: avoid_print
  print('>>> SUPABASE_URL em uso: $_supabaseUrl');
  // ignore: avoid_print
  print('>>> API_BASE_URL em uso: ${ApiEndpoints.baseUrl}');

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  await Supabase.initialize(
    url: _supabaseUrl,
    anonKey: _supabaseAnonKey,
  );

  // Eagerly open sqflite + run one-shot migration from SharedPreferences.
  // Failures here must not block app start — the app degrades gracefully.
  try {
    await LocalDb.instance.db;
  } catch (_) {
    // Boot must continue; cache/outbox simply won't persist this session.
  }

  // Configure the foreground service for phase time tracking (M4). The service
  // is configured here but only spawned later by startTrackingPhase. iOS uses
  // the same call as a no-op placeholder until M5 wires region monitoring.
  try {
    await BackgroundLocationService.instance.initialize();
  } catch (_) {
    // Boot must continue even if the platform refuses to configure the service
    // (e.g. unsupported OS). The timer feature will surface a warning at use
    // time via the permission flow.
  }

  runApp(const ProviderScope(child: OxWorkerApp()));
}
