import 'package:flutter/material.dart';

/// Silky 120fps Apple-inspired choreographed entrance using **pure GPU matrix
/// transforms** (translate + subtle scale, ZERO offscreen `Opacity` `saveLayer`
/// allocations — eliminating mobile Vulkan stutter and rectangular clip flashes).
///
/// Always honors [MediaQuery.disableAnimationsOf] and settles cleanly in tests.
class StaggeredEntrance extends StatelessWidget {
  const StaggeredEntrance({
    required this.child,
    this.index = 0,
    this.offsetY = 10,
    this.duration = const Duration(milliseconds: 240),
    super.key,
  });

  final Widget child;
  final int index;
  final double offsetY;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final delayFraction = (index.clamp(0, 5) * 0.06).clamp(0.0, 0.32);
    final totalMs = duration.inMilliseconds + (index.clamp(0, 5) * 28);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: totalMs),
      curve: Interval(delayFraction, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, value, child) => Transform.translate(
        offset: Offset(0, offsetY * (1 - value)),
        child: Transform.scale(
          scale: 0.985 + (0.015 * value),
          child: child,
        ),
      ),
    );
  }
}

/// Smoothly animated rounded gradient progress bar used across Home pulse,
/// Reports comparisons, Credit Limit gauges, and Shop Profile completeness.
class AnimatedMetricBar extends StatelessWidget {
  const AnimatedMetricBar({
    required this.ratio,
    required this.color,
    this.trackColor,
    this.height = 7,
    this.duration = const Duration(milliseconds: 380),
    super.key,
  });

  final double ratio;
  final Color color;
  final Color? trackColor;
  final double height;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final clamped = ratio.clamp(0.0, 1.0);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final bg = trackColor ?? scheme.outlineVariant.withValues(alpha: 0.45);

    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Container(
        height: height,
        color: bg,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: clamped),
          duration: reducedMotion ? Duration.zero : duration,
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            if (value <= 0) return const SizedBox.shrink();
            return FractionallySizedBox(
              widthFactor: value,
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(height),
                  gradient: LinearGradient(
                    colors: [
                      Color.lerp(color, Colors.white, 0.16)!,
                      color,
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
