import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/locale_provider.dart';
import 'core/notifications/push_notifications_service.dart';
import 'core/realtime/realtime_sync_listener.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';

class OxAdminApp extends ConsumerStatefulWidget {
  const OxAdminApp({super.key});

  @override
  ConsumerState<OxAdminApp> createState() => _OxAdminAppState();
}

class _OxAdminAppState extends ConsumerState<OxAdminApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      PushNotificationsService(ref).initialize(router: ref.read(routerProvider));
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(adminLocaleProvider);
    return RealtimeSyncListener(
      child: MaterialApp.router(
        title: lookupAppLocalizations(locale).appTitle,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: router,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
  }
}
