import 'package:dio/dio.dart';

/// Send timeout generoso para suportar vídeos grandes (~50 MB) em redes móveis lentas.
/// Receive timeout mantido curto — a resposta do servidor é pequena.
const Duration kMultipartSendTimeout = Duration(minutes: 10);
const Duration kMultipartReceiveTimeout = Duration(seconds: 120);

bool _isRetriableMultipartFailure(DioException e) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.connectionError:
      return true;
    default:
      break;
  }
  final code = e.response?.statusCode;
  if (code != null) {
    if (code == 429) return true;
    if (code >= 500 && code < 600) return true;
  }
  return false;
}

/// [`dio.post`] com `FormData`, timeouts de 60s e até **3 tentativas** com backoff 2s / 4s / 8s.
Future<Response<dynamic>> postMultipartWithRetries({
  required Dio dio,
  required String path,
  required FormData data,
  void Function(int sent, int total)? onSendProgress,
  Options? extraOptions,
}) async {
  final backoff = [2, 4, 8];
  for (var attempt = 0; attempt < 3; attempt++) {
    try {
      return await dio.post(
        path,
        data: data,
        onSendProgress: onSendProgress,
        options: _mergeMultipartOptions(extraOptions),
      );
    } on DioException catch (e) {
      if (!_isRetriableMultipartFailure(e) || attempt == 2) {
        rethrow;
      }
      await Future<void>.delayed(Duration(seconds: backoff[attempt]));
    }
  }
  throw StateError('postMultipartWithRetries: unreachable');
}

Options _mergeMultipartOptions(Options? extra) {
  final headers = <String, dynamic>{};
  if (extra?.headers != null) {
    headers.addAll(extra!.headers!);
  }
  return Options(
    sendTimeout: kMultipartSendTimeout,
    receiveTimeout: kMultipartReceiveTimeout,
    headers: headers.isEmpty ? null : headers,
    extra: extra?.extra,
    responseType: extra?.responseType,
    followRedirects: extra?.followRedirects,
    validateStatus: extra?.validateStatus,
    receiveDataWhenStatusError: extra?.receiveDataWhenStatusError,
  );
}
