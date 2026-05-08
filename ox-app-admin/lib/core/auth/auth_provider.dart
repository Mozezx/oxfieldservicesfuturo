import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../api/api_client.dart';
import '../api/api_endpoints.dart';

final authProvider = Provider<AuthService>((ref) => AuthService(ref));

class AuthService {
  AuthService(this._ref);
  final Ref _ref;

  bool get isAuthenticated => Supabase.instance.client.auth.currentSession != null;

  Future<bool> ensureAdminSession() async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) return false;

    final dio = _ref.read(apiClientProvider).dio;
    final me = await dio.get(ApiEndpoints.authMe);
    final role = me.data is Map<String, dynamic> ? me.data['role']?.toString() : null;
    return role == 'admin';
  }
}
