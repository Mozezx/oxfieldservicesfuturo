import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import 'dio_error_mapper.dart';
import 'user_error_message.dart';

class ErrorUi {
  const ErrorUi._();

  static void showAppErrorSnackBar(
    BuildContext context,
    Object error, {
    VoidCallback? onRetry,
  }) {
    final locale = Localizations.localeOf(context);
    final t = AppLocalizations.of(context);
    final mapped = DioErrorMapper.map(error);
    final retryLabel = UserErrorMessage.retryAction(locale);
    final canRetry = mapped.canRetry && onRetry != null;

    final message = _resolveMessage(error, t, locale);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        action: canRetry
            ? SnackBarAction(label: retryLabel, onPressed: onRetry)
            : null,
      ),
    );
  }

  static String _resolveMessage(Object error, AppLocalizations? t, Locale locale) {
    if (error is AuthException && t != null) {
      final msg = error.message.toLowerCase();
      if (msg.contains('email not confirmed') || msg.contains('email_not_confirmed')) {
        return t.errorEmailNotConfirmed;
      }
      // "Invalid login credentials", "invalid credentials", "user not found", etc.
      return t.errorWrongCredentials;
    }
    return UserErrorMessage.from(error, locale);
  }
}
