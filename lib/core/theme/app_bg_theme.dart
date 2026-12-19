import 'package:flutter/material.dart';

/// User-selectable Apple iPhone-inspired background themes that harmonize
/// **both** **Liquid Glass** (velvety 3D Gaussian silk-fold wallpapers or
/// serene ceramic/OLED plain) and **Normal** (crisp modern fintech canvases).
///
/// Persisted in `app_settings` under key `'bg_theme'` (no schema bump).
enum AppBgTheme { studio, plain, ocean, emerald, sunset, iris, titanium }

/// Persistence codes and palette lookup for [AppBgTheme].
abstract final class AppBgThemes {
  static const String studio = 'studio';
  static const String plain = 'plain';
  static const String ocean = 'ocean';
  static const String emerald = 'emerald';
  static const String sunset = 'sunset';
  static const String iris = 'iris';
  static const String titanium = 'titanium';

  /// Defaults to [AppBgTheme.studio] — Apple's iOS 26 hero silky pearl &
  /// liquid sapphire-aqua mesh in Light mode, Space Black silk in Dark mode.
  static AppBgTheme resolve(String? code) => switch (code) {
    studio => AppBgTheme.studio,
    plain => AppBgTheme.plain,
    ocean => AppBgTheme.ocean,
    emerald => AppBgTheme.emerald,
    sunset => AppBgTheme.sunset,
    iris => AppBgTheme.iris,
    titanium => AppBgTheme.titanium,
    _ => AppBgTheme.studio,
  };

  static String codeOf(AppBgTheme theme) => switch (theme) {
    AppBgTheme.studio => studio,
    AppBgTheme.plain => plain,
    AppBgTheme.ocean => ocean,
    AppBgTheme.emerald => emerald,
    AppBgTheme.sunset => sunset,
    AppBgTheme.iris => iris,
    AppBgTheme.titanium => titanium,
  };

  static BgThemePalette paletteOf(AppBgTheme theme) => switch (theme) {
    AppBgTheme.studio => _studio,
    AppBgTheme.plain => _plain,
    AppBgTheme.ocean => _ocean,
    AppBgTheme.emerald => _emerald,
    AppBgTheme.sunset => _sunset,
    AppBgTheme.iris => _iris,
    AppBgTheme.titanium => _titanium,
  };

  /// 1. Studio (Default — iPhone iOS 26 Hero Silk): bright porcelain-pearl
  /// studio canvas with velvety 3D liquid-sapphire, glacial cyan & soft
  /// violet-blue silk folds; Space Black + electric sapphire silk in Dark mode.
  static const BgThemePalette _studio = BgThemePalette(
    lightNormalSurface: Color(0xFFEDF1F7),
    lightNormalContainer: Color(0xFFE3E9F3),
    lightNormalContainerHigh: Color(0xFFD9E1EE),
    lightNormalContainerHighest: Color(0xFFCED8E8),
    lightNormalOutlineVariant: Color(0xFFD0DAE8),
    lightNormalInputFill: Color(0xFFF5F8FC),
    darkNormalSurface: Color(0xFF070A12),
    darkNormalCard: Color(0xFF111726),
    darkNormalContainer: Color(0xFF172033),
    darkNormalContainerHigh: Color(0xFF1F2B42),
    darkNormalContainerHighest: Color(0xFF2B3A56),
    darkNormalOutlineVariant: Color(0xFF1E2A40),
    darkNormalInputFill: Color(0xFF141D2E),
    lightWallpaper: [
      Color(0xFFE2ECFC), // luminous iPhone pearl-sky top
      Color(0xFFF3F6FC), // clean porcelain silk studio center
      Color(0xFFDCF0FA), // soft glacial aqua lower-mid
      Color(0xFFE5E6FC), // delicate lavender-pearl base
    ],
    lightOrbs: [
      Color(0xFF2563EB), // iPhone ultramarine silk core
      Color(0xFF06B6D4), // glacial crystal cyan fold
      Color(0xFF6366F1), // soft iris-indigo depth
      Color(0xFF60A5FA), // luminous sky highlight
    ],
    lightOrbOpacity: 0.42,
    lightRibbonTint: Color(0x661D4ED8),
    lightRimTint: Color(0x8460A5FA),
    lightShadowTint: Color(0x20003D99),
    lightCanvasBase: Color(0xFFE6EFFB),
    darkWallpaper: [
      Color(0xFF040710),
      Color(0xFF091226),
      Color(0xFF061624),
      Color(0xFF050814),
    ],
    darkOrbs: [
      Color(0xFF2563EB),
      Color(0xFF06B6D4),
      Color(0xFF4F46E5),
      Color(0xFF0EA5E9),
    ],
    darkOrbOpacity: 0.46,
    darkRibbonTint: Color(0x5238BDF8),
    darkRimTint: Color(0x5260A5FA),
    darkCanvasBase: Color(0xFF070C19),
    swatchLight: [Color(0xFF93C5FD), Color(0xFFF1F5FD), Color(0xFF7DD3FC)],
    swatchDark: [Color(0xFF060B18), Color(0xFF142852), Color(0xFF0A1D33)],
    accentDot: Color(0xFF2563EB),
  );

