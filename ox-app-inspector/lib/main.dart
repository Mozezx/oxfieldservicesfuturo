import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app.dart';

const _supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://wobqqoqovtevhosvdxxb.supabase.co',
);
const _supabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue:
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6IndvYnFxb3FvdnRldmhvc3ZkeHhiIiwicm9sZSI6ImFub24iLCJpYXQiOjE3MzY3ODkzMjgsImV4cCI6MjA1MjM2NTMyOH0.U-C68K8O3MxF6m2X07iQDqMMh6JWm2JtITdmfGw5hSA',
);
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: _supabaseUrl,
    anonKey: _supabaseAnonKey,
  );

  runApp(const ProviderScope(child: OxInspectorApp()));
}
