import 'package:flutter/material.dart';
import 'package:smart_khata/core/theme/app_bg_theme.dart';

/// Apple Ocean Sapphire & Mint colour system for Smart Khata.
///
/// Engineered for crisp readability in both **Normal** and **Liquid Glass**
/// modes across Light (Icy Pearl) and Dark (Midnight Obsidian) appearances:
/// - **Ocean Sapphire (`#005CE6` / `#60A5FA`)** drives brand actions, active
///   navigation pills, focus rings, and hero Khata covers
/// - **Mint Emerald (`#047857` / `#34D399`)** strictly signals receivables /
///   money coming into the shop
/// - **Coral Rose (`#C81E3E` / `#FB7185`)** strictly signals payables /
///   outflows / reversals
/// - **Deep Iris (`#4338CA` / `#A5B4FC`)** signals supplier accounts & advances
/// - **Warm Amber (`#A14807` / `#FBBF24`)** signals overdue alerts, expenses,
///   and cash count variance
///
/// Every foreground/background pair meets or exceeds WCAG AA (4.5:1) and is
/// verified by `test/core/theme/contrast_test.dart`.
abstract final class AppColors {
  /// Primary brand ink: Apple Ocean Sapphire (5.72:1 on white, 5.20:1 on pearl).
  static const Color brandSapphire = Color(0xFF005CE6);

  /// Deep midnight fountain ink for primary typography.
  static const Color brandInk = Color(0xFF0B1324);

  /// Supplier khata accent: Deep Iris Indigo.
  static const Color brandIndigo = Color(0xFF4338CA);

  /// Mint Emerald for receivables & money received.
  static const Color brandEmerald = Color(0xFF047857);

  /// Coral Rose for payables & money out.
  static const Color brandCoral = Color(0xFFC81E3E);

  /// Warm Amber (WCAG AA text/icon safe on light surfaces).
  static const Color brandAmberSafe = Color(0xFFA14807);

  /// Bright amber accent for decorative highlights/pills only.
  static const Color brandAmberBright = Color(0xFFF59E0B);

  /// Subtle hairline rule tints.
  static const Color ledgerRuleLight = Color(0xFFD5E0F0);
  static const Color ledgerRuleDark = Color(0xFF1E2C42);

  // Kept as aliases so existing references compile cleanly.
  static const Color brandCrimson = brandSapphire;
  static const Color brandCobalt = brandSapphire;
  static const Color brandSlateInk = brandInk;
  static const Color brandForest = brandSapphire;
  static const Color brandBrassSafe = brandAmberSafe;
  static const Color brandBrassBright = brandAmberBright;
  static const Color brandBrass = brandAmberSafe;
  static const Color brandSlate = brandInk;
  static const Color brandAmber = brandAmberBright;

  static final ColorScheme light =
      ColorScheme.fromSeed(
        seedColor: brandSapphire,
      ).copyWith(
        primary: brandSapphire,
        onPrimary: const Color(0xFFFFFFFF),
        primaryContainer: const Color(0xFFDBEAFE),
        onPrimaryContainer: const Color(0xFF003585),
        secondary: brandIndigo,
        onSecondary: const Color(0xFFFFFFFF),
        secondaryContainer: const Color(0xFFE0E7FF),
        onSecondaryContainer: const Color(0xFF1E1B4B),
        tertiary: brandAmberSafe,
        onTertiary: const Color(0xFFFFFFFF),
        tertiaryContainer: const Color(0xFFFEF3C7),
        onTertiaryContainer: const Color(0xFF713F12),
        surface: const Color(0xFFEFF4FB),
        onSurface: const Color(0xFF0B1324),
        onSurfaceVariant: const Color(0xFF475569),
        surfaceContainerLowest: const Color(0xFFFFFFFF),
        surfaceContainerLow: const Color(0xFFEFF4FB),
        surfaceContainer: const Color(0xFFE5EEF9),
        surfaceContainerHigh: const Color(0xFFDAE6F5),
        surfaceContainerHighest: const Color(0xFFCDDCEF),
        outline: const Color(0xFF64748B),
        outlineVariant: const Color(0xFFD5E0F0),
        error: brandCoral,
        onError: const Color(0xFFFFFFFF),
        errorContainer: const Color(0xFFFFE4E9),
        onErrorContainer: const Color(0xFF7F1027),
        inverseSurface: const Color(0xFF0F172A),
        onInverseSurface: const Color(0xFFF8FAFC),
        inversePrimary: const Color(0xFF93C5FD),
      );

