import 'dart:io';

import 'package:dio/dio.dart';

import 'app_error.dart';
import 'app_error_type.dart';

class DioErrorMapper {
  const DioErrorMapper._();

  static AppError map(Object error) {
    if (error is DioException) {
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return const AppError(
          type: AppErrorType.timeout,
          messageKey: 'errorTimeout',
          canRetry: true,
        );
      }

      if (error.type == DioExceptionType.connectionError ||
          error.error is SocketException) {
        return const AppError(
          type: AppErrorType.offline,
          messageKey: 'errorOffline',
          canRetry: true,
        );
      }

      final code = error.response?.statusCode;
      if (code == null) {
        return const AppError(
          type: AppErrorType.apiFailed,
          messageKey: 'errorApiFailed',
          canRetry: true,
        );
      }

      if (code == 401) {
        return const AppError(
          type: AppErrorType.unauthorized,
          messageKey: 'errorUnauthorized',
          canRetry: false,
          statusCode: 401,
        );
      }

      if (code == 403) {
        return const AppError(
          type: AppErrorType.forbidden,
          messageKey: 'errorForbidden',
          canRetry: false,
          statusCode: 403,
        );
      }

      if (code == 404) {
        return const AppError(
          type: AppErrorType.notFound,
          messageKey: 'errorNotFound',
          canRetry: false,
          statusCode: 404,
        );
      }

      if (code >= 500) {
        return AppError(
          type: AppErrorType.serverUnavailable,
          messageKey: 'errorServerUnavailable',
          canRetry: true,
          statusCode: code,
        );
      }

      if (code >= 400) {
        return AppError(
          type: AppErrorType.validation,
          messageKey: 'errorApiFailed',
          canRetry: false,
          statusCode: code,
        );
      }
    }

    return const AppError(
      type: AppErrorType.unknown,
      messageKey: 'errorApiFailed',
      canRetry: true,
    );
  }
}
