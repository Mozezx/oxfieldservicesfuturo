import 'dart:async';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../sync/evidence_sync.dart';
import 'push_notifications_service.dart';

const _kNotifId = 9901;
const _kChannelId = 'ox_upload';
const _kChannelName = 'File Uploads';

class _UploadNotifController {
  bool _sessionActive = false;
  int _sessionStartCompleted = 0;
  Timer? _dismissTimer;

  void onAggregate(OutboxAggregate? agg) {
    if (agg == null || !Platform.isAndroid) return;

    final active = agg.pendingCount + agg.inProgressCount;

    if (active > 0) {
      if (!_sessionActive) {
        _sessionActive = true;
        _sessionStartCompleted = agg.completedCount;
        _dismissTimer?.cancel();
        _dismissTimer = null;
      }
      final done = agg.completedCount - _sessionStartCompleted;
      _showProgress(remaining: active, done: done).ignore();
    } else if (_sessionActive) {
      _sessionActive = false;
      final done = agg.completedCount - _sessionStartCompleted;

      if (done > 0 && !agg.hasFailed) {
        _showComplete(done).ignore();
        _dismissTimer = Timer(const Duration(seconds: 4), cancel);
      } else {
        cancel();
      }
    }
  }

  Future<void> _showProgress({required int remaining, required int done}) async {
    final total = remaining + done;
    final progress = total > 0 ? ((done / total) * 100).round() : 0;

    await sharedLocalNotifications.show(
      _kNotifId,
      'Uploading files',
      remaining == 1 ? '1 file remaining' : '$remaining files remaining',
      NotificationDetails(
        android: AndroidNotificationDetails(
          _kChannelId,
          _kChannelName,
          channelShowBadge: false,
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          autoCancel: false,
          showProgress: true,
          maxProgress: 100,
          progress: progress,
          onlyAlertOnce: true,
          icon: 'ic_stat_ox',
        ),
      ),
    );
  }

  Future<void> _showComplete(int done) async {
    await sharedLocalNotifications.show(
      _kNotifId,
      'Upload complete',
      done == 1 ? '1 file uploaded' : '$done files uploaded',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _kChannelId,
          _kChannelName,
          channelShowBadge: false,
          importance: Importance.low,
          priority: Priority.low,
          autoCancel: true,
          icon: 'ic_stat_ox',
        ),
      ),
    );
  }

  void cancel() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    if (Platform.isAndroid) {
      sharedLocalNotifications.cancel(_kNotifId).ignore();
    }
  }
}

/// Provider que mantém a notificação de progresso de upload na barra do sistema.
///
/// Deve ser lido uma vez no startup do app para inicializar o listener.
/// Só tem efeito no Android (iOS não suporta notificações ongoing de progresso).
final uploadProgressNotificationProvider = Provider<void>((ref) {
  if (!Platform.isAndroid) return;

  final controller = _UploadNotifController();

  ref.listen<AsyncValue<OutboxAggregate>>(
    globalOutboxStatusProvider,
    (_, next) => controller.onAggregate(next.valueOrNull),
    fireImmediately: true,
  );

  ref.onDispose(controller.cancel);
});
