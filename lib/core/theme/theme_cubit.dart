import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  static const String settingsBoxName = 'settingsBox';
  static const String themeKey = 'appThemeMode';

  ThemeCubit() : super(ThemeMode.dark) {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    try {
      final box = await Hive.openBox(settingsBoxName);
      final isDark = box.get(themeKey, defaultValue: true);
      emit(isDark ? ThemeMode.dark : ThemeMode.light);
    } catch (_) {
      emit(ThemeMode.dark);
    }
  }

  Future<void> toggleTheme() async {
    final newMode = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    emit(newMode);
    try {
      final box = await Hive.openBox(settingsBoxName);
      await box.put(themeKey, newMode == ThemeMode.dark);
    } catch (_) {}
  }

  Future<void> setTheme(ThemeMode mode) async {
    emit(mode);
    try {
      final box = await Hive.openBox(settingsBoxName);
      await box.put(themeKey, mode == ThemeMode.dark);
    } catch (_) {}
  }
}
