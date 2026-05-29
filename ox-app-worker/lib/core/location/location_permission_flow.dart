import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

/// Estado consolidado das permissões necessárias para o cronómetro de fase.
class PhaseTimerPermissionsState {
  const PhaseTimerPermissionsState({
    required this.locationServiceEnabled,
    required this.foreground,
    required this.background,
    required this.notifications,
    required this.batteryOptimized,
  });

  /// `true` se o GPS do sistema está ligado.
  final bool locationServiceEnabled;

  /// Permissão de localização em uso (FINE/COARSE).
  final PermissionStatus foreground;

  /// Permissão de localização em background (ACCESS_BACKGROUND_LOCATION / iOS always).
  final PermissionStatus background;

  /// Permissão de notificações (Android 13+ obrigatório para foreground service).
  final PermissionStatus notifications;

  /// `true` se o app está EXCLUÍDO da otimização de bateria (estado desejado).
  /// `false` indica que o sistema pode matar o foreground service.
  final bool batteryOptimized;

  bool get foregroundGranted => foreground.isGranted;
  bool get backgroundGranted => background.isGranted;

  /// Notifications are *required* on Android (foreground service must show a
  /// persistent notification) and *recommended* on iOS (for FCM alerts and
  /// for surfacing pause reasons). The timer can still run on iOS without
  /// them.
  bool get notificationsGranted =>
      notifications.isGranted || !Platform.isAndroid;

  /// Tudo o que é necessário para iniciar uma sessão.
  bool get readyToTrack =>
      locationServiceEnabled &&
      foregroundGranted &&
      backgroundGranted &&
      notificationsGranted;

  PhaseTimerPermissionsState copyWith({
    bool? locationServiceEnabled,
    PermissionStatus? foreground,
    PermissionStatus? background,
    PermissionStatus? notifications,
    bool? batteryOptimized,
  }) {
    return PhaseTimerPermissionsState(
      locationServiceEnabled:
          locationServiceEnabled ?? this.locationServiceEnabled,
      foreground: foreground ?? this.foreground,
      background: background ?? this.background,
      notifications: notifications ?? this.notifications,
      batteryOptimized: batteryOptimized ?? this.batteryOptimized,
    );
  }
}

/// Passos guiados pela UI (M8). Cada passo é resolvido por um método específico
/// do flow.
enum PhaseTimerPermissionStep {
  /// Mostrar tela explicativa sobre necessidade de localização SEMPRE.
  explainBackgroundUsage,

  /// Pedir `locationWhenInUse`.
  requestForeground,

  /// Pedir `locationAlways` / ACCESS_BACKGROUND_LOCATION.
  requestBackground,

  /// Pedir `POST_NOTIFICATIONS` (Android 13+).
  requestNotifications,

  /// Abrir definições de bateria para remover otimização agressiva.
  requestBatteryWhitelist,

  /// Pedir ao utilizador para ligar o GPS no sistema.
  enableLocationService,

  /// Tudo OK.
  done,
}

/// Orquestrador do fluxo guiado de permissões. Não desenha UI — devolve estados
/// e expõe ações que a UI (M8) chama em sequência.
class LocationPermissionFlow {
  Future<PhaseTimerPermissionsState> snapshot() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    final foreground = await Permission.locationWhenInUse.status;
    final background = await Permission.locationAlways.status;
    // On iOS we still need a usable notification state for FCM and for any
    // user-facing alerts the timer surfaces; on Android 13+ it is mandatory
    // for the foreground service notification.
    final notifications = await Permission.notification.status;
    final batteryOptimized = Platform.isAndroid
        ? !(await Permission.ignoreBatteryOptimizations.isGranted)
        : false;

    return PhaseTimerPermissionsState(
      locationServiceEnabled: serviceEnabled,
      foreground: foreground,
      background: background,
      notifications: notifications,
      batteryOptimized: batteryOptimized,
    );
  }

  /// Decide o próximo passo a apresentar à UI.
  Future<PhaseTimerPermissionStep> nextStep() async {
    final s = await snapshot();
    if (!s.locationServiceEnabled) return PhaseTimerPermissionStep.enableLocationService;
    if (s.foreground.isPermanentlyDenied || s.background.isPermanentlyDenied) {
      // Sem hipótese de pedir de novo — UI deve enviar para definições.
      return PhaseTimerPermissionStep.explainBackgroundUsage;
    }
    if (!s.foregroundGranted) {
      // Antes da primeira solicitação, explicar.
      return s.foreground.isDenied
          ? PhaseTimerPermissionStep.explainBackgroundUsage
          : PhaseTimerPermissionStep.requestForeground;
    }
    if (!s.backgroundGranted) return PhaseTimerPermissionStep.requestBackground;
    if (Platform.isAndroid && !s.notificationsGranted) {
      return PhaseTimerPermissionStep.requestNotifications;
    }
    if (Platform.isAndroid && s.batteryOptimized) {
      return PhaseTimerPermissionStep.requestBatteryWhitelist;
    }
    return PhaseTimerPermissionStep.done;
  }

  /// Pede locationWhenInUse. Sob iOS isto também desbloqueia o pedido de always
  /// no `requestBackground` seguinte.
  Future<PermissionStatus> requestForeground() {
    return Permission.locationWhenInUse.request();
  }

  /// Pede ACCESS_BACKGROUND_LOCATION (Android) ou Always (iOS).
  ///
  /// **Importante**: este método deve ser chamado APENAS depois de
  /// [requestForeground] retornar granted, caso contrário o SO ignora o pedido
  /// silenciosamente no Android.
  Future<PermissionStatus> requestBackground() {
    return Permission.locationAlways.request();
  }

  /// Android 13+: POST_NOTIFICATIONS (mandatory for the foreground service
  /// notification). iOS: UNUserNotificationCenter alert/sound — same
  /// `Permission.notification` channel works for both.
  Future<PermissionStatus> requestNotifications() {
    return Permission.notification.request();
  }

  /// Pede ao utilizador para remover o app da otimização de bateria. Em alguns
  /// OEMs (Xiaomi, Oppo) este intent não existe — devolve denied silencioso.
  Future<PermissionStatus> requestBatteryWhitelist() async {
    if (!Platform.isAndroid) return PermissionStatus.granted;
    return Permission.ignoreBatteryOptimizations.request();
  }

  /// Abre definições do app — usado quando uma permissão está permanentemente
  /// negada.
  Future<bool> openAppSettingsScreen() => openAppSettings();

  /// Abre definições de localização do sistema (para activar o GPS).
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();
}
