import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

class OxInspectorApp extends ConsumerStatefulWidget {
  const OxInspectorApp({super.key});

  @override
  ConsumerState<OxInspectorApp> createState() => _OxInspectorAppState();
}

class _OxInspectorAppState extends ConsumerState<OxInspectorApp> {
  late final StreamSubscription<AuthState> _authSub;

  @override
  void initState() {
    super.initState();
    _authSub =
        Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      final router = ref.read(routerProvider);
      if (data.event == AuthChangeEvent.signedOut) {
        router.go('/login');
      } else if (data.event == AuthChangeEvent.signedIn) {
        router.go('/home');
      }
    });
  }

  @override
  void dispose() {
    _authSub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'OX Inspetor',
      theme: AppTheme.light,
      routerConfig: router,
      locale: const Locale('pt'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('pt'), Locale('en')],
      debugShowCheckedModeBanner: false,
    );
  }
}
