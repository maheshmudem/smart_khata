import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_khata/core/theme/app_bg_theme.dart';
import 'package:smart_khata/features/settings/domain/settings_repository.dart';

/// Holds the active background theme preset (`Studio Silk`, `Ocean Depth`,
/// `Emerald Mist`, `Sunset Silk`, `Royal Iris`, `Titanium Graphite`) and
/// persists changes to `app_settings` (key: `bg_theme`).
class BgThemeCubit extends Cubit<AppBgTheme> {
  BgThemeCubit({
    required this._settings,
    AppBgTheme initialTheme = AppBgTheme.studio,
  }) : super(initialTheme);

  final SettingsRepository _settings;

  Future<void> setBgTheme(AppBgTheme theme) async {
    if (theme == state) return;
    emit(theme);
    unawaited(_settings.saveBgThemeCode(AppBgThemes.codeOf(theme)));
  }
}
