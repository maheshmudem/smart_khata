import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_khata/core/theme/app_bg_theme.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';

/// Paints a velvety Apple iPhone silk-mesh wallpaper behind Liquid Glass
/// surfaces using **pure analytical multi-stop radial shaders** (zero
/// `MaskFilter.blur` passes — eliminating mobile Vulkan blur-tile/banding
/// artifacts while caching once inside [RepaintBoundary] for 120fps scrolling).
class LiquidGlassBackdrop extends StatelessWidget {
  const LiquidGlassBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final bgTheme = context.bgTheme;
    final palette = AppBgThemes.paletteOf(bgTheme);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedSwitcher(
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: RepaintBoundary(
        key: ValueKey((bgTheme, isLight)),
        child: CustomPaint(
          painter: _LiquidWallpaperPainter(
            palette: palette,
            isLight: isLight,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _LiquidWallpaperPainter extends CustomPainter {
  const _LiquidWallpaperPainter({
    required this.palette,
    required this.isLight,
  });

  final BgThemePalette palette;
  final bool isLight;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shortest = size.shortestSide;

    // 1. Luminous studio atmospheric base gradient.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isLight ? palette.lightWallpaper : palette.darkWallpaper,
          stops: const [0, 0.35, 0.72, 1],
        ).createShader(rect),
    );

    // Pure analytical feathered elliptical silk field (zero MaskFilter.blur,
    // zero pixelation or Vulkan tiling artifacts on any mobile GPU).
    void drawSilkField({
      required Offset center,
      required double rx,
      required double ry,
      required double angle,
      required Color color,
      required double opacity,
    }) {
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(angle);
      final oval = Rect.fromCenter(
        center: Offset.zero,
        width: rx * 2,
        height: ry * 2,
      );
      canvas
        ..drawOval(
          oval,
          Paint()
            ..shader = RadialGradient(
              colors: [
                color.withValues(alpha: opacity),
                color.withValues(alpha: opacity * 0.62),
                color.withValues(alpha: opacity * 0.22),
                color.withValues(alpha: 0),
              ],
              stops: const [0, 0.36, 0.68, 1],
            ).createShader(oval),
        )
        ..restore();
    }

    // Plain mode: ultra-clean Apple Ceramic / OLED Matte studio surface with
    // only a whisper-soft overhead studio dome glow — zero colour blobs.
    if (palette.isPlain) {
      drawSilkField(
        center: Offset(size.width * 0.50, size.height * 0.14),
        rx: size.width * 0.78,
        ry: size.height * 0.30,
        angle: 0,
        color: Colors.white,
        opacity: isLight ? 0.44 : 0.05,
      );
      return;
    }

    final orbs = isLight ? palette.lightOrbs : palette.darkOrbs;
    final baseOp = isLight ? palette.lightOrbOpacity : palette.darkOrbOpacity;

    // 2. Sculpted iPhone Pro multi-pole organic silk light pools.
    drawSilkField(
      center: Offset(size.width * 0.08, size.height * 0.06),
      rx: shortest * 0.80,
      ry: shortest * 0.56,
      angle: -0.34,
      color: orbs[0],
      opacity: baseOp * 0.90,
    );
    drawSilkField(
      center: Offset(size.width * 0.96, size.height * 0.22),
      rx: shortest * 0.70,
      ry: shortest * 0.84,
      angle: 0.40,
      color: orbs[1],
      opacity: baseOp * 0.85,
    );
    // Elongated diagonal silk-fold highlight sweeping smoothly across center.
    drawSilkField(
      center: Offset(size.width * 0.46, size.height * 0.36),
      rx: shortest * 0.96,
      ry: shortest * 0.32,
      angle: -0.26,
      color: isLight ? Colors.white : orbs[1],
      opacity: isLight ? 0.64 : baseOp * 0.48,
    );
    drawSilkField(
      center: Offset(size.width * 0.04, size.height * 0.58),
      rx: shortest * 0.64,
      ry: shortest * 0.72,
      angle: 0.24,
      color: orbs[3],
      opacity: baseOp * 0.68,
    );
    // Lower-right & lower-left pools anchor the floating Split Glass Dock.
    drawSilkField(
      center: Offset(size.width * 0.88, size.height * 0.86),
      rx: shortest * 0.86,
      ry: shortest * 0.64,
      angle: -0.30,
      color: orbs[2],
      opacity: baseOp * 0.94,
    );
    drawSilkField(
      center: Offset(size.width * 0.16, size.height * 0.93),
      rx: shortest * 0.68,
      ry: shortest * 0.50,
      angle: 0.22,
      color: orbs[1],
      opacity: baseOp * 0.78,
    );
  }

  @override
  bool shouldRepaint(covariant _LiquidWallpaperPainter old) =>
      old.isLight != isLight || old.palette != palette;
}

/// Marks a subtree as already having a full-screen [LiquidGlassBackdrop]
/// painted by an ancestor shell (e.g. `AppShell`), so nested [AppScaffold]
/// pages avoid painting redundant duplicate full-screen wallpapers.
class LiquidGlassBackdropScope extends InheritedWidget {
  const LiquidGlassBackdropScope({required super.child, super.key});

  static bool hasAncestorBackdrop(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LiquidGlassBackdropScope>() !=
      null;

  @override
  bool updateShouldNotify(LiquidGlassBackdropScope oldWidget) => false;
}

/// Drop-in page scaffold that renders a crisp solid page in **Normal** mode
/// and paints the cached [LiquidGlassBackdrop] beneath a transparent scaffold
/// in **Liquid Glass** mode (reusing an ancestor shell backdrop when present
/// so tabs never double-paint full-screen wallpapers).
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.extendBody = false,
    super.key,
  });

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final bool extendBody;

