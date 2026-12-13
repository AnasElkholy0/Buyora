import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  static const _preferenceKey = 'buyora.language_code';
  Locale _locale = const Locale('en');

  Locale get locale => _locale;
  bool get isArabic => _locale.languageCode == 'ar';

  LanguageProvider() {
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final savedCode = await SharedPreferencesAsync().getString(_preferenceKey);
    if (savedCode != 'ar' && savedCode != 'en') return;
    _locale = Locale(savedCode!);
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    _locale = Locale(isArabic ? 'en' : 'ar');
    notifyListeners();
    await SharedPreferencesAsync()
        .setString(_preferenceKey, _locale.languageCode);
  }
}
