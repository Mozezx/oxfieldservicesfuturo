import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../l10n/app_localizations.dart';
import '../_shared/placeholder_screen.dart';
import 'tools_provider.dart';

class ToolsListScreen extends ConsumerWidget {
  const ToolsListScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final tools = ref.watch(adminToolsProvider);
    return Scaffold(
      appBar: OxAppBar(title: t.toolsTitle),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(adminToolsProvider.future),
        child: tools.when(
          data: (items) => ListView.builder(
            itemCount: items.length,
            itemBuilder: (_, i) {
              final tool = items[i];
              return ListTile(
                title: Text(tool.name),
                subtitle: Text(tool.category ?? t.noCategory),
              );
            },
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(t.errorLoadTools(e.toString()))),
        ),
      ),
    );
  }
}

class ToolFormScreen extends StatelessWidget {
  const ToolFormScreen({super.key, this.id});
  final String? id;

  @override
  Widget build(BuildContext context) => PlaceholderScreen(
        title: id == null ? AppLocalizations.of(context).newTool : AppLocalizations.of(context).editTool(id!),
        description: AppLocalizations.of(context).toolFormDescription,
      );
}

class ToolCategoriesScreen extends StatelessWidget {
  const ToolCategoriesScreen({super.key});
  @override
  Widget build(BuildContext context) => PlaceholderScreen(
        title: AppLocalizations.of(context).categoriesTitle,
        description: AppLocalizations.of(context).categoriesDescription,
      );
}

class ToolCheckoutsScreen extends StatelessWidget {
  const ToolCheckoutsScreen({super.key});
  @override
  Widget build(BuildContext context) => PlaceholderScreen(
        title: AppLocalizations.of(context).checkoutsTitle,
        description: AppLocalizations.of(context).checkoutsDescription,
      );
}
