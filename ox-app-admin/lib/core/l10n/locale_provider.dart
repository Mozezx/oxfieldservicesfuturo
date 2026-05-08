import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kLocaleKey = 'selected_locale';

final adminLocaleProvider = StateNotifierProvider<AdminLocaleNotifier, Locale>((ref) {
  return AdminLocaleNotifier();
});

class AdminLocaleNotifier extends StateNotifier<Locale> {
  AdminLocaleNotifier() : super(_resolveSupportedLocale(WidgetsBinding.instance.platformDispatcher.locale)) {
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_kLocaleKey);
    if (code != null) {
      state = _resolveSupportedLocale(Locale(code));
      return;
    }
    state = _resolveSupportedLocale(WidgetsBinding.instance.platformDispatcher.locale);
  }

  Future<void> setLocale(Locale locale) async {
    final resolved = _resolveSupportedLocale(locale);
    state = resolved;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLocaleKey, resolved.languageCode);
  }
}

const supportedAdminLocales = [
  Locale('pt'),
  Locale('en'),
  Locale('es'),
  Locale('nl'),
];

const adminLocaleDisplayNames = {
  'pt': 'Português',
  'en': 'English',
  'es': 'Español',
  'nl': 'Nederlands',
};

Locale _resolveSupportedLocale(Locale locale) {
  final lang = locale.languageCode.toLowerCase();
  for (final supported in supportedAdminLocales) {
    if (supported.languageCode == lang) return supported;
  }
  return const Locale('en');
}
