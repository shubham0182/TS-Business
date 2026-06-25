import 'package:flutter/material.dart';
import 'package:bloc/bloc.dart';
import '../data/firestore_service.dart';
import '../data/hive_database.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  static const String _themeKey = 'theme_mode';

  ThemeCubit() : super(_loadThemeMode());

  static ThemeMode _loadThemeMode() {
    final box = HiveDatabase.settingsBox;
    final value = box.get(_themeKey, defaultValue: 'system');
    return _themeModeFromString(value);
  }

  static ThemeMode _themeModeFromString(String value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'white':
        return ThemeMode.light;
      default:
        return ThemeMode.system;
    }
  }

  bool get isWhiteTheme {
    final box = HiveDatabase.settingsBox;
    return box.get(_themeKey, defaultValue: 'system') == 'white';
  }

  void setTheme(String theme) {
    final box = HiveDatabase.settingsBox;
    box.put(_themeKey, theme);
    FirestoreService.saveTheme(theme);
    emit(_themeModeFromString(theme));
  }

  Future<void> loadFromFirestore() async {
    final remoteTheme = await FirestoreService.loadTheme();
    if (remoteTheme != null) {
      final box = HiveDatabase.settingsBox;
      box.put(_themeKey, remoteTheme);
      emit(_themeModeFromString(remoteTheme));
    }
  }
}
