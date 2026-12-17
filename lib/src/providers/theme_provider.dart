import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../i18n/app_strings.dart';
import 'new_app_policy.dart';

enum NeonTheme {
  cyan,
  emerald,
  purple,
  gold,
}

class ThemeProvider extends ChangeNotifier {
  NeonTheme _currentTheme = NeonTheme.cyan;
  String _currentLanguage = 'en';

  NeonTheme get currentTheme => _currentTheme;
  String get currentLanguage => _currentLanguage;

  Color get primaryAccent {
    switch (_currentTheme) {
      case NeonTheme.cyan:
        return Colors.cyanAccent;
      case NeonTheme.emerald:
        return const Color(0xFF10B981);
      case NeonTheme.purple:
        return Colors.purpleAccent.shade100;
      case NeonTheme.gold:
        return Colors.amberAccent;
    }
  }

  Color get primaryDarkAccent {
    switch (_currentTheme) {
      case NeonTheme.cyan:
        return Colors.cyan.shade900;
      case NeonTheme.emerald:
        return const Color(0xFF065F46);
      case NeonTheme.purple:
        return Colors.purple.shade900;
      case NeonTheme.gold:
        return Colors.amber.shade900;
    }
  }

  String get themeName {
    switch (_currentTheme) {
      case NeonTheme.cyan:
        return 'Neon Cyan';
      case NeonTheme.emerald:
        return 'Emerald Green';
      case NeonTheme.purple:
        return 'Electric Purple';
      case NeonTheme.gold:
        return 'Sunset Gold';
    }
  }

  ThemeProvider() {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final index = prefs.getInt('neon_theme_idx') ?? 0;
      _currentLanguage = prefs.getString('app_language') ?? 'en';
      AppStrings.lang = _currentLanguage;

      if (index >= 0 && index < NeonTheme.values.length) {
        _currentTheme = NeonTheme.values[index];
      }
      notifyListeners();
      // The new-app notification is posted with the app closed, in the
      // language saved here.
      await saveNewAppNoticeTexts();
    } catch (_) {}
  }

  void setTheme(NeonTheme theme) async {
    _currentTheme = theme;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('neon_theme_idx', theme.index);
    } catch (_) {}
    notifyListeners();
  }

  void setLanguage(String langCode) async {
    _currentLanguage = langCode;
    AppStrings.lang = langCode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_language', langCode);
    } catch (_) {}
    notifyListeners();
    await saveNewAppNoticeTexts();
  }
}
