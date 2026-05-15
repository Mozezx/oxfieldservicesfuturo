import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';

class AuthController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  SupabaseClient get _supabase => Supabase.instance.client;

  Future<void> _ensureInspectorProfile(User supabaseUser) async {
    final api = ref.read(apiClientProvider);

    Future<Map<String, dynamic>> fetchMe() async {
      final res = await api.dio.get(ApiEndpoints.authMe);
      return Map<String, dynamic>.from(res.data as Map<dynamic, dynamic>);
    }

    Map<String, dynamic> data = await fetchMe();

    final role = data['role'] as String?;
    if (role != 'inspector' && role != 'admin') {
      await _supabase.auth.signOut();
      throw Exception(
        'Esta conta não tem acesso ao app de inspeção (papel: ${role ?? 'indefinido'}).',
      );
    }
  }

  Future<void> ensureProfileFromSession() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;
    await _ensureInspectorProfile(user);
  }

  Future<void> login(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final res = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (res.user == null) throw Exception('Credenciais inválidas.');
      await _ensureInspectorProfile(res.user!);
    });
  }

  Future<void> logout() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _supabase.auth.signOut());
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, void>(AuthController.new);