  /// 2. Plain — Serene Apple Ceramic Mist in Light mode & stealth OLED
  /// Midnight in Dark mode: zero waves or blobs, whisper-soft studio skylight.
  static const BgThemePalette _plain = BgThemePalette(
    isPlain: true,
    lightNormalSurface: Color(0xFFF2F4F7),
    lightNormalContainer: Color(0xFFE8ECF1),
    lightNormalContainerHigh: Color(0xFFDFE4EB),
    lightNormalContainerHighest: Color(0xFFD5DCE5),
    lightNormalOutlineVariant: Color(0xFFD6DCE6),
    lightNormalInputFill: Color(0xFFF8F9FB),
    darkNormalSurface: Color(0xFF090B10),
    darkNormalCard: Color(0xFF13161E),
    darkNormalContainer: Color(0xFF1B1F2A),
    darkNormalContainerHigh: Color(0xFF242936),
    darkNormalContainerHighest: Color(0xFF2F3545),
    darkNormalOutlineVariant: Color(0xFF232836),
    darkNormalInputFill: Color(0xFF161A24),
    lightWallpaper: [
      Color(0xFFE5EBF3),
      Color(0xFFEAEEF5),
      Color(0xFFE7ECF4),
      Color(0xFFE2E8F1),
    ],
    lightOrbs: [
      Color(0xFFCBD5E1),
      Color(0xFFE2E8F0),
      Color(0xFFCBD5E1),
      Color(0xFFE2E8F0),
    ],
    lightOrbOpacity: 0,
    lightRibbonTint: Color(0x00000000),
    lightRimTint: Color(0x74CBD5E1),
    lightShadowTint: Color(0x180B1324),
    lightCanvasBase: Color(0xFFE7ECF4),
    darkWallpaper: [
      Color(0xFF080A0F),
      Color(0xFF0B0E15),
      Color(0xFF090C12),
      Color(0xFF07090E),
    ],
    darkOrbs: [
      Color(0xFF1E293B),
      Color(0xFF1E293B),
      Color(0xFF1E293B),
      Color(0xFF1E293B),
    ],
    darkOrbOpacity: 0,
    darkRibbonTint: Color(0x00000000),
    darkRimTint: Color(0x4A94A3B8),
    darkCanvasBase: Color(0xFF0A0D14),
    swatchLight: [Color(0xFFE3E9F1), Color(0xFFF0F3F8), Color(0xFFE3E9F1)],
    swatchDark: [Color(0xFF0A0D13), Color(0xFF151923), Color(0xFF0A0D13)],
    accentDot: Color(0xFF64748B),
  );