  @override
  Widget build(BuildContext context) {
    final isGlass = context.isLiquidGlass;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final overlayStyle =
        (isLight ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
            .copyWith(statusBarColor: Colors.transparent);

    final scaffold = Scaffold(
      backgroundColor: isGlass ? Colors.transparent : null,
      extendBody: extendBody,
      appBar: appBar,
      body: body,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
    );
    final needsOwnBackdrop =
        isGlass && !LiquidGlassBackdropScope.hasAncestorBackdrop(context);
    final wrapped = needsOwnBackdrop
        ? Stack(
            fit: StackFit.expand,
            children: [
              const Positioned.fill(child: LiquidGlassBackdrop()),
              scaffold,
            ],
          )
        : scaffold;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: wrapped,
    );
  }
}

/// Apple iOS 26 optical Liquid Glass surface engineered for locked 60–120fps:
/// - **Scrolling content cards (`blur: false`, default):** Crystal-clear
///   translucent directional fill + curved top skylight dome + bottom caustic
///   bounce + dual-layer chromatic bevel rim over the already-silky wallpaper.
///   Zero offscreen `BackdropFilter` overhead, zero scroll lag, zero Vulkan
///   pixel clipping artifacts!
/// - **Floating chrome overlays (`blur: true`, e.g. `SmartNavBar` dock):**
///   Adds real-time Impeller Gaussian [BackdropFilter] (`sigma: 18`) so
///   scrolling cards and text visibly refract behind the floating capsule.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    required this.child,
    this.borderRadius = AppRadius.card,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.blur = false,
    this.blurSigma = 18,
    this.chrome = false,
    this.tintColor,
    this.borderColor,
    this.elevated = true,
    this.onTap,
    super.key,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final bool blur;
  final double blurSigma;
  final bool chrome;
  final Color? tintColor;
  final Color? borderColor;
  final bool elevated;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final palette = context.bgPalette;
    final fillStops = chrome
        ? (isLight
              ? AppGlassColors.lightChromeFill
              : AppGlassColors.darkChromeFill)
        : (isLight ? AppGlassColors.lightFill : AppGlassColors.darkFill);

    final shadows = elevated
        ? (isLight
              ? [
                  BoxShadow(
                    color: palette.lightShadowTint.withValues(alpha: 0.08),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ]
              : AppShadows.glassDark)
        : null;

    final rimColors = borderColor == null
        ? (isLight
              ? AppGlassColors.lightRimFor(palette.lightRimTint)
              : AppGlassColors.darkRimFor(palette.darkRimTint))
        : [
            borderColor!.withValues(alpha: isLight ? 0.92 : 0.78),
            borderColor!.withValues(alpha: 0.28),
            borderColor!.withValues(alpha: 0.20),
            borderColor!.withValues(alpha: 0.38),
            borderColor!.withValues(alpha: isLight ? 0.78 : 0.62),
          ];

    Widget lens = CustomPaint(
      painter: _LiquidGlassInnerGlowPainter(
        isLight: isLight,
        chrome: chrome,
      ),
      foregroundPainter: _LiquidGlassRimPainter(
        borderRadius: borderRadius,
        rimColors: rimColors,
        strokeWidth: chrome ? 1.6 : 1.45,
        isLight: isLight,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: tintColor == null
                ? fillStops
                : [
                    Color.alphaBlend(
                      tintColor!.withValues(alpha: isLight ? 0.16 : 0.24),
                      fillStops.first,
                    ),
                    Color.alphaBlend(
                      tintColor!.withValues(alpha: isLight ? 0.08 : 0.14),
                      fillStops[1],
                    ),
                    Color.alphaBlend(
                      tintColor!.withValues(alpha: isLight ? 0.12 : 0.18),
                      fillStops.last,
                    ),
                  ],
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: borderRadius,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );

    if (blur) {
      lens = ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: blurSigma,
            sigmaY: blurSigma,
            tileMode: TileMode.clamp,
          ),
          child: lens,
        ),
      );
    } else {
      lens = ClipRRect(borderRadius: borderRadius, child: lens);
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: shadows,
      ),
      child: lens,
    );
  }
}

