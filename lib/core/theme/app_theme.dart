import 'package:flutter/material.dart';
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

  static final ThemeData light = _build(
    AppColors.light,
    AppSemanticColors.light,
    AppUiStyle.normal,
  );
  static final ThemeData dark = _build(
    AppColors.dark,
    AppSemanticColors.dark,
    AppUiStyle.normal,
  );
  static final ThemeData lightGlass = _build(
    AppColors.light,
    AppSemanticColors.light,
    AppUiStyle.glass,
  );
  static final ThemeData darkGlass = _build(
    AppColors.dark,
    AppSemanticColors.dark,
    AppUiStyle.glass,
  );

  /// Returns the cached theme for [brightness] and [style].
  static ThemeData forStyle({
    required Brightness brightness,
    required UiStyle style,
  }) => switch ((brightness, style)) {
    (Brightness.light, UiStyle.normal) => light,
    (Brightness.dark, UiStyle.normal) => dark,
    (Brightness.light, UiStyle.glass) => lightGlass,
    (Brightness.dark, UiStyle.glass) => darkGlass,
  };

  static ThemeData _build(
    ColorScheme scheme,
    AppSemanticColors semantic,
    AppUiStyle uiStyle,
  ) {
    final isGlass = uiStyle.isGlass;
    final isLight = scheme.brightness == Brightness.light;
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
              ? Colors.white.withValues(alpha: 0.48)
              : Colors.white.withValues(alpha: 0.09))
        : (isLight ? const Color(0xFFF4F7FD) : const Color(0xFF151F31));
    final inputBorderColor = isGlass
        ? (isLight
              ? Colors.white.withValues(alpha: 0.82)
              : Colors.white.withValues(alpha: 0.22))
        : scheme.outlineVariant;

    return base.copyWith(
      textTheme: textTheme,
      extensions: [semantic, uiStyle],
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
        toolbarHeight: 54,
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
                    ? Colors.white.withValues(alpha: 0.68)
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
          vertical: AppSpacing.md + 2,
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
        side: WidgetStateBorderSide.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? BorderSide(color: scheme.primary)
              : BorderSide(color: inputBorderColor),
        ),
        backgroundColor: isGlass
            ? (isLight
                  ? Colors.white.withValues(alpha: 0.44)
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
                    ? Colors.white.withValues(alpha: 0.72)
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
            ? (isLight ? const Color(0xDCEBF4FF) : const Color(0xDE0A1428))
            : scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: isGlass
            ? (isLight
                  ? const Color(0x660B1324)
                  : Colors.white.withValues(alpha: 0.38))
            : scheme.outline.withValues(alpha: 0.4),
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheet),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isGlass
            ? (isLight ? const Color(0xDDF2F7FF) : const Color(0xDE0E182B))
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
        minVerticalPadding: AppSpacing.sm,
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
        fontSize: 27,
        weight: FontWeight.w800,
        letterSpacing: -0.7,
        height: 1.18,
      ),
      headlineMedium: tune(
        base.headlineMedium,
        fontSize: 21,
        weight: FontWeight.w700,
        letterSpacing: -0.45,
        height: 1.24,
      ),
      headlineSmall: tune(
        base.headlineSmall,
        fontSize: 17.5,
        weight: FontWeight.w700,
        letterSpacing: -0.25,
        height: 1.28,
      ),
      titleLarge: tune(
        base.titleLarge,
        fontSize: 16.5,
        weight: FontWeight.w700,
        letterSpacing: -0.25,
        height: 1.32,
      ),
      titleMedium: tune(
        base.titleMedium,
        fontSize: 14.5,
        weight: FontWeight.w600,
        letterSpacing: -0.1,
        height: 1.35,
      ),
      titleSmall: tune(
        base.titleSmall,
        fontSize: 13.5,
        weight: FontWeight.w600,
        height: 1.35,
      ),
      bodyLarge: tune(base.bodyLarge, fontSize: 14, height: 1.45),
      bodyMedium: tune(base.bodyMedium, fontSize: 13, height: 1.45),
      bodySmall: tune(base.bodySmall, fontSize: 12, height: 1.4),
      labelLarge: tune(
        base.labelLarge,
        fontSize: 13,
        weight: FontWeight.w600,
        height: 1.3,
      ),
      labelMedium: tune(
        base.labelMedium,
        fontSize: 11.5,
        weight: FontWeight.w600,
        height: 1.35,
      ),
      labelSmall: tune(
        base.labelSmall,
        fontSize: 10.5,
        weight: FontWeight.w500,
        height: 1.3,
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