  /// 3. Ocean — iPhone Deep Ultramarine & Seafoam Silk Mesh.
  static const BgThemePalette _ocean = BgThemePalette(
    lightNormalSurface: Color(0xFFE6F0FC),
    lightNormalContainer: Color(0xFFDAE8F9),
    lightNormalContainerHigh: Color(0xFFCEDFF5),
    lightNormalContainerHighest: Color(0xFFC1D5F0),
    lightNormalOutlineVariant: Color(0xFFC7DAF1),
    lightNormalInputFill: Color(0xFFF2F7FE),
    darkNormalSurface: Color(0xFF050B18),
    darkNormalCard: Color(0xFF0E1A30),
    darkNormalContainer: Color(0xFF152540),
    darkNormalContainerHigh: Color(0xFF1D3152),
    darkNormalContainerHighest: Color(0xFF274069),
    darkNormalOutlineVariant: Color(0xFF1B3050),
    darkNormalInputFill: Color(0xFF112039),
    lightWallpaper: [
      Color(0xFFC4DDFB),
      Color(0xFFE8F3FE),
      Color(0xFFC2EEF5),
      Color(0xFFD0DFFA),
    ],
    lightOrbs: [
      Color(0xFF0052D4),
      Color(0xFF00B4D8),
      Color(0xFF1D4ED8),
      Color(0xFF38BDF8),
    ],
    lightOrbOpacity: 0.48,
    lightRibbonTint: Color(0x6E0284C7),
    lightRimTint: Color(0x8C38BDF8),
    lightShadowTint: Color(0x24003D99),
    lightCanvasBase: Color(0xFFD6E9FC),
    darkWallpaper: [
      Color(0xFF030A18),
      Color(0xFF081A38),
      Color(0xFF052032),
      Color(0xFF040D20),
    ],
    darkOrbs: [
      Color(0xFF1D4ED8),
      Color(0xFF06B6D4),
      Color(0xFF0284C7),
      Color(0xFF38BDF8),
    ],
    darkOrbOpacity: 0.50,
    darkRibbonTint: Color(0x580EA5E9),
    darkRimTint: Color(0x5638BDF8),
    darkCanvasBase: Color(0xFF061326),
    swatchLight: [Color(0xFF3B82F6), Color(0xFFE0F2FE), Color(0xFF22D3EE)],
    swatchDark: [Color(0xFF051329), Color(0xFF0E3A6E), Color(0xFF084B5C)],
    accentDot: Color(0xFF0284C7),
  );

  /// 4. Emerald — iPhone Alpine Jade & Luminous Mint Silk.
  static const BgThemePalette _emerald = BgThemePalette(
    lightNormalSurface: Color(0xFFE7F5EF),
    lightNormalContainer: Color(0xFFDAEDE5),
    lightNormalContainerHigh: Color(0xFFCDE5DB),
    lightNormalContainerHighest: Color(0xFFC0DDD1),
    lightNormalOutlineVariant: Color(0xFFC6E0D5),
    lightNormalInputFill: Color(0xFFF2FAF7),
    darkNormalSurface: Color(0xFF05100D),
    darkNormalCard: Color(0xFF0D1E19),
    darkNormalContainer: Color(0xFF132A23),
    darkNormalContainerHigh: Color(0xFF1A372F),
    darkNormalContainerHighest: Color(0xFF23473D),
    darkNormalOutlineVariant: Color(0xFF19352D),
    darkNormalInputFill: Color(0xFF0F241E),
    lightWallpaper: [
      Color(0xFFCEF4E4),
      Color(0xFFEEFBF6),
      Color(0xFFC9EFF2),
      Color(0xFFDCF5EC),
    ],
    lightOrbs: [
      Color(0xFF059669),
      Color(0xFF14B8A6),
      Color(0xFF0EA5E9),
      Color(0xFF34D399),
    ],
    lightOrbOpacity: 0.44,
    lightRibbonTint: Color(0x64059669),
    lightRimTint: Color(0x8834D399),
    lightShadowTint: Color(0x20046C4E),
    lightCanvasBase: Color(0xFFDCF5EB),
    darkWallpaper: [
      Color(0xFF030F0B),
      Color(0xFF07211A),
      Color(0xFF051D24),
      Color(0xFF04120E),
    ],
    darkOrbs: [
      Color(0xFF059669),
      Color(0xFF14B8A6),
      Color(0xFF0891B2),
      Color(0xFF10B981),
    ],
    darkOrbOpacity: 0.48,
    darkRibbonTint: Color(0x5234D399),
    darkRimTint: Color(0x5234D399),
    darkCanvasBase: Color(0xFF061712),
    swatchLight: [Color(0xFF34D399), Color(0xFFECFDF5), Color(0xFF2DD4BF)],
    swatchDark: [Color(0xFF041A13), Color(0xFF0B4635), Color(0xFF0B3B42)],
    accentDot: Color(0xFF059669),
  );

