import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/features/settings/domain/settings_repository.dart';

/// Holds the active visual style (`Normal` or `Liquid Glass`) and persists
/// changes to `app_settings` (key: `ui_style`).
class UiStyleCubit extends Cubit<UiStyle> {
  UiStyleCubit({
    required this._settings,
    UiStyle initialStyle = UiStyle.glass,
  }) : super(initialStyle);

  final SettingsRepository _settings;

  Future<void> setUiStyle(UiStyle style) async {
    if (style == state) return;
    emit(style);
    unawaited(_settings.saveUiStyleCode(AppUiStyles.codeOf(style)));
  }
}
