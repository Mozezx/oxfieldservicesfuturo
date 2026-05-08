import 'app_error_type.dart';

class AppError {
  const AppError({
    required this.type,
    required this.messageKey,
    required this.canRetry,
    this.statusCode,
  });

  final AppErrorType type;
  final String messageKey;
  final bool canRetry;
  final int? statusCode;
}