  /// 5. Sunset — iPhone Desert Titanium Peach, Rose-Quartz & Twilight Silk.
  static const BgThemePalette _sunset = BgThemePalette(
    lightNormalSurface: Color(0xFFF9EEE7),
    lightNormalContainer: Color(0xFFF2E2D9),
    lightNormalContainerHigh: Color(0xFFEAD6CB),
    lightNormalContainerHighest: Color(0xFFE1C9BC),
    lightNormalOutlineVariant: Color(0xFFE5D2C7),
    lightNormalInputFill: Color(0xFFFDF7F4),
    darkNormalSurface: Color(0xFF120A0F),
    darkNormalCard: Color(0xFF20131C),
    darkNormalContainer: Color(0xFF2B1A26),
    darkNormalContainerHigh: Color(0xFF382332),
    darkNormalContainerHighest: Color(0xFF472D40),
    darkNormalOutlineVariant: Color(0xFF34202F),
    darkNormalInputFill: Color(0xFF251721),
    lightWallpaper: [
      Color(0xFFFCE2D4),
      Color(0xFFFEF4F0),
      Color(0xFFF4DDF8),
      Color(0xFFFCE2D8),
    ],
    lightOrbs: [
      Color(0xFFF97316),
      Color(0xFFF43F5E),
      Color(0xFFA855F7),
      Color(0xFFFB923C),
    ],
    lightOrbOpacity: 0.42,
    lightRibbonTint: Color(0x62F43F5E),
    lightRimTint: Color(0x88FDA4AF),
    lightShadowTint: Color(0x209A3412),
    lightCanvasBase: Color(0xFFFAEAE2),
    darkWallpaper: [
      Color(0xFF12070E),
      Color(0xFF26111F),
      Color(0xFF1B102A),
      Color(0xFF130912),
    ],
    darkOrbs: [
      Color(0xFFEA580C),
      Color(0xFFE11D48),
      Color(0xFF9333EA),
      Color(0xFFF59E0B),
    ],
    darkOrbOpacity: 0.46,
    darkRibbonTint: Color(0x52FB7185),
    darkRimTint: Color(0x52FDBA74),
    darkCanvasBase: Color(0xFF1B0E17),
    swatchLight: [Color(0xFFFB923C), Color(0xFFFFF1F2), Color(0xFFC084FC)],
    swatchDark: [Color(0xFF240E17), Color(0xFF5C1D2E), Color(0xFF3B1A4A)],
    accentDot: Color(0xFFE11D48),
  );

