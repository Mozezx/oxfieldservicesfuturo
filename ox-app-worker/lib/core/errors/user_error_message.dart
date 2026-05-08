import 'dart:ui';

import 'package:dio/dio.dart';

import 'dio_error_mapper.dart';

class UserErrorMessage {
  const UserErrorMessage._();

  /// Mensagem para falha ao carregar dados de pagamento (ex.: Connect), quando o servidor nega acesso.
  static String payoutAccountAccessDenied(Locale locale) {
    final lang = locale.languageCode.toLowerCase();
    return _messages[lang]?['errorPayoutAccessDenied'] ??
        _messages['en']!['errorPayoutAccessDenied']!;
  }

  static String from(Object error, Locale locale) {
    final mapped = DioErrorMapper.map(error);
    final lang = locale.languageCode.toLowerCase();
    return _messages[lang]?[mapped.messageKey] ??
        _messages['en']![mapped.messageKey]!;
  }

  /// Combina [from] com contexto da secção de conta de recebimento (403 costuma ser permissão/sessão).
  static String forPayoutAccountLoad(Object error, Locale locale) {
    if (error is DioException && error.response?.statusCode == 403) {
      return payoutAccountAccessDenied(locale);
    }
    return from(error, locale);
  }

  static String retryAction(Locale locale) {
    final lang = locale.languageCode.toLowerCase();
    return _messages[lang]?['errorTryAgain'] ??
        _messages['en']!['errorTryAgain']!;
  }
}

const Map<String, Map<String, String>> _messages = {
  'pt': {
    'errorOffline': 'Sem internet. Verifique sua conexão e tente novamente.',
    'errorTimeout': 'A conexão demorou mais que o esperado. Tente novamente.',
    'errorServerUnavailable':
        'Serviço temporariamente indisponível. Tente novamente.',
    'errorApiFailed':
        'Não foi possível concluir a ação agora. Tente novamente.',
    'errorUnauthorized': 'Sua sessão expirou. Entre novamente para continuar.',
    'errorForbidden': 'Você não tem permissão para realizar esta ação.',
    'errorPayoutAccessDenied':
        'Não foi possível carregar a conta de recebimento. Saia e entre de novo, ou confirme que está na conta de trabalhador. Se o problema continuar, contacte o suporte.',
    'errorNotFound': 'Não encontramos o recurso solicitado.',
    'errorTryAgain': 'Tentar novamente',
  },
  'en': {
    'errorOffline':
        'No internet connection. Check your network and try again.',
    'errorTimeout': 'The connection took too long. Please try again.',
    'errorServerUnavailable':
        'Service is temporarily unavailable. Please try again.',
    'errorApiFailed':
        'We could not complete this action right now. Please try again.',
    'errorUnauthorized': 'Your session has expired. Please sign in again.',
    'errorForbidden': 'You do not have permission to perform this action.',
    'errorPayoutAccessDenied':
        'Could not load your payout account. Sign out and back in, or make sure you are using a worker profile. Contact support if this keeps happening.',
    'errorNotFound': 'We could not find the requested resource.',
    'errorTryAgain': 'Try again',
  },
  'es': {
    'errorOffline': 'Sin internet. Verifica tu conexión e inténtalo de nuevo.',
    'errorTimeout': 'La conexión tardó demasiado. Inténtalo de nuevo.',
    'errorServerUnavailable':
        'Servicio temporalmente no disponible. Inténtalo de nuevo.',
    'errorApiFailed':
        'No pudimos completar esta acción ahora. Inténtalo de nuevo.',
    'errorUnauthorized': 'Tu sesión expiró. Inicia sesión nuevamente.',
    'errorForbidden': 'No tienes permiso para realizar esta acción.',
    'errorPayoutAccessDenied':
        'No pudimos cargar la cuenta de cobro. Cierra sesión y vuelve a entrar, o confirma que usas el perfil de trabajador. Si sigue igual, contacta con soporte.',
    'errorNotFound': 'No encontramos el recurso solicitado.',
    'errorTryAgain': 'Intentar de nuevo',
  },
  'nl': {
    'errorOffline':
        'Geen internetverbinding. Controleer je netwerk en probeer opnieuw.',
    'errorTimeout': 'De verbinding duurde te lang. Probeer opnieuw.',
    'errorServerUnavailable':
        'De service is tijdelijk niet beschikbaar. Probeer opnieuw.',
    'errorApiFailed':
        'We konden deze actie nu niet voltooien. Probeer opnieuw.',
    'errorUnauthorized': 'Je sessie is verlopen. Log opnieuw in.',
    'errorForbidden': 'Je hebt geen toestemming om deze actie uit te voeren.',
    'errorPayoutAccessDenied':
        'Je uitbetalingsrekening kon niet worden geladen. Meld je af en weer aan, of controleer of je het werkprofiel gebruikt. Neem contact op met support als het zo blijft.',
    'errorNotFound': 'We konden de gevraagde gegevens niet vinden.',
    'errorTryAgain': 'Opnieuw proberen',
  },
};
