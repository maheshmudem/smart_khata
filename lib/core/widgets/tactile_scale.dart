import 'package:flutter/material.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';

/// 120fps GPU-composited micro-spring press scale wrapper for tactile tiles and
/// buttons — zero layout rebuilds.
class TactileScale extends StatefulWidget {
  const TactileScale({
    required this.child,
    this.scale = 0.965,
    this.enabled = true,
    super.key,
  });

  final Widget child;
  final double scale;
  final bool enabled;

  @override
  State<TactileScale> createState() => _TactileScaleState();
}

class _TactileScaleState extends State<TactileScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: AppDurations.fast,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