  static final ColorScheme dark =
      ColorScheme.fromSeed(
        seedColor: brandSapphire,
        brightness: Brightness.dark,
      ).copyWith(
        primary: const Color(0xFF60A5FA),
        onPrimary: const Color(0xFF001C47),
        primaryContainer: const Color(0xFF0F2954),
        onPrimaryContainer: const Color(0xFFDBEAFE),
        secondary: const Color(0xFFA5B4FC),
        onSecondary: const Color(0xFF1E1B4B),
        secondaryContainer: const Color(0xFF232059),
        onSecondaryContainer: const Color(0xFFE0E7FF),
        tertiary: const Color(0xFFFBBF24),
        onTertiary: const Color(0xFF422006),
        tertiaryContainer: const Color(0xFF422508),
        onTertiaryContainer: const Color(0xFFFEF3C7),
        surface: const Color(0xFF070B14),
        onSurface: const Color(0xFFF1F5FD),
        onSurfaceVariant: const Color(0xFF94A3B8),
        surfaceContainerLowest: const Color(0xFF111827),
        surfaceContainerLow: const Color(0xFF070B14),
        surfaceContainer: const Color(0xFF182235),
        surfaceContainerHigh: const Color(0xFF202D44),
        surfaceContainerHighest: const Color(0xFF2C3C59),
        outline: const Color(0xFF64748B),
        outlineVariant: const Color(0xFF1E2C42),
        error: const Color(0xFFFB7185),
        onError: const Color(0xFF450A17),
        errorContainer: const Color(0xFF4C0F1D),
        onErrorContainer: const Color(0xFFFFE4E9),
        inverseSurface: const Color(0xFFF1F5FD),
        onInverseSurface: const Color(0xFF0B1324),
        inversePrimary: brandSapphire,
      );

  /// Returns a [ColorScheme] harmoniously tinted to [bgTheme] for [brightness].
  /// Every surface preserves >= 4.5:1 WCAG AA contrast for all text & semantic
  /// tokens (verified across all 6 presets in `contrast_test.dart`).
  static ColorScheme schemeFor(Brightness brightness, AppBgTheme bgTheme) {
    final p = AppBgThemes.paletteOf(bgTheme);
    if (brightness == Brightness.light) {
      return light.copyWith(
        surface: p.lightNormalSurface,
        surfaceContainerLow: p.lightNormalSurface,
        surfaceContainer: p.lightNormalContainer,
        surfaceContainerHigh: p.lightNormalContainerHigh,
        surfaceContainerHighest: p.lightNormalContainerHighest,
        outlineVariant: p.lightNormalOutlineVariant,
      );
    }
    return dark.copyWith(
      surface: p.darkNormalSurface,
      surfaceContainerLow: p.darkNormalSurface,
      surfaceContainerLowest: p.darkNormalCard,
      surfaceContainer: p.darkNormalContainer,
      surfaceContainerHigh: p.darkNormalContainerHigh,
      surfaceContainerHighest: p.darkNormalContainerHighest,
      outlineVariant: p.darkNormalOutlineVariant,
    );
  }
}

/// Optical iPhone iOS 26 Liquid Glass wallpaper & specular refraction tokens.
abstract final class AppGlassColors {
  // Light iOS 26 Ocean Crystal wallpaper gradient & vivid refraction ribbons.
  static const List<Color> lightWallpaper = [
    Color(0xFFC8E0FC), // luminous azure sky top
    Color(0xFFDCECFB), // airy ocean horizon
    Color(0xFFC6ECEF), // aqua crystal mid-lower
    Color(0xFFD5DCFA), // soft periwinkle base
  ];
  static const Color lightOrbSapphire = Color(0xFF2563EB);
  static const Color lightOrbCyan = Color(0xFF06B6D4);
  static const Color lightOrbMint = Color(0xFF10B981);
  static const Color lightOrbIris = Color(0xFF6366F1);

