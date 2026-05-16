import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/auth/token_storage.dart';
import '../auth/auth_controller.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigate();
  }

  Future<void> _navigate() async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session != null) {
      try {
        await ref
            .read(authControllerProvider.notifier)
            .ensureWorkerProfileFromSession();
      } catch (_) {}
      if (!mounted) return;
      context.go('/home');
    } else {
      final onboarded = await TokenStorage.isOnboarded();
      if (!mounted) return;
      context.go(onboarded ? '/login' : '/onboarding');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold();
  }
}
