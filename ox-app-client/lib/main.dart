import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:dio/dio.dart';
import 'app.dart';
import 'core/api/api_endpoints.dart';
import 'core/notifications/push_notifications_service.dart';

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

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  await Supabase.initialize(
    url: _supabaseUrl,
    anonKey: _supabaseAnonKey,
  );

  // Busca a publishable key do backend (endpoint público).
  // Em caso de falha, segue sem Stripe — telas de pagamento avisam.
  try {
    final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl));
    final res = await dio.get('/payments/config');
    final pk = (res.data?['publishableKey'] as String?) ?? '';
    if (pk.isNotEmpty) {
      Stripe.publishableKey = pk;
      Stripe.merchantIdentifier = 'merchant.com.ox.fieldservices';
      await Stripe.instance.applySettings();
    }
  } catch (_) {
    // App segue funcional para fluxos não-Stripe
  }

  runApp(const ProviderScope(child: OxApp()));
}
