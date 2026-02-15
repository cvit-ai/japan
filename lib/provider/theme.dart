import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider with ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light;
  Color _userColor = Colors.blue;
  Color _adminColor = Colors.indigo;

  ThemeMode get themeMode => _themeMode;
  Color get userColor => _userColor;
  Color get adminColor => _adminColor;

  ThemeProvider() {
    _loadSettings();
  }

  // Settings များကို Device memory မှ ပြန်ဖတ်ခြင်း
  _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _themeMode = (prefs.getBool('isDark') ?? false) ? ThemeMode.dark : ThemeMode.light;
    _userColor = Color(prefs.getInt('userColor') ?? Colors.blue.value);
    _adminColor = Color(prefs.getInt('adminColor') ?? Colors.indigo.value);
    notifyListeners();
  }

  // Dark/Light Mode ပြောင်းခြင်း
  void toggleTheme(bool isDark) async {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDark', isDark);
    notifyListeners();
  }

  // User ဘက်ခြမ်းအတွက် အရောင်ပြောင်းခြင်း
  void setUserColor(Color color) async {
    _userColor = color;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('userColor', color.value);
    notifyListeners();
  }

  // Admin ဘက်ခြမ်းအတွက် အရောင်ပြောင်းခြင်း
  void setAdminColor(Color color) async {
    _adminColor = color;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('adminColor', color.value);
    notifyListeners();
  }
}