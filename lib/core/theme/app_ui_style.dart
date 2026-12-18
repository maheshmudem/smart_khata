import 'package:flutter/material.dart';

/// Visual surface style selectable by the merchant in Settings -> More.
///
/// - [normal]: crisp, solid high-contrast modern fintech cards & bars.
/// - [glass]: iPhone-inspired optical Liquid Glass surfaces over a luminous
///   aurora canvas with specular rim highlights and a floating frosted dock.
enum UiStyle { normal, glass }

/// Persisted codes for [UiStyle] stored in `app_settings` (key: `ui_style`).
abstract final class AppUiStyles {
  static const String normal = 'normal';
  static const String glass = 'glass';

  /// Defaults to [UiStyle.glass] on fresh installs unless explicitly switched
  /// to [normal].
  static UiStyle resolve(String? code) => switch (code) {
    normal => UiStyle.normal,
    glass => UiStyle.glass,
    _ => UiStyle.glass,
  };

  static String codeOf(UiStyle style) => switch (style) {
    UiStyle.normal => normal,
    UiStyle.glass => glass,
  };
}

/// Theme extension carrying the active [UiStyle] down to core widgets without
/// coupling `lib/core/` to `lib/app/` or `lib/features/`.
@immutable
class AppUiStyle extends ThemeExtension<AppUiStyle> {
  const AppUiStyle(this.style);

  final UiStyle style;

  bool get isGlass => style == UiStyle.glass;

  static const AppUiStyle normal = AppUiStyle(UiStyle.normal);
  static const AppUiStyle glass = AppUiStyle(UiStyle.glass);

  @override
  AppUiStyle copyWith({UiStyle? style}) => AppUiStyle(style ?? this.style);

  @override
  AppUiStyle lerp(AppUiStyle? other, double t) {
    if (other == null) return this;
    return t < 0.5 ? this : other;
  }
}

extension AppUiStyleX on BuildContext {
  /// Active visual style (`normal` or `glass`).
  UiStyle get uiStyle =>
      Theme.of(this).extension<AppUiStyle>()?.style ?? UiStyle.normal;

  /// Whether iPhone-grade Liquid Glass rendering is active.
  bool get isLiquidGlass => uiStyle == UiStyle.glass;
}
