import 'dart:ui';

import 'dio_error_mapper.dart';

class UserErrorMessage {
  const UserErrorMessage._();

  static String from(Object error, Locale locale) {
    final mapped = DioErrorMapper.map(error);
    final lang = locale.languageCode.toLowerCase();
    return _messages[lang]?[mapped.messageKey] ??
        _messages['en']![mapped.messageKey]!;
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
    'errorNotFound': 'We konden de gevraagde gegevens niet vinden.',
    'errorTryAgain': 'Opnieuw proberen',
  },
};
