import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../jobs/jobs_provider.dart';

/// Full-screen picker shown before opening the native camera (CompanyCam-style).
class ChooseProjectForCameraScreen extends ConsumerStatefulWidget {
  const ChooseProjectForCameraScreen({super.key});

  @override
  ConsumerState<ChooseProjectForCameraScreen> createState() =>
      _ChooseProjectForCameraScreenState();
}

class _ChooseProjectForCameraScreenState
    extends ConsumerState<ChooseProjectForCameraScreen> {
  int _tabIndex = 0;
  final _searchCtrl = TextEditingController();

  static const _tabs = ['Nearby', 'Recent', 'Offline', 'Map', 'Search'];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<JobModel> _applyTab(List<JobModel> jobs) {
    switch (_tabIndex) {
      case 1:
        final copy = [...jobs];
        copy.sort((a, b) {
          final da = a.deadline;
          final db = b.deadline;
          if (da == null && db == null) return 0;
          if (da == null) return 1;
          if (db == null) return -1;
          return db.compareTo(da);
        });
        return copy;
      case 2:
        return jobs;
      default:
        return jobs;
    }
  }

  List<JobModel> _filterSearch(List<JobModel> jobs) {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return jobs;
    return jobs
        .where(
          (j) =>
              j.title.toLowerCase().contains(q) ||
              j.location.toLowerCase().contains(q),
        )
        .toList();
  }

  String _distanceLabel(JobModel job) {
    if (_tabIndex == 0) {
      return '0.00 mi away';
    }
    return '';
  }

  void _openCameraSession(String projectId) {
    context.push('/camera/session', extra: projectId);
  }

  @override
  Widget build(BuildContext context) {
    final jobsAsync = ref.watch(activeJobsProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(LucideIcons.x, color: AppColors.textPrimary),
                    onPressed: () => context.pop(),
                  ),
                  const Expanded(
                    child: Text(
                      'Choose a Project',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            _TabStrip(
              tabs: _tabs,
              selectedIndex: _tabIndex,
              onChanged: (i) => setState(() => _tabIndex = i),
            ),
            const Divider(height: 1, color: AppColors.divider),
            if (_tabIndex == 4)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search projects…',
                    prefixIcon: const Icon(LucideIcons.search, size: 20),
                    filled: true,
                    fillColor: AppColors.surface2,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: _tabIndex == 3
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.map,
                              size: 48,
                              color: AppColors.textTertiary,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Map view coming soon.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontFamily: 'Inter',
                                fontSize: 15,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  : jobsAsync.when(
                      loading: () => const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                          strokeWidth: 2,
                        ),
                      ),
                      error: (e, _) => Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            e.toString(),
                            style: const TextStyle(color: AppColors.error),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      data: (all) {
                        var list = _applyTab(all);
                        list = _filterSearch(list);
                        if (list.isEmpty) {
                          return Center(
                            child: Text(
                              _tabIndex == 2
                                  ? 'No offline drafts for projects.'
                                  : 'No projects found.',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontFamily: 'Inter',
                                fontSize: 14,
                              ),
                            ),
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                          itemCount: list.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final job = list[i];
                            return _ProjectTile(
                              title: job.title.isNotEmpty ? job.title : 'Project',
                              subtitle: job.location.isNotEmpty
                                  ? job.location
                                  : 'No address',
                              distance: _distanceLabel(job),
                              onTap: () => _openCameraSession(job.id),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(28),
        color: const Color(0xFF2563EB),
        child: InkWell(
          onTap: () => context.go('/projects'),
          borderRadius: BorderRadius.circular(28),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.plus, color: Colors.white, size: 22),
                SizedBox(width: 8),
                Text(
                  'New Project',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabStrip extends StatelessWidget {
  const _TabStrip({
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: tabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 4),
        itemBuilder: (context, i) {
          final selected = i == selectedIndex;
          return GestureDetector(
            onTap: () => onChanged(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tabs[i],
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? AppColors.textPrimary
                          : AppColors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 3,
                    width: selected ? 36 : 0,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.textPrimary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ProjectTile extends StatelessWidget {
  const _ProjectTile({
    required this.title,
    required this.subtitle,
    required this.distance,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String distance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 56,
                  height: 56,
                  color: AppColors.surface3,
                  child: const Icon(
                    LucideIcons.image,
                    color: AppColors.textTertiary,
                    size: 28,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (distance.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        distance,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                LucideIcons.chevronRight,
                color: AppColors.textTertiary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