  // Dark iOS 26 Midnight Liquid wallpaper gradient & luminous aurora ribbons.
  static const List<Color> darkWallpaper = [
    Color(0xFF040816),
    Color(0xFF09152E),
    Color(0xFF061B29),
    Color(0xFF070C1E),
  ];
  static const Color darkOrbSapphire = Color(0xFF1D4ED8);
  static const Color darkOrbCyan = Color(0xFF0891B2);
  static const Color darkOrbMint = Color(0xFF059669);
  static const Color darkOrbIris = Color(0xFF4F46E5);

  // Kept for receipt notch compatibility.
  static const Color lightCanvasBase = Color(0xFFD6E8FA);
  static const Color darkCanvasBase = Color(0xFF071022);

  /// Authentic Apple iOS 26 crystal-clear Light Liquid Glass content fill:
  /// genuinely transparent optical glass (44% catch-light -> 20% crystal clear
  /// belly -> 34% bottom caustic bounce) so sculpted wallpaper light waves
  /// visibly refract and bend through every card while dark ink stays crisp.
  static const List<Color> lightFill = [
    Color(0x70FFFFFF), // 44% glossy top-left specular skylight
    Color(0x33FFFFFF), // 20% crystal-clear optical glass center
    Color(0x56FFFFFF), // 34% luminous bottom caustic bounce
  ];

  /// Dark obsidian optical glass card fill.
  static const List<Color> darkFill = [
    Color(0x2EFFFFFF), // 18% silver top-left gleam
    Color(0x1493C5FD), // 8% translucent sapphire body
    Color(0x26080D18), // 15% deep space obsidian base
  ];

  /// Ultra-clear blown-crystal floating iOS 26 Liquid Glass dock & pill fill.
  static const List<Color> lightChromeFill = [
    Color(0x66FFFFFF), // 40% crisp overhead refraction
    Color(0x26FFFFFF), // 15% pure liquid-crystal transparency
    Color(0x4DFFFFFF), // 30% bright caustic underside
  ];

  /// Dark floating Liquid Glass capsule dock fill.
  static const List<Color> darkChromeFill = [
    Color(0x8C151F34),
    Color(0x6A0B1222),
    Color(0x7E121C30),
  ];

  /// 5-stop chromatic carved-crystal specular bevel rim (pure white catch-light
  /// corners + subtle optical prism dispersion along the diagonal edges).
  static List<Color> lightRimFor(Color rimTint) => [
    const Color(0xFFFFFFFF), // razor-crisp 100% white top-left bevel
    const Color(0xA6FFFFFF), // luminous upper-right specular falloff
    rimTint, // chromatic glass prism dispersion
    const Color(0xB3E0F2FE), // cool caustic aqua glint
    const Color(0xFAFFFFFF), // bright white bottom-right counter-glint
  ];

  static List<Color> darkRimFor(Color rimTint) => [
    const Color(0xA3FFFFFF), // crisp titanium-silver top-left bevel
    const Color(0x2CFFFFFF), // quiet dark side
    rimTint, // subtle theme-matched refraction
    const Color(0x2AFFFFFF),
    const Color(0x74E2EEFF), // luminous bottom-right counter-glint
  ];

  static const List<Color> lightRim = [
    Color(0xFFFFFFFF),
    Color(0xA6FFFFFF),
    Color(0x8860A5FA),
    Color(0xB3E0F2FE),
    Color(0xFAFFFFFF),
  ];

  static const List<Color> darkRim = [
    Color(0xA3FFFFFF),
    Color(0x2CFFFFFF),
    Color(0x4860A5FA),
    Color(0x2AFFFFFF),
    Color(0x74E2EEFF),
  ];
}