  /// 6. Iris — iPhone Pro Deep Purple, Orchid & Celestial Indigo Silk.
  static const BgThemePalette _iris = BgThemePalette(
    lightNormalSurface: Color(0xFFEEEBFA),
    lightNormalContainer: Color(0xFFE3DEF6),
    lightNormalContainerHigh: Color(0xFFD7D1F1),
    lightNormalContainerHighest: Color(0xFFCBC3EB),
    lightNormalOutlineVariant: Color(0xFFD1CBEB),
    lightNormalInputFill: Color(0xFFF6F4FD),
    darkNormalSurface: Color(0xFF0A0818),
    darkNormalCard: Color(0xFF15122B),
    darkNormalContainer: Color(0xFF1E1A3B),
    darkNormalContainerHigh: Color(0xFF28234C),
    darkNormalContainerHighest: Color(0xFF342E61),
    darkNormalOutlineVariant: Color(0xFF272248),
    darkNormalInputFill: Color(0xFF191633),
    lightWallpaper: [
      Color(0xFFDDD6FD),
      Color(0xFFF4F2FE),
      Color(0xFFD6E6FE),
      Color(0xFFE6DFFC),
    ],
    lightOrbs: [
      Color(0xFF6366F1),
      Color(0xFF9333EA),
      Color(0xFF2563EB),
      Color(0xFFEC4899),
    ],
    lightOrbOpacity: 0.43,
    lightRibbonTint: Color(0x646366F1),
    lightRimTint: Color(0x88A5B4FC),
    lightShadowTint: Color(0x223730A3),
    lightCanvasBase: Color(0xFFE6E1FC),
    darkWallpaper: [
      Color(0xFF080618),
      Color(0xFF17133C),
      Color(0xFF0E1938),
      Color(0xFF0A071E),
    ],
    darkOrbs: [
      Color(0xFF4F46E5),
      Color(0xFF7C3AED),
      Color(0xFF2563EB),
      Color(0xFFDB2777),
    ],
    darkOrbOpacity: 0.48,
    darkRibbonTint: Color(0x54A5B4FC),
    darkRimTint: Color(0x54A5B4FC),
    darkCanvasBase: Color(0xFF100D26),
    swatchLight: [Color(0xFF818CF8), Color(0xFFF5F3FF), Color(0xFF60A5FA)],
    swatchDark: [Color(0xFF100C2B), Color(0xFF31226E), Color(0xFF1B2B5C)],
    accentDot: Color(0xFF6366F1),
  );

  /// 7. Titanium — iPhone 16 Pro Natural Titanium Brushed Silver & Warm Slate.
  static const BgThemePalette _titanium = BgThemePalette(
    lightNormalSurface: Color(0xFFEDEFF2),
    lightNormalContainer: Color(0xFFE2E5EA),
    lightNormalContainerHigh: Color(0xFFD7DBE2),
    lightNormalContainerHighest: Color(0xFFCCD2DB),
    lightNormalOutlineVariant: Color(0xFFD0D5DE),
    lightNormalInputFill: Color(0xFFF6F7F9),
    darkNormalSurface: Color(0xFF0A0B0E),
    darkNormalCard: Color(0xFF15171C),
    darkNormalContainer: Color(0xFF1E2128),
    darkNormalContainerHigh: Color(0xFF282C35),
    darkNormalContainerHighest: Color(0xFF353A45),
    darkNormalOutlineVariant: Color(0xFF262A33),
    darkNormalInputFill: Color(0xFF191C22),
    lightWallpaper: [
      Color(0xFFDCE1E8),
      Color(0xFFF2F4F7),
      Color(0xFFDCE3EE),
      Color(0xFFE7EBF1),
    ],
    lightOrbs: [
      Color(0xFF64748B),
      Color(0xFF94A3B8),
      Color(0xFF475569),
      Color(0xFF60A5FA),
    ],
    lightOrbOpacity: 0.36,
    lightRibbonTint: Color(0x52475569),
    lightRimTint: Color(0x84CBD5E1),
    lightShadowTint: Color(0x200F172A),
    lightCanvasBase: Color(0xFFE6EAF0),
    darkWallpaper: [
      Color(0xFF07080B),
      Color(0xFF141820),
      Color(0xFF101319),
      Color(0xFF080A0E),
    ],
    darkOrbs: [
      Color(0xFF64748B),
      Color(0xFF94A3B8),
      Color(0xFF334155),
      Color(0xFF3B82F6),
    ],
    darkOrbOpacity: 0.42,
    darkRibbonTint: Color(0x4694A3B8),
    darkRimTint: Color(0x4ECBD5E1),
    darkCanvasBase: Color(0xFF101217),
    swatchLight: [Color(0xFF94A3B8), Color(0xFFF1F5F9), Color(0xFFCBD5E1)],
    swatchDark: [Color(0xFF0D0F14), Color(0xFF252A34), Color(0xFF171A21)],
    accentDot: Color(0xFF475569),
  );
}

