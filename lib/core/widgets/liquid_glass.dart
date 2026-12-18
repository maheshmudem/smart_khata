import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';

/// Paints a dimensional Apple iOS 26-inspired ocean crystal wallpaper mesh
/// behind Liquid Glass surfaces so translucent glass lenses visibly refract
/// vivid light, depth, and colour.
///
/// Wrapped in [RepaintBoundary] so the GPU caches the backdrop texture once
/// and never re-rasterizes it while lists scroll at 60–120fps.
class LiquidGlassBackdrop extends StatelessWidget {
  const LiquidGlassBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    return RepaintBoundary(
      child: CustomPaint(
        painter: _LiquidWallpaperPainter(isLight: isLight),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _LiquidWallpaperPainter extends CustomPainter {
  const _LiquidWallpaperPainter({required this.isLight});

  final bool isLight;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // 1. Dimensional multi-stop sky/ocean wallpaper wash.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isLight
              ? AppGlassColors.lightWallpaper
              : AppGlassColors.darkWallpaper,
          stops: const [0, 0.36, 0.72, 1],
        ).createShader(rect),
    );

    void drawOrb({
      required Offset center,
      required double radius,
      required Color color,
      required double opacity,
    }) {
      final orbRect = Rect.fromCircle(center: center, radius: radius);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: opacity),
            color.withValues(alpha: opacity * 0.45),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.48, 1],
        ).createShader(orbRect);
      canvas.drawCircle(center, radius, paint);
    }

    final shortest = size.shortestSide;
    // 2. Sculpted organic iOS 26 luminous colour pools that refract through glass.
    // Upper-left vivid Ocean Sapphire sphere.
    drawOrb(
      center: Offset(size.width * 0.08, size.height * 0.09),
      radius: shortest * 0.85,
      color: isLight
          ? AppGlassColors.lightOrbSapphire
          : AppGlassColors.darkOrbSapphire,
      opacity: isLight ? 0.42 : 0.62,
    );
    // Upper-right luminous Cyan crystal pool.
    drawOrb(
      center: Offset(size.width * 0.94, size.height * 0.28),
      radius: shortest * 0.76,
      color: isLight ? AppGlassColors.lightOrbCyan : AppGlassColors.darkOrbCyan,
      opacity: isLight ? 0.36 : 0.48,
    );
    // Center-left Emerald Mint ribbon glow.
    drawOrb(
      center: Offset(size.width * 0.14, size.height * 0.56),
      radius: shortest * 0.70,
      color: isLight ? AppGlassColors.lightOrbMint : AppGlassColors.darkOrbMint,
      opacity: isLight ? 0.28 : 0.36,
    );
    // Lower-right Electric Iris depth pool (sits behind the floating dock).
    drawOrb(
      center: Offset(size.width * 0.82, size.height * 0.86),
      radius: shortest * 0.86,
      color: isLight ? AppGlassColors.lightOrbIris : AppGlassColors.darkOrbIris,
      opacity: isLight ? 0.34 : 0.54,
    );
    // Lower-left Sapphire pool anchoring the left side of the dock.
    drawOrb(
      center: Offset(size.width * 0.15, size.height * 0.92),
      radius: shortest * 0.68,
      color: isLight
          ? AppGlassColors.lightOrbCyan
          : AppGlassColors.darkOrbSapphire,
      opacity: isLight ? 0.30 : 0.42,
    );

    // 3. Soft diagonal liquid light ribbon sweeping behind the glass cards.
    final ribbon = Path()
      ..moveTo(0, size.height * 0.36)
      ..cubicTo(
        size.width * 0.30,
        size.height * 0.22,
        size.width * 0.68,
        size.height * 0.52,
        size.width,
        size.height * 0.34,
      )
      ..lineTo(size.width, size.height * 0.58)
      ..cubicTo(
        size.width * 0.66,
        size.height * 0.72,
        size.width * 0.32,
        size.height * 0.44,
        0,
        size.height * 0.60,
      )
      ..close();
    canvas.drawPath(
      ribbon,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isLight
              ? [
                  Colors.white.withValues(alpha: 0.45),
                  AppGlassColors.lightOrbCyan.withValues(alpha: 0.16),
                  Colors.white.withValues(alpha: 0.28),
                ]
              : [
                  AppGlassColors.darkOrbSapphire.withValues(alpha: 0.22),
                  AppGlassColors.darkOrbCyan.withValues(alpha: 0.18),
                  AppGlassColors.darkOrbIris.withValues(alpha: 0.12),
                ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _LiquidWallpaperPainter old) =>
      old.isLight != isLight;
}

/// Drop-in page scaffold that renders a crisp solid page in **Normal** mode
/// and paints the cached [LiquidGlassBackdrop] beneath a transparent scaffold
/// in **Liquid Glass** mode (eliminating route-transition bleed-through while
/// keeping isolated widget tests faithful).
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
    final wrapped = isGlass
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

