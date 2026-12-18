import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';

/// Signature bound Khata ledger cover card.
///
/// - In **Normal** mode: deep tactile Ocean Sapphire book cover with stitched
///   left binding spine.
/// - In **Liquid Glass** mode: luminous **Translucent Sapphire Crystal Lens**
///   with live [BackdropFilter] refraction, curved top-left liquid glass dome
///   highlight, 5-stop specular bevel rim, and glowing silver spine stitches.
class KhataBookCard extends StatelessWidget {
  const KhataBookCard({
    required this.child,
    this.gradient = AppGradients.customers,
    this.spineColor = AppColors.brandSapphire,
    this.stitchColor = const Color(0x99E0F2FE),
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.lg + 6,
      AppSpacing.md,
      AppSpacing.md,
      AppSpacing.md,
    ),
    this.onTap,
    super.key,
  });

  final Widget child;
  final Gradient gradient;
  final Color spineColor;
  final Color stitchColor;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  Gradient _glassified(Gradient base) {
    if (base is LinearGradient) {
      return LinearGradient(
        begin: base.begin,
        end: base.end,
        colors: [
          for (final c in base.colors) c.withValues(alpha: 0.78),
        ],
      );
    }
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final isGlass = context.isLiquidGlass;
    final activeGradient = isGlass ? _glassified(gradient) : gradient;

    Widget inner = CustomPaint(
      foregroundPainter: isGlass
          ? const _GlassBookRimPainter(borderRadius: AppRadius.card)
          : null,
      painter: _KhataSpinePainter(
        spineColor: isGlass ? spineColor.withValues(alpha: 0.85) : spineColor,
        stitchColor: stitchColor,
        glassSheen: isGlass,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadius.card,
          border: isGlass
              ? null
              : Border.all(
                  color: AppGradients.onGradient.withValues(alpha: 0.12),
                ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );

    if (isGlass) {
      inner = ClipRRect(
        borderRadius: AppRadius.card,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: activeGradient,
              borderRadius: AppRadius.card,
            ),
            child: inner,
          ),
        ),
      );
    } else {
      inner = DecoratedBox(
        decoration: BoxDecoration(
          gradient: activeGradient,
          borderRadius: AppRadius.card,
        ),
        child: ClipRRect(borderRadius: AppRadius.card, child: inner),
      );
    }

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: AppRadius.card,
          boxShadow: AppShadows.raised,
        ),
        child: inner,
      ),
    );
  }
}

class _GlassBookRimPainter extends CustomPainter {
  const _GlassBookRimPainter({required this.borderRadius});

  final BorderRadius borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rimRRect = borderRadius.toRRect(rect.deflate(0.8));
    canvas.drawRRect(
      rimRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0, 0.28, 0.52, 0.78, 1],
          colors: [
            Color(0xE0FFFFFF),
            Color(0x45FFFFFF),
            Color(0x2293C5FD),
            Color(0x48BAE6FD),
            Color(0xB8FFFFFF),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _GlassBookRimPainter old) =>
      old.borderRadius != borderRadius;
}

class _KhataSpinePainter extends CustomPainter {
  const _KhataSpinePainter({
    required this.spineColor,
    required this.stitchColor,
    required this.glassSheen,
  });

  final Color spineColor;
  final Color stitchColor;
  final bool glassSheen;

  @override
  void paint(Canvas canvas, Size size) {
    // Curved overhead liquid glass dome sheen & bottom caustic glow.
    if (glassSheen) {
      final topRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.45);
      canvas
        ..drawRect(
          topRect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0x3DFFFFFF),
                Color(0x14FFFFFF),
                Color(0x00FFFFFF),
              ],
              stops: [0, 0.42, 1],
            ).createShader(topRect),
        )
        ..drawOval(
          Rect.fromLTWH(
            size.width * 0.42,
            size.height * 0.56,
            size.width * 0.72,
            size.height * 0.65,
          ),
          Paint()
            ..shader =
                RadialGradient(
                  colors: [
                    const Color(0xFF38BDF8).withValues(alpha: 0.28),
                    Colors.transparent,
                  ],
                ).createShader(
                  Rect.fromLTWH(
                    size.width * 0.42,
                    size.height * 0.56,
                    size.width * 0.72,
                    size.height * 0.65,
                  ),
                ),
        );
    }

    // Bound Khata spine band + book crease on the left edge.
    const spineWidth = 8.0;
    canvas
      ..drawRect(
        Rect.fromLTWH(0, 0, spineWidth, size.height),
        Paint()..color = spineColor,
      )
      ..drawLine(
        const Offset(spineWidth + 0.5, 0),
        Offset(spineWidth + 0.5, size.height),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.28)
          ..strokeWidth = 1,
      );

    // Delicate silver-sky ledger binding stitches along the spine.
    final stitchPaint = Paint()
      ..color = stitchColor
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var y = 12.0; y < size.height - 10; y += 14) {
      canvas.drawLine(Offset(4, y), Offset(4, y + 5), stitchPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _KhataSpinePainter old) =>
      old.spineColor != spineColor ||
      old.stitchColor != stitchColor ||
      old.glassSheen != glassSheen;
}
