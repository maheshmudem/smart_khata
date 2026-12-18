import 'dart:async';

import 'package:flutter/services.dart';

/// Tactile haptic cues for one-handed retail-counter use.
///
/// Fire-and-forget; silently ignored on platforms without a haptic motor.
abstract final class AppHaptics {
  /// Subtle tick when switching tabs, chips, or quick-amount presets.
  static void selection() => unawaited(HapticFeedback.selectionClick());

  /// Crisp light tap when opening Quick Add or tapping secondary actions.
  static void light() => unawaited(HapticFeedback.lightImpact());

  /// Satisfying medium detent when a swipe action triggers or a transaction
  /// commits cleanly.
  static void confirm() => unawaited(HapticFeedback.mediumImpact());

  /// Stronger haptic cue for destructive/warning confirmations.
  static void heavy() => unawaited(HapticFeedback.heavyImpact());
}
