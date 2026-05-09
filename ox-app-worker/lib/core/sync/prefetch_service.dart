import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/execution/execution_provider.dart';
import '../../features/jobs/jobs_provider.dart';
import '../../features/profile/profile_provider.dart';
import '../../features/tools/tools_provider.dart';

class PrefetchService {
  const PrefetchService(this.ref);

  final Ref ref;

  /// Pré-aquece SQLite (`cachedRemote`) para perfil + jobs ativos antes da primeira tela.
  Future<void> prefetchCriticalData() async {
    await Future.wait([
      ref.read(workerProfileProvider.future),
      ref.read(activeJobsProvider.future),
    ]);
  }

  Future<void> prefetchForActiveWorker() async {
    try {
      await prefetchCriticalData();
      final jobs = await ref.read(activeJobsProvider.future);
      for (final job in jobs) {
        unawaited(ref.read(jobDetailProvider(job.id).future));
        for (final phase in job.phases) {
          unawaited(ref.read(phaseExecutionProvider(phase.id).future));
          if (phase.status == 'pending' || phase.status == 'in_progress') {
            unawaited(ref.read(aiChecklistProvider(phase.id).future));
          }
          unawaited(ref.read(phaseSignaturesProvider(phase.id).future));
        }
      }
      unawaited(ref.read(toolCategoriesProvider.future));
      unawaited(ref.read(toolsListProvider(null).future));
    } catch (_) {
      // Prefetch is opportunistic.
    }
  }
}

final prefetchServiceProvider = Provider<PrefetchService>(PrefetchService.new);

