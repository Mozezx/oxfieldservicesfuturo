import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_empty_state.dart';
import '../../core/widgets/ox_error_state.dart';
import '../../l10n/app_localizations.dart';

class _Notification {
  const _Notification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.read,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String type;
  final bool read;
  final String createdAt;

  factory _Notification.fromJson(Map<String, dynamic> json) => _Notification(
        id: json['id'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        type: json['type'] as String? ?? '',
        read: json['read'] == true,
        createdAt: json['createdAt'] as String? ?? '',
      );
}

final _notificationsProvider =
    FutureProvider.autoDispose<List<_Notification>>((ref) async {
  final api = ref.read(apiClientProvider);
  final res = await api.dio.get(ApiEndpoints.notifications);
  final list = res.data as List<dynamic>;
  return list
      .map((e) => _Notification.fromJson(e as Map<String, dynamic>))
      .toList();
});

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final notifAsync = ref.watch(_notificationsProvider);

    return Scaffold(
      appBar: OxAppBar(
        title: t.notificationsScreenTitle,
        actions: [
          IconButton(
            icon: Icon(LucideIcons.checkCheck, color: context.ox.textMuted),
            tooltip: t.markAllRead,
            onPressed: () async {
              final api = ref.read(apiClientProvider);
              await api.dio.post(ApiEndpoints.notificationsReadAll);
              ref.invalidate(_notificationsProvider);
            },
          ),
        ],
      ),
      body: notifAsync.when(
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => OxErrorState(
          message: t.errorNoInternet,
          icon: LucideIcons.wifiOff,
          onRetry: () => ref.invalidate(_notificationsProvider),
        ),
        data: (notifs) {
          if (notifs.isEmpty) {
            return OxEmptyState(
              icon: LucideIcons.bell,
              message: t.emptyStateNoNotifications,
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async => ref.invalidate(_notificationsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: notifs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final n = notifs[i];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: n.read
                        ? context.ox.surface
                        : AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: n.read
                          ? context.ox.divider
                          : AppColors.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        LucideIcons.bell,
                        size: 16,
                        color: n.read
                            ? context.ox.textMuted
                            : AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              n.title,
                              style: TextStyle(
                                color: context.ox.textStrong,
                                fontSize: 13,
                                fontWeight: n.read
                                    ? FontWeight.w400
                                    : FontWeight.w600,
                                fontFamily: 'Inter',
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              n.body,
                              style: TextStyle(
                                color: context.ox.textMuted,
                                fontSize: 12,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