/// Color specification for one [AppBgTheme] across Normal & Liquid Glass modes
/// and Light & Dark appearances.
@immutable
class BgThemePalette {
  const BgThemePalette({
    required this.lightNormalSurface,
    required this.lightNormalContainer,
    required this.lightNormalContainerHigh,
    required this.lightNormalContainerHighest,
    required this.lightNormalOutlineVariant,
    required this.lightNormalInputFill,
    required this.darkNormalSurface,
    required this.darkNormalCard,
    required this.darkNormalContainer,
    required this.darkNormalContainerHigh,
    required this.darkNormalContainerHighest,
    required this.darkNormalOutlineVariant,
    required this.darkNormalInputFill,
    required this.lightWallpaper,
    required this.lightOrbs,
    required this.lightOrbOpacity,
    required this.lightRibbonTint,
    required this.lightRimTint,
    required this.lightShadowTint,
    required this.lightCanvasBase,
    required this.darkWallpaper,
    required this.darkOrbs,
    required this.darkOrbOpacity,
    required this.darkRibbonTint,
    required this.darkRimTint,
    required this.darkCanvasBase,
    required this.swatchLight,
    required this.swatchDark,
    required this.accentDot,
    this.isPlain = false,
  });

  /// When `true`, renders a serene distraction-free plain studio tone without
  /// silk folds or colour blobs — ideal for pure minimalist Liquid Glass.
  final bool isPlain;

  final Color lightNormalSurface;
  final Color lightNormalContainer;
  final Color lightNormalContainerHigh;
  final Color lightNormalContainerHighest;
  final Color lightNormalOutlineVariant;
  final Color lightNormalInputFill;

  final Color darkNormalSurface;
  final Color darkNormalCard;
  final Color darkNormalContainer;
  final Color darkNormalContainerHigh;
  final Color darkNormalContainerHighest;
  final Color darkNormalOutlineVariant;
  final Color darkNormalInputFill;

  final List<Color> lightWallpaper;
  final List<Color> lightOrbs;
  final double lightOrbOpacity;
  final Color lightRibbonTint;
  final Color lightRimTint;
  final Color lightShadowTint;
  final Color lightCanvasBase;

  final List<Color> darkWallpaper;
  final List<Color> darkOrbs;
  final double darkOrbOpacity;
  final Color darkRibbonTint;
  final Color darkRimTint;
  final Color darkCanvasBase;

  final List<Color> swatchLight;
  final List<Color> swatchDark;
  final Color accentDot;
}

/// Theme extension carrying the active [AppBgTheme] down to core widgets
/// without coupling `lib/core/` to `lib/app/` or `lib/features/`.
@immutable
class AppBgThemeExt extends ThemeExtension<AppBgThemeExt> {
  const AppBgThemeExt(this.theme);

  final AppBgTheme theme;

  BgThemePalette get palette => AppBgThemes.paletteOf(theme);

  @override
  AppBgThemeExt copyWith({AppBgTheme? theme}) =>
      AppBgThemeExt(theme ?? this.theme);

  @override
  AppBgThemeExt lerp(AppBgThemeExt? other, double t) {
    if (other == null) return this;
    return t < 0.5 ? this : other;
  }
}

extension AppBgThemeX on BuildContext {
  /// Active background theme preset.
  AppBgTheme get bgTheme =>
      Theme.of(this).extension<AppBgThemeExt>()?.theme ?? AppBgTheme.studio;

  /// Resolved optical palette for the active background theme preset.
  BgThemePalette get bgPalette => AppBgThemes.paletteOf(bgTheme);
}
