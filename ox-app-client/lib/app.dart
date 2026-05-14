import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/l10n/locale_provider.dart';
import 'core/l10n/preferred_locale_session_hook.dart';
import 'core/notifications/push_notifications_service.dart';
import 'core/providers/domain_cache_invalidation.dart';
import 'core/realtime/realtime_sync_listener.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'features/auth/auth_controller.dart';
import 'features/profile/profile_photo_prompt.dart';
import 'features/public_project/public_link_parser.dart';
import 'l10n/app_localizations.dart';

class OxApp extends ConsumerStatefulWidget {
  const OxApp({super.key});

  @override
  ConsumerState<OxApp> createState() => _OxAppState();
}

class _OxAppState extends ConsumerState<OxApp> with WidgetsBindingObserver {
  late final StreamSubscription<AuthState> _authSub;
  StreamSubscription<Uri>? _publicPortalDeepLinkSub;
  final AppLinks _appLinks = AppLinks();

  void _applySystemUiStyle(ThemeMode mode) {
    final isDark = mode == ThemeMode.dark;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarColor:
          isDark ? const Color(0xFF0A0F1E) : const Color(0xFFF5F7FA),
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    ));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _applySystemUiStyle(ref.read(themeModeProvider)),
    );

    _publicPortalDeepLinkSub =
        _appLinks.uriLinkStream.listen(_onPublicPortalDeepLink);
    _appLinks.getInitialLink().then((uri) {
      if (uri != null) _onPublicPortalDeepLink(uri);
    });

    _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      final event = data.event;
      final session = data.session;

      if (event == AuthChangeEvent.signedOut) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) invalidateClientDomainCache(ref);
        });
        return;
      }

      if (event == AuthChangeEvent.passwordRecovery) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) ref.read(routerProvider).push('/reset-password');
        });
        return;
      }

      if (event == AuthChangeEvent.signedIn && session != null) {
        final provider = session.user.appMetadata['provider'] as String? ?? 'email';
        if (provider != 'email') {
          // Sync OAuth user profile in background
          ref
              .read(authControllerProvider.notifier)
              .syncOAuthProfile(session.user)
              .ignore();
        }
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final router = ref.read(routerProvider);
      final l = lookupAppLocalizations(ref.read(localeProvider));
      PushNotificationsService(ref).initialize(
        router: router,
        channelName: l.pushChannelName,
        channelDescription: l.pushChannelDescription,
      );
    });
  }

  void _onPublicPortalDeepLink(Uri uri) {
    final token = parsePublicProjectTokenFromUri(uri);
    if (token == null || token.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(routerProvider).go(
            '/public-project/${Uri.encodeComponent(token)}',
          );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _publicPortalDeepLinkSub?.cancel();
    _authSub.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed &&
        mounted &&
        Supabase.instance.client.auth.currentSession != null) {
      invalidateClientDomainCache(ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);

    ref.listen<ThemeMode>(themeModeProvider, (_, mode) => _applySystemUiStyle(mode));

    return RealtimeSyncListener(
      child: PreferredLocaleSessionSync(
        child: ProfilePhotoGate(
          child: MaterialApp.router(
            title: lookupAppLocalizations(locale).appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            routerConfig: router,
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: supportedLocales,
          ),
        ),
      ),
    );
  }
}