/// Ocean Sapphire & Obsidian hero book gradients.
///
/// Every colour stop maintains >= 4.5:1 WCAG AA contrast for white and icy
/// muted text (verified in `contrast_test.dart`).
abstract final class AppGradients {
  /// Customer Khata cover: deep Apple Ocean Sapphire.
  static const LinearGradient customers = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF003B99), Color(0xFF004FC7), Color(0xFF0A2558)],
  );

  /// Supplier Khata cover: deep Midnight Iris ledger cover.
  static const LinearGradient suppliers = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1E1B5E), Color(0xFF2D2A7D), Color(0xFF13123D)],
  );

  /// Cash Book / Daily Closing vault: deep Obsidian Teal.
  static const LinearGradient treasury = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0B2233), Color(0xFF11354A), Color(0xFF091824)],
  );

  /// Primary Quick-Add & CTA trigger: vibrant Apple Ocean Sapphire.
  static const LinearGradient action = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF005CE6), Color(0xFF0046B8)],
  );

  /// Primary text and icons on a dark hero cover.
  static const Color onGradient = Color(0xFFFFFFFF);

  /// Secondary icy-blue muted text on a dark hero cover.
  static const Color onGradientMuted = Color(0xFFE4EEFF);
}

/// Crisp tactile elevation shadows calibrated for sapphire pearl & glass.
abstract final class AppShadows {
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x100B1324),
      blurRadius: 14,
      spreadRadius: -3,
      offset: Offset(0, 5),
    ),
    BoxShadow(
      color: Color(0x080B1324),
      blurRadius: 3,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> glassLight = [
    BoxShadow(
      color: Color(0x10003D99),
      blurRadius: 18,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> glassDark = [
    BoxShadow(
      color: Color(0x3D000000),
      blurRadius: 20,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> receipt = [
    BoxShadow(
      color: Color(0x140B1324),
      blurRadius: 14,
      offset: Offset(0, 5),
    ),
  ];

  static const List<BoxShadow> raised = [
    BoxShadow(
      color: Color(0x33005CE6),
      blurRadius: 14,
      offset: Offset(0, 5),
    ),
  ];

  static const List<BoxShadow> dock = [
    BoxShadow(
      color: Color(0x120B1324),
      blurRadius: 16,
      offset: Offset(0, -2),
    ),
  ];

  static const List<BoxShadow> floatingGlassDockLight = [
    BoxShadow(
      color: Color(0x16003D99),
      blurRadius: 22,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> floatingGlassDockDark = [
    BoxShadow(
      color: Color(0x52000000),
      blurRadius: 22,
      offset: Offset(0, 8),
    ),
  ];
}

/// Colours with explicit accounting semantics. They support direction labels
/// and icons and never replace words (PRD 10.4).
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.receivable,
    required this.payable,
    required this.advance,
    required this.warning,
    required this.neutral,
  });

  /// Money coming to the shop: customer owes / inflow (Jama).
  final Color receivable;

  /// Money the shop must pay: supplier due / outflow / expense (Udhar / Out).
  final Color payable;

  /// An advance held either way.
  final Color advance;

  /// Needs attention: overdue, variance, credit limit near/exceeded.
  final Color warning;

  /// Settled or neutral.
  final Color neutral;

  static const AppSemanticColors light = AppSemanticColors(
    receivable: Color(0xFF047857),
    payable: Color(0xFFC81E3E),
    advance: Color(0xFF4338CA),
    warning: Color(0xFFA14807),
    neutral: Color(0xFF475569),
  );

  static const AppSemanticColors dark = AppSemanticColors(
    receivable: Color(0xFF34D399),
    payable: Color(0xFFFB7185),
    advance: Color(0xFFA5B4FC),
    warning: Color(0xFFFBBF24),
    neutral: Color(0xFF94A3B8),
  );

  @override
  AppSemanticColors copyWith({
    Color? receivable,
    Color? payable,
    Color? advance,
    Color? warning,
    Color? neutral,
  }) => AppSemanticColors(
    receivable: receivable ?? this.receivable,
    payable: payable ?? this.payable,
    advance: advance ?? this.advance,
    warning: warning ?? this.warning,
    neutral: neutral ?? this.neutral,
  );

  @override
  AppSemanticColors lerp(AppSemanticColors? other, double t) {
    if (other == null) return this;
    return AppSemanticColors(
      receivable: Color.lerp(receivable, other.receivable, t)!,
      payable: Color.lerp(payable, other.payable, t)!,
      advance: Color.lerp(advance, other.advance, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
    );
  }
}

extension AppSemanticColorsX on BuildContext {
  /// The money-meaning colours of the current theme.
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>()!;
}
