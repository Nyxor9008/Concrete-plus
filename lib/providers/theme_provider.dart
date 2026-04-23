// ============================================================
// theme_provider.dart — الوضع الليلي / النهاري مع حفظ التفضيل
// ============================================================
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const _key = 'isDarkMode';
  bool _isDark = false; // يبدأ بالوضع النهاري كافتراضي

  bool get isDark => _isDark;
  ThemeMode get themeMode => _isDark ? ThemeMode.dark : ThemeMode.light;

  ThemeProvider() { _load(); }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    _isDark = p.getBool(_key) ?? false; // افتراضي: وضع نهاري
    _applySystemUI();
    notifyListeners();
  }

  Future<void> toggle() async {
    _isDark = !_isDark;
    _applySystemUI();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_key, _isDark);
  }

  void _applySystemUI() {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: _isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: _isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: _isDark ? const Color(0xFF0F1929) : Colors.white,
      systemNavigationBarIconBrightness: _isDark ? Brightness.light : Brightness.dark,
    ));
  }
}
