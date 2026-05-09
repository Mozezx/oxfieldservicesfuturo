import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/notifications/push_notifications_service.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/l10n/preferred_locale_sync.dart';
import '../../core/providers/domain_cache_invalidation.dart';
import '../../core/storage/local_db.dart';
import '../profile/profile_provider.dart';

class AuthController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  SupabaseClient get _supabase => Supabase.instance.client;

  /// Nome para POST /auth/sync (min. 2 caracteres no backend).
  String _syncProfileDisplayName(User u) {
    final meta = (u.userMetadata?['full_name'] as String?)?.trim() ??
        (u.userMetadata?['name'] as String?)?.trim();
    if (meta != null && meta.length >= 2) return meta;
    final local = u.email?.split('@').first ?? '';
    if (local.length >= 2) return local;
    return 'Worker';
  }

  /// JWT válido no Supabase mas sem utilizador na API → 403 em rotas com papel.
  /// Cria/atualiza perfil com [POST /auth/sync] quando `/auth/me` vem `_unsynced` ou sem `id`.
  Future<void> _ensureWorkerApiProfile(User supabaseUser) async {
    final api = ref.read(apiClientProvider);

    Future<Map<String, dynamic>> fetchMe() async {
      final res = await api.dio.get(ApiEndpoints.authMe);
      return Map<String, dynamic>.from(res.data as Map<dynamic, dynamic>);
    }

    Map<String, dynamic> data = await fetchMe();

    final needsSync = data['_unsynced'] == true || data['id'] == null;
    if (needsSync) {
      await api.dio.post(
        ApiEndpoints.authSync,
        data: {
          'name': _syncProfileDisplayName(supabaseUser),
          'role': 'worker',
        },
      );
      data = await fetchMe();
    }

    final role = data['role'] as String?;
    if (role == 'client') {
      await _supabase.auth.signOut();
      throw Exception('Esta conta é de um cliente. Use o app OX Cliente.');
    }
    if (role != null && role != 'worker') {
      await _supabase.auth.signOut();
      throw Exception(
        'Esta conta não é de trabalhador (papel: $role).',
      );
    }
    if (role != 'worker') {
      await _supabase.auth.signOut();
      throw Exception(
        'Perfil de trabalhador não disponível na API. Se este email já foi usado '
        'como cliente na plataforma, utilize outro email para trabalhador.',
      );
    }
  }

  /// Arranque com sessão guardada: garante POST /auth/sync quando necessário.
  Future<void> ensureWorkerProfileFromSession() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;
    await _ensureWorkerApiProfile(user);
  }

  Future<void> login(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _supabase.auth.signInWithPassword(email: email, password: password);

      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('Sessão inválida após login.');

      await _ensureWorkerApiProfile(user);

      final api = ref.read(apiClientProvider);
      await patchPreferredLocale(
        api.dio,
        ref.read(localeProvider).languageCode,
      );
      ref.invalidate(workerProfileProvider);
      await syncFcmTokenAfterAuthSync(api.dio);
    });
  }

  Future<void> loginWithGoogle() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'io.oxapp.worker://login-callback/',
      );
    });
    // signInWithOAuth abre o browser e retorna imediatamente.
    // A sessão é estabelecida via deep link — reset para não-loading.
    state = const AsyncData(null);
  }

  Future<void> loginWithFacebook() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _supabase.auth.signInWithOAuth(
        OAuthProvider.facebook,
        redirectTo: 'io.oxapp.worker://login-callback/',
      );
    });
    state = const AsyncData(null);
  }

  Future<void> syncOAuthProfile(User user) async {
    final api = ref.read(apiClientProvider);
    await _ensureWorkerApiProfile(user);
    await patchPreferredLocale(
      api.dio,
      ref.read(localeProvider).languageCode,
    );
    ref.invalidate(workerProfileProvider);
    await syncFcmTokenAfterAuthSync(api.dio);
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final res = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': name},
        emailRedirectTo: 'io.oxapp.worker://login-callback/',
      );
      if (res.user == null) throw Exception('Falha ao criar conta');

      final api = ref.read(apiClientProvider);
      await api.dio.post(
        ApiEndpoints.authSync,
        data: {'name': name, 'role': 'worker'},
      );
      await patchPreferredLocale(
        api.dio,
        ref.read(localeProvider).languageCode,
      );
      ref.invalidate(workerProfileProvider);
      await syncFcmTokenAfterAuthSync(api.dio);
    });
  }

  Future<void> sendPasswordReset(String email) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _supabase.auth.resetPasswordForEmail(
        email,
        redirectTo: 'io.oxapp.worker://reset-callback/',
      );
    });
  }

  Future<void> updatePassword(String newPassword) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _supabase.auth.updateUser(UserAttributes(password: newPassword));
    });
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _supabase.auth.signOut(scope: SignOutScope.local);
      await ref.read(localDbProvider).clearSessionDataOnLogout();
      invalidateWorkerDomainCache(ref.invalidate);
    });
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, void>(AuthController.new);
