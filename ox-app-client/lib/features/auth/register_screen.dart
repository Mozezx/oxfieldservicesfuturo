import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../core/errors/error_ui.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';
import '../../core/widgets/ox_button.dart';
import '../../core/widgets/ox_input.dart';
import 'auth_controller.dart';
import '../../l10n/app_localizations.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final authState = ref.watch(authControllerProvider);

    ref.listen(authControllerProvider, (_, next) {
      if (next is AsyncError) {
        ErrorUi.showAppErrorSnackBar(context, next.error);
      } else if (next is AsyncData) {
        context.go('/home');
      }
    });

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.hero),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    icon: const Icon(LucideIcons.arrowLeft,
                        color: AppColors.textPrimary),
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l.registerTitle,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 32),
                  OxInput(
                    label: l.registerNameLabel,
                    controller: _nameCtrl,
                    prefixIcon: LucideIcons.user,
                    validator: (v) =>
                        v == null || v.isEmpty ? l.errorFieldRequired : null,
                  ),
                  const SizedBox(height: 16),
                  OxInput(
                    label: l.loginEmailLabel,
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: LucideIcons.mail,
                    validator: (v) {
                      if (v == null || v.isEmpty) return l.errorFieldRequired;
                      if (!v.contains('@')) return l.errorInvalidEmail;
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  OxInput(
                    label: l.loginPasswordLabel,
                    controller: _passwordCtrl,
                    obscureText: true,
                    prefixIcon: LucideIcons.lock,
                    validator: (v) {
                      if (v == null || v.isEmpty) return l.errorFieldRequired;
                      if (v.length < 6) return l.errorPasswordShort;
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  OxInput(
                    label: l.registerConfirmPasswordLabel,
                    controller: _confirmCtrl,
                    obscureText: true,
                    prefixIcon: LucideIcons.lockKeyhole,
                    validator: (v) {
                      if (v != _passwordCtrl.text) {
                        return l.errorPasswordMismatch;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 32),
                  OxButton(
                    label: l.registerButton,
                    isLoading: authState is AsyncLoading,
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        ref.read(authControllerProvider.notifier).register(
                              name: _nameCtrl.text.trim(),
                              email: _emailCtrl.text.trim(),
                              password: _passwordCtrl.text,
                              role: 'client',
                            );
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: GestureDetector(
                      onTap: () => context.pop(),
                      child: Text(
                        l.registerHasAccount,
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
