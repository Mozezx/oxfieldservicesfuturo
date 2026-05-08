import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/errors/error_ui.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import 'stripe_connect_provider.dart';

Future<void> _completeConnectLaunch(
  BuildContext context,
  WidgetRef ref,
  String? url,
) async {
  if (!context.mounted) return;
  final asyncState = ref.read(connectActionProvider);
  if (asyncState.hasError) {
    ErrorUi.showAppErrorSnackBar(context, asyncState.error!);
    return;
  }
  if (url == null || url.isEmpty) {
    final t = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(t.bankOnboardingError),
        backgroundColor: AppColors.error,
      ),
    );
    return;
  }
  await launchStripeConnectUrl(context, url);
}

/// Cria (se preciso) a conta Express no backend e abre o onboarding Stripe no browser.
/// Útil quando o estado da conta ainda não carregou — o fluxo é idempotente se a conta já existir.
Future<void> launchWorkerStripeConnectSetup(
  BuildContext context,
  WidgetRef ref,
) async {
  final notifier = ref.read(connectActionProvider.notifier);
  final url = await notifier.openOnboarding();
  if (!context.mounted) return;
  await _completeConnectLaunch(context, ref, url);
}

/// Abre a URL de onboarding do Stripe (in-app browser com fallback).
Future<void> launchStripeConnectUrl(BuildContext context, String? url) async {
  if (url == null || url.isEmpty) return;
  final t = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final uri = Uri.parse(url);

  try {
    // Stripe Connect (https://connect.stripe.com/...): browser externo para o redirect
    // de produção voltar à API e disparar o deep link para o app de forma fiável.
    final preferExternal =
        uri.scheme == 'https' || uri.scheme == 'http';
    var launched = preferExternal
        ? await launchUrl(uri, mode: LaunchMode.externalApplication)
        : await launchUrl(
            uri,
            mode: LaunchMode.inAppBrowserView,
            browserConfiguration: const BrowserConfiguration(showTitle: true),
          );
    if (!launched && preferExternal) {
      launched = await launchUrl(
        uri,
        mode: LaunchMode.inAppBrowserView,
        browserConfiguration: const BrowserConfiguration(showTitle: true),
      );
    }
    if (!launched) {
      launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    }
    if (!launched && context.mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(t.bankOnboardingError),
          backgroundColor: AppColors.error,
        ),
      );
    }
  } catch (e, st) {
    debugPrint('launchUrl in-app failed: $e\n$st');
    try {
      final ok = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!ok && context.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(t.bankOnboardingError),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e2, st2) {
      debugPrint('launchUrl external fallback failed: $e2\n$st2');
      if (context.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(t.bankOnboardingError),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}

/// Fluxo do perfil: cria conta Express se necessário [not_started], ou só reabre o link.
Future<void> launchWorkerStripeOnboarding(
  BuildContext context,
  WidgetRef ref,
  ConnectStatus status,
) async {
  final notifier = ref.read(connectActionProvider.notifier);
  final String? url = status.notStarted
      ? await notifier.openOnboarding()
      : await notifier.reopenOnboarding();
  if (!context.mounted) return;
  await _completeConnectLaunch(context, ref, url);
}
