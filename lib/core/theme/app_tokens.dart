import 'package:flutter/widgets.dart';

/// Compact 4-point spacing scale tuned for crisp, high-clarity density on
/// standard 360dp–412dp Android & iPhone displays.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 10;
  static const double lg = 14;
  static const double xl = 16;
  static const double xxl = 24;
  static const double xxxl = 36;

  /// Bottom scroll clearance so content clears the floating split dock.
  static const double dockClearance = 88;

  /// Horizontal page gutter.
  static const EdgeInsets page = EdgeInsets.symmetric(horizontal: lg);
}

/// Differentiated modern border-radius hierarchy.
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 18;
  static const double xl = 24;
  static const double dock = 30;

  /// Fully rounded ends for pills and dock capsules.
  static const double pill = 999;

  static const BorderRadius badge = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius control = BorderRadius.all(Radius.circular(md));
  static const BorderRadius card = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius floatingDock = BorderRadius.all(
    Radius.circular(dock),
  );
  static const BorderRadius sheet = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}

/// Hairline structural border widths.
abstract final class AppBorders {
  static const double hairline = 1;
  static const double specular = 1.5;
  static const double focused = 1.75;
}

abstract final class AppSizes {
  /// Minimum touch target (PRD 10.4).
  static const double minTouchTarget = 46;

  /// Crisp height of primary and secondary CTA buttons.
  static const double buttonHeight = 46;

  static const double iconXs = 13;
  static const double iconSm = 15;
  static const double iconMd = 19;
  static const double iconLg = 32;

  /// Avatar square size in party lists.
  static const double avatar = 36;

  /// Action tile badge container size.
  static const double circleAction = 38;

  /// Widest a form or list column grows on a large screen.
  static const double maxContentWidth = 640;
}

abstract final class AppDurations {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration normal = Duration(milliseconds: 220);
  static const Duration emphasis = Duration(milliseconds: 320);
}
