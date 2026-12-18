import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_khata/features/settings/domain/settings_repository.dart';

/// Persisted codes for [ThemeMode].
abstract final class AppThemeModes {
  static const String system = 'system';
  static const String light = 'light';
  static const String dark = 'dark';

  static ThemeMode resolve(String? code) => switch (code) {
    light => ThemeMode.light,
    dark => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  static String codeOf(ThemeMode mode) => switch (mode) {
    ThemeMode.light => light,
    ThemeMode.dark => dark,
    ThemeMode.system => system,
  };
}

/// Holds the active appearance mode and persists changes to `app_settings`.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit({
    required this._settings,
    ThemeMode initialMode = ThemeMode.system,
  }) : super(initialMode);

  final SettingsRepository _settings;

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == state) return;
    emit(mode);
    unawaited(_settings.saveThemeModeCode(AppThemeModes.codeOf(mode)));
  }
}
