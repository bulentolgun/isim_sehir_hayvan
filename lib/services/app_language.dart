import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

final appLocale = ValueNotifier<Locale>(const Locale('tr'));
const _preferenceKey = 'app_language';
const _supported = {'tr', 'en', 'de', 'es'};

Future<void> loadAppLanguage() async {
  try {
    final preferences = await SharedPreferences.getInstance();
    final code = preferences.getString(_preferenceKey);
    if (code != null && _supported.contains(code))
      appLocale.value = Locale(code);
  } catch (error) {
    debugPrint('App language could not be loaded: $error');
  }
}

Future<void> selectAppLanguage(Locale locale) async {
  final code = locale.languageCode;
  if (!_supported.contains(code)) return;
  appLocale.value = Locale(code);
  try {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_preferenceKey, code);
  } catch (error) {
    debugPrint('App language could not be saved: $error');
  }
}
