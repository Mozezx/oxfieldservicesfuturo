import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app.dart';
import 'core/notifications/push_notifications_service.dart';
import 'core/storage/local_db.dart';

const _supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://pmsccdvhhhokormlvxww.supabase.co',
);
const _supabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: 'YOUR_SUPABASE_ANON_KEY',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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

  runApp(const ProviderScope(child: OxWorkerApp()));
}