/// True Apple iOS 26 optical Liquid Glass surface:
/// 1. Real-time [BackdropFilter] Gaussian refraction (Impeller-accelerated)
/// 2. Crystal-clear translucent directional glass fill
/// 3. Inner curved top skylight reflection + bottom caustic edge glow
/// 4. 5-stop carved bevel specular rim highlight (bright opposite corners)
///
/// Wrapped in [RepaintBoundary] + tight [ClipRRect] to sustain 60–120fps.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    required this.child,
    this.borderRadius = AppRadius.card,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.blur = true,
    this.blurSigma = 22,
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
    final fillStops = chrome
        ? (isLight
              ? AppGlassColors.lightChromeFill
              : AppGlassColors.darkChromeFill)
        : (isLight ? AppGlassColors.lightFill : AppGlassColors.darkFill);

    final shadows = elevated
        ? (isLight ? AppShadows.glassLight : AppShadows.glassDark)
        : null;

    final rimColors = borderColor == null
        ? (isLight ? AppGlassColors.lightRim : AppGlassColors.darkRim)
        : [
            borderColor!.withValues(alpha: isLight ? 0.90 : 0.78),
            borderColor!.withValues(alpha: 0.25),
            borderColor!.withValues(alpha: 0.18),
            borderColor!.withValues(alpha: 0.35),
            borderColor!.withValues(alpha: isLight ? 0.75 : 0.60),
          ];

    Widget lens = CustomPaint(
      painter: _LiquidGlassInnerGlowPainter(
        borderRadius: borderRadius,
        isLight: isLight,
      ),
      foregroundPainter: _LiquidGlassRimPainter(
        borderRadius: borderRadius,
        rimColors: rimColors,
        strokeWidth: AppBorders.specular,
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
                      tintColor!.withValues(alpha: isLight ? 0.16 : 0.26),
                      fillStops.first,
                    ),
                    Color.alphaBlend(
                      tintColor!.withValues(alpha: isLight ? 0.08 : 0.14),
                      fillStops[1],
                    ),
                    Color.alphaBlend(
                      tintColor!.withValues(alpha: isLight ? 0.12 : 0.20),
                      fillStops.last,
                    ),
                  ],
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: borderRadius,
          clipBehavior: Clip.antiAlias,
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
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: lens,
        ),
      );
    } else {
      lens = ClipRRect(borderRadius: borderRadius, child: lens);
    }

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: shadows,
        ),
        child: lens,
      ),
    );
  }
}

/// Paints the curved top skylight sheen and bottom caustic glow *behind* card
/// content so every text row stays at full razor-sharp contrast.
class _LiquidGlassInnerGlowPainter extends CustomPainter {
  const _LiquidGlassInnerGlowPainter({
    required this.borderRadius,
    required this.isLight,
  });

  final BorderRadius borderRadius;
  final bool isLight;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outerRRect = borderRadius.toRRect(rect);

    canvas
      ..save()
      ..clipRRect(outerRRect)
      ..drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height * 0.36),
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: isLight ? 0.56 : 0.16),
                  Colors.white.withValues(alpha: 0),
                ],
              ).createShader(
                Rect.fromLTWH(0, 0, size.width, size.height * 0.36),
              ),
      )
      ..drawRect(
        Rect.fromLTWH(0, size.height * 0.78, size.width, size.height * 0.22),
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  (isLight ? Colors.white : const Color(0xFF93C5FD)).withValues(
                    alpha: isLight ? 0.34 : 0.12,
                  ),
                  Colors.transparent,
                ],
              ).createShader(
                Rect.fromLTWH(
                  0,
                  size.height * 0.78,
                  size.width,
                  size.height * 0.22,
                ),
              ),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassInnerGlowPainter old) =>
      old.borderRadius != borderRadius || old.isLight != isLight;
}

/// Paints the 5-stop carved bevel outer specular rim around the glass edge.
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

    // 1. Primary 5-stop carved bevel specular rim.
    final rimRRect = borderRadius.toRRect(rect.deflate(strokeWidth / 2));
    canvas.drawRRect(
      rimRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, 0.28, 0.50, 0.74, 1],
          colors: rimColors,
        ).createShader(rect),
    );

    // 2. Whisper-thin outer edge contrast hairline (keeps light glass crisp).
    if (isLight) {
      canvas.drawRRect(
        borderRadius.toRRect(rect.deflate(0.4)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..color = const Color(0x1C003B99),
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

/// Compact floating Liquid Glass capsule/circle control for top bar pills
/// (date pill, privacy eye button, quick chips) in iOS 26 style.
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
        blurSigma: 20,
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
    this.size = 38,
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
              Color.lerp(tint, Colors.white, isGlass ? 0.18 : 0.04)!,
              tint,
              Color.lerp(tint, Colors.black, 0.18)!,
            ],
          ),
          borderRadius: radius,
          border: isGlass
              ? Border.all(
                  color: Colors.white.withValues(alpha: 0.65),
                  width: 1.2,
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: tint.withValues(alpha: isGlass ? 0.40 : 0.22),
              blurRadius: isGlass ? 14 : 6,
              offset: const Offset(0, 4),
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
                  Colors.white.withValues(alpha: isLight ? 0.62 : 0.22),
                  tint.withValues(alpha: isLight ? 0.16 : 0.24),
                ],
              )
            : null,
        color: isGlass ? null : tint.withValues(alpha: isLight ? 0.11 : 0.18),
        borderRadius: radius,
        border: Border.all(
          color: isGlass
              ? Colors.white.withValues(alpha: isLight ? 0.90 : 0.30)
              : tint.withValues(alpha: isLight ? 0.18 : 0.26),
          width: isGlass ? 1.2 : 1,
        ),
        boxShadow: isGlass && isLight
            ? [
                BoxShadow(
                  color: tint.withValues(alpha: 0.18),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Icon(icon, size: resolvedIconSize, color: tint),
    );
  }
}

/// Optional frosted blur wrapper for modal bottom sheets in Liquid Glass mode.
class GlassSheetFrame extends StatelessWidget {
  const GlassSheetFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!context.isLiquidGlass) return child;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: child,
      ),
    );
  }
}

/// Bottom padding clearance for scrolling lists living inside `AppShell`.
double shellBottomPadding(BuildContext context) =>
    context.isLiquidGlass ? AppSpacing.dockClearance : AppSpacing.xxl;
