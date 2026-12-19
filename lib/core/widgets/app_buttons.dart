import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';

/// The one primary action of a screen.
///
/// While [isLoading] the button shows progress and ignores taps, which is
/// the first line of defence against a double submit (the BLoC's droppable
/// transformer and the operation ID are the others).
class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.isDestructive = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isGlass = context.isLiquidGlass;
    final enabled = !isLoading && onPressed != null;

    return TactileScale(
      enabled: enabled,
      child: SizedBox(
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: AppRadius.control,
            gradient: enabled && !isDestructive && isGlass
                ? AppGradients.action
                : null,
            boxShadow: enabled && !isDestructive && isGlass
                ? AppShadows.raised
                : null,
          ),
          child: FilledButton(
            style: isDestructive
                ? FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  )
                : (enabled && isGlass
                      ? FilledButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: AppGradients.onGradient,
                          shadowColor: Colors.transparent,
                        )
                      : null),
            onPressed: !enabled
                ? null
                : () {
                    AppHaptics.light();
                    onPressed!();
                  },
            child: _ButtonContent(
              label: label,
              icon: icon,
              isLoading: isLoading,
            ),
          ),
        ),
      ),
    );
  }
}

/// A secondary action: crisp hairline outlined (or frosted glass pill in Liquid
/// Glass mode), never competing with primary.
class AppSecondaryButton extends StatelessWidget {
  const AppSecondaryButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = !isLoading && onPressed != null;
    return TactileScale(
      enabled: enabled,
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: !enabled
              ? null
              : () {
                  AppHaptics.selection();
                  onPressed!();
                },
          child: _ButtonContent(
            label: label,
            icon: icon,
            isLoading: isLoading,
          ),
        ),
      ),
    );
  }
}

/// The Save area of a form, pinned below the scrolling fields with a crisp
/// top hairline separator (or frosted optical blur bar in Liquid Glass mode)
/// so the primary CTA is always in thumb reach.
class FormActionBar extends StatefulWidget {
  const FormActionBar({required this.children, super.key});

  final List<Widget> children;

  @override
  State<FormActionBar> createState() => _FormActionBarState();
}

class _FormActionBarState extends State<FormActionBar> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isGlass = context.isLiquidGlass;
    final isLight = theme.brightness == Brightness.light;

    final inner = SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: widget.children,
        ),
      ),
    );

    if (isGlass) {
      return ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 16,
            sigmaY: 16,
            tileMode: TileMode.clamp,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isLight
                    ? AppGlassColors.lightChromeFill
                    : AppGlassColors.darkChromeFill,
              ),
              border: Border(
                top: BorderSide(
                  color: Colors.white.withValues(alpha: isLight ? 0.90 : 0.18),
                  width: 1.1,
                ),
              ),
            ),
            child: inner,
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: inner,
    );
  }
}

class _ButtonContent extends StatelessWidget {
  const _ButtonContent({
    required this.label,
    required this.icon,
    required this.isLoading,
  });

  final String label;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isLoading) ...[
          const SizedBox.square(
            dimension: AppSizes.iconSm,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.sm),
        ] else if (icon != null) ...[
          Icon(icon, size: AppSizes.iconSm),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
  }
}
