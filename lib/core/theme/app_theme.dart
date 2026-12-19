import 'package:flutter/material.dart';
import 'package:smart_khata/core/theme/app_bg_theme.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';

/// Apple Ocean Sapphire Material 3 themes for Smart Khata supporting both
/// **Normal** and **Liquid Glass** visual styles.
abstract final class AppTheme {
  /// Bundled offline geometric display & UI face (ADR-024).
  static const String fontFamily = 'PlusJakartaSans';

  /// Telugu script and fallback symbols (`₹`, `−`) bundled offline.
  static const List<String> fontFamilyFallback = [
    'NotoSansTelugu',
    'NotoSans',
  ];

  static final Map<(Brightness, UiStyle, AppBgTheme), ThemeData> _cache = {};

  static final ThemeData light = forStyle(
    brightness: Brightness.light,
    style: UiStyle.normal,
  );
  static final ThemeData dark = forStyle(
    brightness: Brightness.dark,
    style: UiStyle.normal,
  );
  static final ThemeData lightGlass = forStyle(
    brightness: Brightness.light,
    style: UiStyle.glass,
  );
  static final ThemeData darkGlass = forStyle(
    brightness: Brightness.dark,
    style: UiStyle.glass,
  );

  /// Returns the cached theme for [brightness], [style], and [bgTheme].
  static ThemeData forStyle({
    required Brightness brightness,
    required UiStyle style,
    AppBgTheme bgTheme = AppBgTheme.studio,
  }) => _cache.putIfAbsent(
    (brightness, style, bgTheme),
    () => _build(
      AppColors.schemeFor(brightness, bgTheme),
      brightness == Brightness.light
          ? AppSemanticColors.light
          : AppSemanticColors.dark,
      style == UiStyle.glass ? AppUiStyle.glass : AppUiStyle.normal,
      AppBgThemeExt(bgTheme),
    ),
  );

  static ThemeData _build(
    ColorScheme scheme,
    AppSemanticColors semantic,
    AppUiStyle uiStyle,
    AppBgThemeExt bgThemeExt,
  ) {
    final isGlass = uiStyle.isGlass;
    final isLight = scheme.brightness == Brightness.light;
    final palette = bgThemeExt.palette;
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
    final textTheme = _textTheme(base.textTheme, scheme);

    const controlShape = RoundedRectangleBorder(
      borderRadius: AppRadius.control,
    );
    const buttonSize = Size(
      AppSizes.minTouchTarget,
      AppSizes.buttonHeight,
    );
    final buttonText = textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w700,
    );

    final inputFill = isGlass
        ? (isLight
              ? Colors.white.withValues(alpha: 0.34)
              : Colors.white.withValues(alpha: 0.09))
        : (isLight
              ? palette.lightNormalInputFill
              : palette.darkNormalInputFill);
    final inputBorderColor = isGlass
        ? (isLight
              ? Colors.white.withValues(alpha: 0.90)
              : Colors.white.withValues(alpha: 0.22))
        : scheme.outlineVariant;

