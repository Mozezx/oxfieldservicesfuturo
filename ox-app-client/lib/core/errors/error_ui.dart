import 'package:flutter/material.dart';

import '../theme/app_theme_colors.dart';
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
    final mapped = DioErrorMapper.map(error);
    final message = UserErrorMessage.from(error, locale);
    final retryLabel = UserErrorMessage.retryAction(locale);
    final canRetry = mapped.canRetry && onRetry != null;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: context.colors.error,
        action: canRetry
            ? SnackBarAction(label: retryLabel, onPressed: onRetry)
            : null,
      ),
    );
  }
}
