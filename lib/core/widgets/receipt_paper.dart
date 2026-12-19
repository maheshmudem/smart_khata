import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:smart_khata/core/theme/app_bg_theme.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';

/// Thermal bill receipt surface with a precision-drawn serrated bottom tear
/// edge, wrapped in [RepaintBoundary] for locked 60–120fps scrolling and sheets.
class ReceiptPaperCard extends StatelessWidget {
  const ReceiptPaperCard({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.md + 2,
      AppSpacing.lg,
      AppSpacing.lg + 8,
    ),
    this.topAccentColor,
    this.toothWidth = 12,
    this.toothHeight = 6,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? topAccentColor;
  final double toothWidth;
  final double toothHeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isLight = theme.brightness == Brightness.light;
    final isGlass = context.isLiquidGlass;
    final paperColor = isGlass
        ? (isLight ? const Color(0xD4FFFFFF) : const Color(0xCC111D36))
        : scheme.surfaceContainerLowest;
    final borderColor = isGlass
        ? (isLight
              ? Colors.white.withValues(alpha: 0.95)
              : Colors.white.withValues(alpha: 0.28))
        : scheme.outlineVariant;

    return RepaintBoundary(
      child: CustomPaint(
        painter: _ReceiptPaperPainter(
          fillColor: paperColor,
          borderColor: borderColor,
          shadowColor: isLight
              ? const Color(0x18003D99)
              : const Color(0x45000000),
          topRadius: AppRadius.lg,
          toothWidth: toothWidth,
          toothHeight: toothHeight,
          topAccentColor: topAccentColor,
        ),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

class _ReceiptPaperPainter extends CustomPainter {
  const _ReceiptPaperPainter({
    required this.fillColor,
    required this.borderColor,
    required this.shadowColor,
    required this.topRadius,
    required this.toothWidth,
    required this.toothHeight,
    this.topAccentColor,
  });

  final Color fillColor;
  final Color borderColor;
  final Color shadowColor;
  final double topRadius;
  final double toothWidth;
  final double toothHeight;
  final Color? topAccentColor;

  Path _buildReceiptPath(Size size) {
    final r = topRadius;
    final baseBottom = size.height - toothHeight;
    final path = Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(size.width - r, 0)
      ..quadraticBezierTo(size.width, 0, size.width, r)
      ..lineTo(size.width, baseBottom);

    // Draw crisp repeating serrated receipt teeth right-to-left.
    final count = math.max(6, (size.width / toothWidth).round());
    final step = size.width / count;
    for (var i = count; i > 0; i--) {
      final rightX = i * step;
      final midX = rightX - step / 2;
      final leftX = rightX - step;
      path
        ..lineTo(midX, size.height)
        ..lineTo(leftX, baseBottom);
    }

    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildReceiptPath(size);
    // Crisp paper elevation shadow.
    canvas
      ..drawShadow(path, shadowColor, 4, false)
      ..drawPath(path, Paint()..color = fillColor);

    if (topAccentColor case final accent?) {
      canvas
        ..save()
        ..clipPath(path)
        ..drawRect(
          Rect.fromLTWH(0, 0, size.width, 3.5),
          Paint()..color = accent,
        )
        ..restore();
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _ReceiptPaperPainter old) =>
      old.fillColor != fillColor ||
      old.borderColor != borderColor ||
      old.shadowColor != shadowColor ||
      old.topAccentColor != topAccentColor;
}

/// Perforated thermal receipt divider with crisp dashed line and optional
/// side ticket cut-out notches.
class ReceiptDashedDivider extends StatelessWidget {
  const ReceiptDashedDivider({
    this.verticalPadding = AppSpacing.md,
    this.showNotches = false,
    this.notchBackgroundColor,
    super.key,
  });

  final double verticalPadding;
  final bool showNotches;
  final Color? notchBackgroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isGlass = context.isLiquidGlass;
    final isLight = theme.brightness == Brightness.light;
    final lineColor = scheme.outlineVariant;
    final notchBg =
        notchBackgroundColor ??
        (isGlass
            ? (isLight
                  ? context.bgPalette.lightCanvasBase
                  : context.bgPalette.darkCanvasBase)
            : scheme.surfaceContainerLow);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: verticalPadding),
      child: SizedBox(
        height: showNotches ? 16 : 2,
        width: double.infinity,
        child: CustomPaint(
          painter: _DashedDividerPainter(
            color: lineColor,
            showNotches: showNotches,
            notchColor: notchBg,
          ),
        ),
      ),
    );
  }
}

class _DashedDividerPainter extends CustomPainter {
  const _DashedDividerPainter({
    required this.color,
    required this.showNotches,
    required this.notchColor,
  });

  final Color color;
  final bool showNotches;
  final Color notchColor;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;

    const dashWidth = 5.0;
    const dashGap = 4.0;
    var x = showNotches ? 6.0 : 0.0;
    final endX = showNotches ? size.width - 6.0 : size.width;
    while (x < endX) {
      final to = math.min(x + dashWidth, endX);
      canvas.drawLine(Offset(x, y), Offset(to, y), paint);
      x += dashWidth + dashGap;
    }

    if (showNotches) {
      const r = 7.0;
      final notchPaint = Paint()..color = notchColor;
      final rimPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      // Left & right punch-outs sit flush against the outer card edge.
      canvas
        ..drawCircle(Offset(-AppSpacing.lg, y), r, notchPaint)
        ..drawArc(
          Rect.fromCircle(center: Offset(-AppSpacing.lg, y), radius: r),
          -math.pi / 2,
          math.pi,
          false,
          rimPaint,
        )
        ..drawCircle(Offset(size.width + AppSpacing.lg, y), r, notchPaint)
        ..drawArc(
          Rect.fromCircle(
            center: Offset(size.width + AppSpacing.lg, y),
            radius: r,
          ),
          math.pi / 2,
          math.pi,
          false,
          rimPaint,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedDividerPainter old) =>
      old.color != color ||
      old.showNotches != showNotches ||
      old.notchColor != notchColor;
}

/// Authentic tilted rubber ink stamp (`PAID`, `CREDIT BILL`, `TALLIED`, etc.)
/// with optional 60fps spring drop animation on entry.
class ReceiptStamp extends StatefulWidget {
  const ReceiptStamp({
    required this.label,
    required this.color,
    this.animate = true,
    this.angle = -0.07,
    super.key,
  });

  final String label;
  final Color color;
  final bool animate;
  final double angle;

  @override
  State<ReceiptStamp> createState() => _ReceiptStampState();
}

class _ReceiptStampState extends State<ReceiptStamp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 1.45,
          end: 0.94,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 68,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.94,
          end: 1,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 32,
      ),
    ]).animate(_controller);
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.55, curve: Curves.easeOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.status == AnimationStatus.dismissed) {
      unawaited(
        _controller.forward().then((_) {
          if (mounted) AppHaptics.selection();
        }),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stamp = Transform.rotate(
      angle: widget.angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: widget.color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: widget.color.withValues(alpha: 0.78),
            width: 1.6,
          ),
        ),
        child: Text(
          widget.label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: widget.color,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.9,
          ),
        ),
      ),
    );

    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      return stamp;
    }

    return FadeTransition(
      opacity: _opacity,
      child: ScaleTransition(scale: _scale, child: stamp),
    );
  }
}

/// Smooth GPU-composited thermal receipt roll-out animation when a bill slip
/// opens. Respects `disableAnimations` automatically.
class ReceiptPrinterReveal extends StatefulWidget {
  const ReceiptPrinterReveal({
    required this.child,
    this.duration = const Duration(milliseconds: 280),
    super.key,
  });

  final Widget child;
  final Duration duration;

  @override
  State<ReceiptPrinterReveal> createState() => _ReceiptPrinterRevealState();
}

class _ReceiptPrinterRevealState extends State<ReceiptPrinterReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _factor;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _factor = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.status == AnimationStatus.dismissed) {
      unawaited(_controller.forward());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _factor,
      builder: (context, child) => ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: _factor.value.clamp(0.01, 1.0),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// Compact passbook-style left ink accent rail used on Khata ledger cards.
Color khataSpineColorFor(BuildContext context, {bool isSupplier = false}) =>
    isSupplier ? AppColors.brandIndigo : AppColors.brandSapphire;