    return base.copyWith(
      textTheme: textTheme,
      extensions: [semantic, uiStyle, bgThemeExt],
      scaffoldBackgroundColor: scheme.surfaceContainerLow,
      appBarTheme: AppBarTheme(
        backgroundColor: isGlass
            ? Colors.transparent
            : scheme.surfaceContainerLow,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: isGlass ? 0 : 0.5,
        shadowColor: scheme.outlineVariant,
        centerTitle: false,
        toolbarHeight: 48,
        titleSpacing: AppSpacing.lg,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm + 2,
          ),
          shape: controlShape,
          textStyle: buttonText,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm + 2,
          ),
          shape: controlShape,
          textStyle: buttonText,
          side: BorderSide(color: inputBorderColor),
          backgroundColor: isGlass
              ? (isLight
                    ? Colors.white.withValues(alpha: 0.38)
                    : Colors.white.withValues(alpha: 0.07))
              : scheme.surfaceContainerLowest,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 40),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          shape: controlShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        isDense: true,
        fillColor: inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md + 2,
          vertical: AppSpacing.md + 1,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w700,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
        ),
        border: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: inputBorderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: inputBorderColor),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(
            color: inputBorderColor.withValues(alpha: 0.5),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(
            color: scheme.primary,
            width: AppBorders.focused,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(
            color: scheme.error,
            width: AppBorders.focused,
          ),
        ),
        errorMaxLines: 3,
        helperMaxLines: 3,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLowest,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.card,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 62,
        elevation: 0,
        backgroundColor: isGlass
            ? Colors.transparent
            : scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        indicatorColor: isGlass
            ? (isLight
                  ? Colors.white.withValues(alpha: 0.68)
                  : Colors.white.withValues(alpha: 0.18))
            : scheme.primaryContainer,
        indicatorShape: isGlass
            ? StadiumBorder(
                side: BorderSide(
                  color: Colors.white.withValues(alpha: isLight ? 0.95 : 0.36),
                  width: 1.1,
                ),
              )
            : const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: AppSizes.iconMd,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelSmall?.copyWith(
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.control),
        surfaceTintColor: Colors.transparent,
        side: WidgetStateBorderSide.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? BorderSide(color: scheme.primary)
              : BorderSide(color: inputBorderColor),
        ),
        color: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : (isGlass
                    ? (isLight
                          ? Colors.white.withValues(alpha: 0.36)
                          : Colors.white.withValues(alpha: 0.10))
                    : scheme.surfaceContainerLowest),
        ),
        backgroundColor: isGlass
            ? (isLight
                  ? Colors.white.withValues(alpha: 0.36)
                  : Colors.white.withValues(alpha: 0.10))
            : scheme.surfaceContainerLowest,
        selectedColor: scheme.primary,
        checkmarkColor: scheme.onPrimary,
        labelStyle: textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? scheme.onPrimary
                : scheme.onSurface,
          ),
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: scheme.onPrimary,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: AppSpacing.xs,
        ),
        labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: const Size(44, 42),
          visualDensity: VisualDensity.compact,
          shape: controlShape,
          side: BorderSide(color: inputBorderColor),
          backgroundColor: isGlass
              ? (isLight
                    ? Colors.white.withValues(alpha: 0.36)
                    : Colors.white.withValues(alpha: 0.08))
              : scheme.surfaceContainerLowest,
          foregroundColor: scheme.onSurfaceVariant,
          selectedBackgroundColor: scheme.primary,
          selectedForegroundColor: scheme.onPrimary,
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        highlightElevation: 4,
        shape: controlShape,
        extendedTextStyle: textTheme.titleSmall,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isGlass
            ? Colors.transparent
            : scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        elevation: isGlass ? 0 : null,
        dragHandleColor: scheme.outline.withValues(alpha: 0.4),
        showDragHandle: !isGlass,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheet),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isGlass
            ? (isLight
                  ? Colors.white.withValues(alpha: 0.88)
                  : palette.darkNormalCard.withValues(alpha: 0.92))
            : scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.xl)),
          side: BorderSide(color: inputBorderColor, width: isGlass ? 1.4 : 1),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: controlShape,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
      ),
      listTileTheme: const ListTileThemeData(
        dense: true,
        minVerticalPadding: 6,
        visualDensity: VisualDensity(vertical: -1),
        contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.md + 2),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: isGlass ? 0.65 : 1.0),
        thickness: AppBorders.hairline,
        space: 1,
      ),
    );
  }

  /// Crisp, modern fintech type hierarchy — tight, refined proportions with
  /// clean Telugu line-height headroom.
  static TextTheme _textTheme(TextTheme base, ColorScheme scheme) {
    TextStyle? tune(
      TextStyle? style, {
      FontWeight? weight,
      double? height,
      double? letterSpacing,
      double? fontSize,
    }) => style?.copyWith(
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
      fontSize: fontSize,
    );

    return base.copyWith(
      displaySmall: tune(
        base.displaySmall,
        fontSize: 24,
        weight: FontWeight.w800,
        letterSpacing: -0.65,
        height: 1.18,
      ),
      headlineMedium: tune(
        base.headlineMedium,
        fontSize: 19,
        weight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.24,
      ),
      headlineSmall: tune(
        base.headlineSmall,
        fontSize: 16,
        weight: FontWeight.w700,
        letterSpacing: -0.25,
        height: 1.26,
      ),
      titleLarge: tune(
        base.titleLarge,
        fontSize: 15.5,
        weight: FontWeight.w700,
        letterSpacing: -0.25,
        height: 1.3,
      ),
      titleMedium: tune(
        base.titleMedium,
        fontSize: 13.5,
        weight: FontWeight.w600,
        letterSpacing: -0.1,
        height: 1.32,
      ),
      titleSmall: tune(
        base.titleSmall,
        fontSize: 12.5,
        weight: FontWeight.w600,
        height: 1.32,
      ),
      bodyLarge: tune(base.bodyLarge, fontSize: 13.5, height: 1.42),
      bodyMedium: tune(base.bodyMedium, fontSize: 12.5, height: 1.42),
      bodySmall: tune(base.bodySmall, fontSize: 11.5, height: 1.38),
      labelLarge: tune(
        base.labelLarge,
        fontSize: 12.5,
        weight: FontWeight.w600,
        height: 1.28,
      ),
      labelMedium: tune(
        base.labelMedium,
        fontSize: 11,
        weight: FontWeight.w600,
        height: 1.32,
      ),
      labelSmall: tune(
        base.labelSmall,
        fontSize: 10,
        weight: FontWeight.w500,
        height: 1.28,
      ),
    );
  }

  /// Style for monetary amounts: tabular figures so columns line up cleanly.
  static TextStyle? amountStyle(TextStyle? base) => base?.copyWith(
    fontWeight: FontWeight.w700,
    letterSpacing: -0.35,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