/// Paints the convex curved top skylight dome and bottom caustic bounce
/// *behind* card content so every text row stays at full razor-sharp contrast.
class _LiquidGlassInnerGlowPainter extends CustomPainter {
  const _LiquidGlassInnerGlowPainter({
    required this.isLight,
    required this.chrome,
  });

  final bool isLight;
  final bool chrome;

  @override
  void paint(Canvas canvas, Size size) {
    // Outer ClipRRect in GlassSurface already clips cleanly in one GPU pass,
    // avoiding nested anti-aliased clip fringing on high-DPI mobile screens.
    canvas
      ..drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height * (chrome ? 0.44 : 0.30)),
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(
                    alpha: isLight ? (chrome ? 0.64 : 0.56) : 0.17,
                  ),
                  Colors.white.withValues(alpha: 0),
                ],
              ).createShader(
                Rect.fromLTWH(
                  0,
                  0,
                  size.width,
                  size.height * (chrome ? 0.44 : 0.30),
                ),
              ),
      )
      ..drawRect(
        Rect.fromLTWH(0, size.height * 0.74, size.width, size.height * 0.26),
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  (isLight ? Colors.white : const Color(0xFF93C5FD)).withValues(
                    alpha: isLight ? 0.42 : 0.13,
                  ),
                  Colors.transparent,
                ],
              ).createShader(
                Rect.fromLTWH(
                  0,
                  size.height * 0.74,
                  size.width,
                  size.height * 0.26,
                ),
              ),
      );
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassInnerGlowPainter old) =>
      old.isLight != isLight || old.chrome != chrome;
}

/// Paints the dual-layer carved-crystal specular rim around the glass edge:
/// an outer chromatic specular bevel + a soft inner depth groove.
class _LiquidGlassRimPainter extends CustomPainter {
  const _LiquidGlassRimPainter({
    required this.borderRadius,
    required this.rimColors,
    required this.strokeWidth,
    required this.isLight,
  });

