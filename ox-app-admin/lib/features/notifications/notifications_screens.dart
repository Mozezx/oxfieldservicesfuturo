import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/notification_route_helper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_button.dart';
import '../../core/widgets/ox_card.dart';
import '../../core/widgets/ox_input.dart';
import '../../l10n/app_localizations.dart';
import '../../core/errors/user_error_message.dart';
import 'notifications_provider.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final notifications = ref.watch(adminNotificationsProvider);
    final unread = ref.watch(adminUnreadNotificationsProvider);
    return Scaffold(
      appBar: OxAppBar(
        title: t.notificationsTitle,
        showNotifications: false,
        actions: [
          unread.when(
            data: (count) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              child: Text(t.unreadCount(count.toString())),
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          IconButton(
            onPressed: () => markAllAdminNotificationsRead(ref),
            icon: const Icon(Icons.done_all),
            tooltip: t.markAllRead,
          ),
          IconButton(
            onPressed: () => context.push('/notifications/send'),
            icon: const Icon(Icons.send_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(adminNotificationsProvider.future),
        child: notifications.when(
          data: (items) => ListView(
            padding: const EdgeInsets.all(16),
            children: items
                .map(
                  (n) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: () {
                        final router = GoRouter.of(context);
                        if (handleAdminNotificationListTap(
                          router,
                          type: n.type,
                          entityId: n.entityId,
                          metadata: n.metadata,
                        )) {
                          if (n.isUnread) {
                            markAdminNotificationRead(ref, n.id);
                          }
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: OxCard(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              n.isUnread ? Icons.markunread : Icons.done_all,
                              color: n.isUnread
                                  ? AppColors.accent
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    n.title,
                                    style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(n.body,
                                      style: const TextStyle(
                                          color: AppColors.textSecondary)),
                                  if (n.isUnread)
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: () =>
                                            markAdminNotificationRead(ref, n.id),
                                        child: Text(t.markRead),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child:
                Text(UserErrorMessage.from(e, Localizations.localeOf(context))),
          ),
        ),
      ),
    );
  }
}

class SendNotificationScreen extends ConsumerStatefulWidget {
  const SendNotificationScreen({super.key});

  @override
  ConsumerState<SendNotificationScreen> createState() =>
      _SendNotificationScreenState();
}

class _SendNotificationScreenState
    extends ConsumerState<SendNotificationScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _userEmail = TextEditingController();
  final _type = TextEditingController(text: 'project_created');
  String _target = 'role';
  String _role = 'worker';
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _userEmail.dispose();
    _type.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await sendAdminNotification(
        ref,
        type: _type.text.trim(),
        title: _title.text.trim(),
        body: _body.text.trim(),
        userEmail: _target == 'user' ? _userEmail.text.trim() : null,
        role: _target == 'role' ? _role : null,
      );
      if (mounted) context.pop();
    } catch (e) {
      setState(() =>
          _error = UserErrorMessage.from(e, Localizations.localeOf(context)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      appBar:
          OxAppBar(title: t.sendNotificationTitle, showNotifications: false),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'role', label: Text(t.byRole)),
              ButtonSegment(value: 'user', label: Text(t.byUser)),
            ],
            selected: {_target},
            onSelectionChanged: (s) => setState(() => _target = s.first),
          ),
          const SizedBox(height: 12),
          if (_target == 'role')
            DropdownButtonFormField<String>(
              initialValue: _role,
              decoration: InputDecoration(labelText: t.role),
              items: [
                DropdownMenuItem(value: 'worker', child: Text(t.allWorkers)),
                DropdownMenuItem(value: 'client', child: Text(t.allClients)),
                DropdownMenuItem(value: 'admin', child: Text(t.allAdmins)),
              ],
              onChanged: (v) => setState(() => _role = v ?? 'worker'),
            ),
          if (_target == 'user')
            OxInput(
              label: t.userEmail,
              controller: _userEmail,
            ),
          const SizedBox(height: 12),
          OxInput(
            label: t.notificationType,
            controller: _type,
          ),
          const SizedBox(height: 12),
          OxInput(label: t.messageTitle, controller: _title),
          const SizedBox(height: 12),
          OxInput(
            label: t.messageBody,
            controller: _body,
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          const SizedBox(height: 14),
          OxButton(
            label: _sending ? t.sending : t.send,
            isLoading: _sending,
            onPressed: _sending ? null : _submit,
          ),
        ],
      ),
    );
  }
}
