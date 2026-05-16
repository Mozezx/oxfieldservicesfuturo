import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kLocaleKey = 'ox_inspector_locale';

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  return LocaleNotifier();
});

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier()
      : super(_resolveSupportedLocale(
            WidgetsBinding.instance.platformDispatcher.locale)) {
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_kLocaleKey);
    if (code != null && mounted) {
      state = _resolveSupportedLocale(Locale(code));
      return;
    }
    if (mounted) {
      state = _resolveSupportedLocale(
          WidgetsBinding.instance.platformDispatcher.locale);
    }
  }

  Future<void> setLocale(Locale locale) async {
    final resolved = _resolveSupportedLocale(locale);
    state = resolved;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLocaleKey, resolved.languageCode);
  }
}

Locale _resolveSupportedLocale(Locale locale) {
  final lang = locale.languageCode.toLowerCase();
  for (final supported in supportedLocales) {
    if (supported.languageCode == lang) return supported;
  }
  return const Locale('pt');
}

const supportedLocales = [
  Locale('pt'),
  Locale('en'),
  Locale('es'),
  Locale('nl'),
];

const localeDisplayNames = {
  'pt': 'Português',
  'en': 'English',
  'es': 'Español',
  'nl': 'Nederlands',
};
