import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/l10n/locale_provider.dart';
import 'features/agent/agent_overlay.dart';
import 'core/location/worker_location_tracker.dart';
import 'core/notifications/push_notifications_service.dart';
import 'core/notifications/upload_progress_notification.dart';
import 'core/providers/domain_cache_invalidation.dart';
import 'core/realtime/realtime_sync_listener.dart';
import 'core/router/app_router.dart';
import 'core/sync/evidence_sync.dart';
import 'core/sync/prefetch_service.dart';
import 'core/sync/time_events_sync.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'core/widgets/ox_offline_banner.dart';
import 'features/auth/auth_controller.dart';
import 'features/execution/time/notifiers/time_session_notifier.dart';
import 'features/profile/profile_photo_prompt.dart';
import 'features/profile/stripe_connect_provider.dart';
import 'l10n/app_localizations.dart';

class OxWorkerApp extends ConsumerStatefulWidget {
  const OxWorkerApp({super.key});

  @override
  ConsumerState<OxWorkerApp> createState() => _OxWorkerAppState();
}

class _OxWorkerAppState extends ConsumerState<OxWorkerApp>
    with WidgetsBindingObserver {
  late final StreamSubscription<AuthState> _authSub;
  StreamSubscription<Uri>? _stripeConnectDeepLinkSub;

  static const _stripeConnectScheme = 'io.oxapp.worker';
  static const _stripeConnectHost = 'connect-return';

  /// RepaintBoundary que envolve o Navigator raiz, usado pelo modo feedback do
  /// AgentHost para capturar um print da rota visível no topo (inclui rotas
  /// full-screen empurradas acima do shell, como a Execução da Fase).
  static final _pageBoundaryKey = GlobalKey();

  /// Overlay dedicado do AgentHost (acima do Navigator). A GlobalKey garante que
  /// o elemento seja reaproveitado/reparentado em vez de recriado quando a árvore
  /// do builder muda (ex.: banner offline aparecendo/sumindo), evitando o erro
  /// "OverlayEntry already present in a different Overlay".
  final _agentOverlayKey = GlobalKey<OverlayState>();

  /// Entrada única e estável do AgentHost. Criada uma só vez (não no build) para
  /// nunca ser duplicada nem reinserida em outro Overlay.
  late final OverlayEntry _agentOverlayEntry = OverlayEntry(
    builder: (_) => AgentHost(pageBoundaryKey: _pageBoundaryKey),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _stripeConnectDeepLinkSub =
        AppLinks().uriLinkStream.listen(_onStripeConnectDeepLink);
    AppLinks().getInitialLink().then((uri) {
      if (uri != null) _onStripeConnectDeepLink(uri);
    });

    _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      final event = data.event;
      final session = data.session;

      if (event == AuthChangeEvent.signedOut) {
        ref.read(workerLocationTrackerProvider).stop();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) invalidateWorkerDomainCache(ref.invalidate);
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
        ref.read(workerLocationTrackerProvider).start().ignore();
        ref.read(evidenceSyncServiceProvider).flushQueue();
        ref.read(timeEventsSyncProvider).start();
        ref.read(prefetchServiceProvider).prefetchForActiveWorker().ignore();
        final provider = session.user.appMetadata['provider'] as String? ?? 'email';
        if (provider != 'email') {
          ref
              .read(authControllerProvider.notifier)
              .syncOAuthProfile(session.user)
              .ignore();
        }
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(evidenceSyncServiceProvider).start();
      ref.read(timeEventsSyncProvider).start();
      ref.read(uploadProgressNotificationProvider);
      final router = ref.read(routerProvider);
      final locale = ref.read(localeProvider);
      final l10n = lookupAppLocalizations(locale);
      PushNotificationsService(ref).initialize(
        router: router,
        channelName: l10n.pushChannelName,
        channelDescription: l10n.pushChannelDescription,
      );
      if (Supabase.instance.client.auth.currentSession != null) {
        ref.read(workerLocationTrackerProvider).start().ignore();
      }
    });
  }

  void _onStripeConnectDeepLink(Uri uri) {
    if (uri.scheme != _stripeConnectScheme || uri.host != _stripeConnectHost) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.invalidate(connectStatusProvider);
      ref.read(routerProvider).go('/profile');
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stripeConnectDeepLinkSub?.cancel();
    _authSub.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed &&
        mounted &&
        Supabase.instance.client.auth.currentSession != null) {
      ref.read(workerLocationTrackerProvider).start().ignore();
      ref.read(workerLocationTrackerProvider).refreshNow().ignore();
      invalidateWorkerDomainCache(ref.invalidate);
      ref.read(evidenceSyncServiceProvider).flushQueue();
      ref.read(timeEventsSyncProvider).kick();
      ref.read(prefetchServiceProvider).prefetchForActiveWorker().ignore();
      // Replay any geofence transitions iOS delivered while we were suspended.
      ref.read(timeSessionNotifierProvider.notifier).drainIosPendingEvents();
    } else if (state != AppLifecycleState.resumed) {
      ref.read(workerLocationTrackerProvider).stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(localeProvider);

    final themeMode = ref.watch(themeModeProvider);

    return RealtimeSyncListener(
      child: MaterialApp.router(
        title: lookupAppLocalizations(locale).appTitle,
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
        // O Stack é a raiz ESTÁVEL do builder: o Overlay do AgentHost fica num
        // índice fixo e nunca é recriado. O OxOfflineBanner vive dentro do 1.º
        // filho — quando ele aparece/some, só a subárvore de conteúdo muda de
        // estrutura, sem reparentar o Overlay (que é o que causava o erro
        // "OverlayEntry already present in a different Overlay").
        builder: (context, child) => Stack(
          children: [
            // Banner offline + boundary de captura. O banner fica FORA do
            // RepaintBoundary para não aparecer no print do feedback; o boundary
            // envolve o Navigator raiz inteiro para apanhar a rota visível no
            // topo (ex.: Execução da Fase), não só as tabs do shell.
            OxOfflineBanner(
              child: RepaintBoundary(
                key: _pageBoundaryKey,
                child: ProfilePhotoGate(
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
            // Overlay wrapper é necessário porque o AgentHost está acima do
            // Navigator (que normalmente provê o Overlay para Tooltip/Material).
            // Sem ele, IconButton → RawTooltip lança "No Overlay widget found".
            Overlay(
              key: _agentOverlayKey,
              initialEntries: [_agentOverlayEntry],
            ),
          ],
        ),
      ),
    );
  }
}
