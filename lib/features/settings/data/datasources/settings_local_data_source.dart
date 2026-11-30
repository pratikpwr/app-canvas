import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/core/error/exceptions.dart';
import 'package:app/features/settings/domain/entities/app_settings.dart';

abstract interface class SettingsLocalDataSource {
  Future<AppSettings> getSettings();
  Future<void> saveSettings(AppSettings settings);
}

class SharedPrefsSettingsDataSource implements SettingsLocalDataSource {
  const SharedPrefsSettingsDataSource({required this.sharedPreferences});

  final SharedPreferences sharedPreferences;

  static const _themeModeKey = 'theme_mode';
  static const _localeKey = 'locale';
  static const _analyticsKey = 'analytics_granted';

  @override
  Future<AppSettings> getSettings() async {
    try {
      final themeModeIndex = sharedPreferences.getInt(_themeModeKey) ?? 0;
      final localeCode = sharedPreferences.getString(_localeKey) ?? 'en';
      final analyticsGranted =
          sharedPreferences.getBool(_analyticsKey) ?? false;

      return AppSettings(
        themeMode: ThemeMode.values[themeModeIndex],
        locale: Locale(localeCode),
        analyticsGranted: analyticsGranted,
      );
    } on Exception {
      throw const CacheException(message: 'Failed to read settings');
    }
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    try {
      await Future.wait([
        sharedPreferences.setInt(_themeModeKey, settings.themeMode.index),
        sharedPreferences.setString(_localeKey, settings.locale.languageCode),
        sharedPreferences.setBool(_analyticsKey, settings.analyticsGranted),
      ]);
    } on Exception {
      throw const CacheException(message: 'Failed to save settings');
    }
  }
}
