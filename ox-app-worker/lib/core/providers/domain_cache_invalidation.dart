import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/execution/execution_provider.dart';
import '../../features/jobs/job_documents_provider.dart';
import '../../features/jobs/job_timeline_provider.dart';
import '../../features/jobs/jobs_provider.dart';
import '../../features/notifications/notifications_provider.dart';
import '../../features/payments/payments_provider.dart';
import '../../features/profile/profile_provider.dart';
import '../../features/profile/stripe_connect_provider.dart';
import '../../features/tools/tools_provider.dart';

/// Clears cached domain data so the next user never sees the previous session.
///
/// Usa o tear-off [Ref.invalidate] / [WidgetRef.invalidate] para funcionar em
/// notifiers e em widgets sem misturar tipos `Ref`.
void invalidateWorkerDomainCache(void Function(ProviderOrFamily) invalidate) {
  invalidate(availableJobsProvider);
  invalidate(activeJobsProvider);
  invalidate(jobDetailProvider);
  invalidate(jobTimelineProvider);
  invalidate(projectDocumentsProvider);
  invalidate(phaseExecutionProvider);
  invalidate(activePhasesProvider);
  invalidate(notificationsListProvider);
  invalidate(unreadNotificationsCountProvider);
  invalidate(paymentsProvider);
  invalidate(totalReceivedProvider);
  invalidate(connectStatusProvider);
  invalidate(workerProfileProvider);
  invalidate(predefinedSkillsProvider);
  invalidate(toolCategoriesProvider);
  invalidate(toolsListProvider);
  invalidate(toolDetailProvider);
}

/// Targeted refresh from Realtime / broadcast (backend publishes scopes).
/// Com [resourceId] (project id), invalida só providers daquele projeto em vez das listas inteiras.
void applyWorkerRealtimeScopes(
  void Function(ProviderOrFamily) invalidate,
  Set<String> scopes, {
  String? resourceId,
}) {
  if (scopes.contains('all')) {
    invalidateWorkerDomainCache(invalidate);
    return;
  }
  if (scopes.contains('notifications')) {
    invalidate(notificationsListProvider);
    invalidate(unreadNotificationsCountProvider);
  }
  final rid = resourceId?.trim();
  final projectScoped = rid != null && rid.isNotEmpty;

  if (scopes.contains('jobs')) {
    if (projectScoped) {
      invalidate(jobDetailProvider(rid));
      invalidate(jobTimelineProvider(rid));
      invalidate(projectDocumentsProvider(rid));
    } else {
      invalidate(availableJobsProvider);
      invalidate(activeJobsProvider);
    }
  }
  if (scopes.contains('execution')) {
    invalidate(activePhasesProvider);
  }
  if (scopes.contains('payments')) {
    invalidate(paymentsProvider);
    invalidate(totalReceivedProvider);
    invalidate(connectStatusProvider);
  }
  if (scopes.contains('profile')) {
    invalidate(workerProfileProvider);
    invalidate(predefinedSkillsProvider);
  }
}

/// FCM `data.scopes` (comma-separated) — alinhado ao Realtime `invalidate`.
void applyWorkerRealtimeScopesFromFcm(
  void Function(ProviderOrFamily) invalidate,
  String? scopesCsv, {
  String? resourceId,
}) {
  if (scopesCsv == null || scopesCsv.isEmpty) {
    invalidate(notificationsListProvider);
    invalidate(unreadNotificationsCountProvider);
    return;
  }
  final scopes = scopesCsv
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toSet();
  applyWorkerRealtimeScopes(invalidate, scopes, resourceId: resourceId);
}