  final BorderRadius borderRadius;
  final List<Color> rimColors;
  final double strokeWidth;
  final bool isLight;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Primary 5-stop chromatic carved-crystal specular bevel.
    final rimRRect = borderRadius.toRRect(rect.deflate(strokeWidth / 2));
    canvas.drawRRect(
      rimRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, 0.26, 0.50, 0.74, 1],
          colors: rimColors,
        ).createShader(rect),
    );

    // 2. Inner recessed optical catch-light hairline (adds real glass depth).
    if (size.shortestSide >= 28) {
      canvas.drawRRect(
        borderRadius.toRRect(rect.deflate(strokeWidth + 0.9)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: isLight ? 0.62 : 0.18),
              Colors.transparent,
              Colors.white.withValues(alpha: isLight ? 0.30 : 0.10),
            ],
          ).createShader(rect),
      );
    }

    // 3. Crisp outer edge hairline so crystal glass separates cleanly over
    // bright pearl highlights in Light mode.
    if (isLight) {
      canvas.drawRRect(
        borderRadius.toRRect(rect.deflate(0.35)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..color = const Color(0x1E0B1324),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassRimPainter old) =>
      old.borderRadius != borderRadius ||
      old.strokeWidth != strokeWidth ||
      old.isLight != isLight ||
      old.rimColors != rimColors;
}

/// One segment entry inside a [SlidingGlassSwitch].
@immutable
class SlidingGlassOption<T> {
  const SlidingGlassOption({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

/// iOS 26 spring-gliding segmented pill switch used in the Theme Studio,
/// Parties switcher, Cash Book, and Reports.
class SlidingGlassSwitch<T> extends StatelessWidget {
  const SlidingGlassSwitch({
    required this.options,
    required this.selected,
    required this.onChanged,
    this.height = 38,
    this.compact = false,
    super.key,
  });

  final List<SlidingGlassOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isGlass = context.isLiquidGlass;
    final isLight = theme.brightness == Brightness.light;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final selectedIdx = options
        .indexWhere((o) => o.value == selected)
        .clamp(0, options.length - 1);

    const trackPadding = 3.0;
    final radius = BorderRadius.circular(height / 2);
    final thumbRadius = BorderRadius.circular((height - trackPadding * 2) / 2);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isGlass
            ? (isLight
                  ? const Color(0x160B1324)
                  : Colors.white.withValues(alpha: 0.08))
            : scheme.surfaceContainerHigh,
        borderRadius: radius,
        border: Border.all(
          color: isGlass
              ? (isLight
                    ? Colors.white.withValues(alpha: 0.80)
                    : Colors.white.withValues(alpha: 0.16))
              : scheme.outlineVariant,
        ),
      ),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.all(trackPadding),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final segWidth = constraints.maxWidth / options.length;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: reducedMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    left: selectedIdx * segWidth,
                    top: 0,
                    bottom: 0,
                    width: segWidth,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: thumbRadius,
                        gradient: isGlass
                            ? LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: isLight
                                    ? const [
                                        Color(0xEEFFFFFF),
                                        Color(0xA8F2F8FF),
                                        Color(0xDCFFFFFF),
                                      ]
                                    : const [
                                        Color(0x3CFFFFFF),
                                        Color(0x2060A5FA),
                                      ],
                              )
                            : null,
                        color: isGlass ? null : scheme.surfaceContainerLowest,
                        border: Border.all(
                          color: isGlass
                              ? Colors.white.withValues(
                                  alpha: isLight ? 0.98 : 0.36,
                                )
                              : scheme.outlineVariant.withValues(alpha: 0.75),
                          width: isGlass ? 1.2 : 0.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isLight
                                ? const Color(0x1A003D99)
                                : const Color(0x40000000),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (final option in options)
                        Expanded(
                          child: _SlidingOptionCell<T>(
                            option: option,
                            selected: option.value == selected,
                            compact: compact,
                            onTap: () {
                              if (option.value != selected) {
                                AppHaptics.selection();
                                onChanged(option.value);
                              }
                            },
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SlidingOptionCell<T> extends StatelessWidget {
  const _SlidingOptionCell({
    required this.option,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final SlidingGlassOption<T> option;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? scheme.primary : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: option.label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? AppSpacing.xs : AppSpacing.sm,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (option.icon != null) ...[
                      Icon(option.icon, size: compact ? 13.5 : 14.5, color: fg),
                      const SizedBox(width: 5),
                    ],
                    Text(
                      option.label,
                      maxLines: 1,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: fg,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact floating Liquid Glass capsule/circle control for top bar pills
/// (date pill, privacy eye button, sort button, quick chips) in iOS 26 style.
class GlassPill extends StatelessWidget {
  const GlassPill({
    required this.child,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm + 4,
      vertical: AppSpacing.xs + 2,
    ),
    this.onTap,
    this.tintColor,
    this.borderRadius,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? tintColor;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = borderRadius ?? BorderRadius.circular(AppRadius.pill);

    if (context.isLiquidGlass) {
      return GlassSurface(
        borderRadius: radius,
        padding: padding,
        chrome: true,
        tintColor: tintColor,
        onTap: onTap,
        child: child,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tintColor ?? scheme.surfaceContainerLowest,
        borderRadius: radius,
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: theme.brightness == Brightness.light
            ? AppShadows.card
            : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Luminous squircle icon medallion used uniformly for quick actions,
/// navigation tiles, expense categories, and settings rows.
class IconMedallion extends StatelessWidget {
  const IconMedallion({
    required this.icon,
    required this.tint,
    this.size = 34,
    this.iconSize,
    this.filled = false,
    this.borderRadius,
    super.key,
  });

  final IconData icon;
  final Color tint;
  final double size;
  final double? iconSize;
  final bool filled;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final isGlass = context.isLiquidGlass;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final radius = borderRadius ?? BorderRadius.circular(size * 0.32);
    final resolvedIconSize = iconSize ?? (size * 0.50);

    if (filled) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(tint, Colors.white, isGlass ? 0.20 : 0.06)!,
              tint,
              Color.lerp(tint, Colors.black, 0.16)!,
            ],
          ),
          borderRadius: radius,
          border: isGlass
              ? Border.all(
                  color: Colors.white.withValues(alpha: 0.72),
                  width: 1.2,
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: tint.withValues(alpha: isGlass ? 0.36 : 0.22),
              blurRadius: isGlass ? 12 : 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, size: resolvedIconSize, color: Colors.white),
      );
    }

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: isGlass
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: isLight ? 0.68 : 0.22),
                  tint.withValues(alpha: isLight ? 0.16 : 0.24),
                ],
              )
            : null,
        color: isGlass ? null : tint.withValues(alpha: isLight ? 0.11 : 0.18),
        borderRadius: radius,
        border: Border.all(
          color: isGlass
              ? Colors.white.withValues(alpha: isLight ? 0.94 : 0.30)
              : tint.withValues(alpha: isLight ? 0.18 : 0.26),
          width: isGlass ? 1.2 : 1,
        ),
        boxShadow: isGlass && isLight
            ? [
                BoxShadow(
                  color: tint.withValues(alpha: 0.14),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Icon(icon, size: resolvedIconSize, color: tint),
    );
  }
}

/// Seamless full-bleed Apple iOS 26 Liquid Glass modal bottom sheet container
/// with hardware-sweet-spot Gaussian [BackdropFilter] (`sigma: 20`), curved
/// white top specular rim, and an integrated Apple drag handle pill.
class GlassSheetFrame extends StatelessWidget {
  const GlassSheetFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!context.isLiquidGlass) return child;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final palette = context.bgPalette;

    return ClipRRect(
      borderRadius: AppRadius.sheet,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 20,
          sigmaY: 20,
          tileMode: TileMode.clamp,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: AppRadius.sheet,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isLight
                  ? [
                      Colors.white.withValues(alpha: 0.82),
                      palette.lightCanvasBase.withValues(alpha: 0.78),
                      Colors.white.withValues(alpha: 0.84),
                    ]
                  : [
                      palette.darkNormalCard.withValues(alpha: 0.88),
                      palette.darkCanvasBase.withValues(alpha: 0.90),
                    ],
            ),
            border: Border(
              top: BorderSide(
                color: Colors.white.withValues(alpha: isLight ? 0.96 : 0.32),
                width: 1.5,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 8),
                child: Container(
                  width: 38,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: isLight
                        ? const Color(0x400B1324)
                        : Colors.white.withValues(alpha: 0.38),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom padding clearance for scrolling lists living inside `AppShell`.
double shellBottomPadding(BuildContext context) => AppSpacing.dockClearance;
