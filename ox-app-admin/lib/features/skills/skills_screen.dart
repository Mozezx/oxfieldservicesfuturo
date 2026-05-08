import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../l10n/app_localizations.dart';
import 'skills_provider.dart';

class SkillsScreen extends ConsumerWidget {
  const SkillsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final skills = ref.watch(adminSkillsProvider);
    return Scaffold(
      appBar: OxAppBar(title: t.skillsTitle),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(adminSkillsProvider.future),
        child: skills.when(
          data: (items) => ListView.builder(
            itemCount: items.length,
            itemBuilder: (_, i) => ListTile(title: Text(items[i].name)),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(t.errorLoadSkills(e.toString()))),
        ),
      ),
    );
  }
}
