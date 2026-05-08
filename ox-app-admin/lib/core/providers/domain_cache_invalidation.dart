import 'package:flutter_riverpod/flutter_riverpod.dart';

void invalidateAdminDomainCache(WidgetRef ref) {
  // Placeholder for future providers.
  // This keeps cache invalidation centralized from logout/realtime/push.
}

void applyAdminRealtimeScopes(WidgetRef ref, Set<String> scopes) {
  if (scopes.contains('all')) {
    invalidateAdminDomainCache(ref);
  }
}

void applyAdminRealtimeScopesFromFcm(WidgetRef ref, String? scopesCsv) {
  if (scopesCsv == null || scopesCsv.isEmpty) return;
  final scopes = scopesCsv
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toSet();
  applyAdminRealtimeScopes(ref, scopes);
}
