import 'package:flutter/material.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';

/// Tactile pill quick-amount presets (`+₹100`, `+₹500`, `+₹1,000`, and an
/// optional exact `Full due` shortcut) designed for fast one-handed counter
/// entry. Uses integer-paise [Money] exclusively.
class QuickAmountBar extends StatelessWidget {
  const QuickAmountBar({
    required this.onAdd,
    this.fullDue,
    this.fullDueLabel,
    this.onSetExact,
    this.increments,
    super.key,
  });

  static final List<Money> defaultIncrements = [
    Money.fromPaise(10000),
    Money.fromPaise(50000),
    Money.fromPaise(100000),
  ];

  /// Increments to add to the current typed amount.
  final List<Money>? increments;
  final ValueChanged<Money> onAdd;

  /// Optional positive outstanding balance to settle in one tap.
  final Money? fullDue;
  final String? fullDueLabel;
  final ValueChanged<Money>? onSetExact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isGlass = context.isLiquidGlass;
    final isLight = theme.brightness == Brightness.light;
    final due = fullDue;
    return Wrap(
      spacing: AppSpacing.xs + 2,
      runSpacing: AppSpacing.xs + 2,
      children: [
        if (due != null &&
            due.isPositive &&
            fullDueLabel != null &&
            onSetExact != null)
          _PresetChip(
            label: '$fullDueLabel ${MoneyFormatter.format(due)}',
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            borderColor: scheme.primary,
            onTap: () {
              AppHaptics.selection();
              onSetExact!(due);
            },
          ),
        for (final delta in increments ?? defaultIncrements)
          _PresetChip(
            label: '+${MoneyFormatter.format(delta)}',
            backgroundColor: isGlass
                ? (isLight
                      ? Colors.white.withValues(alpha: 0.72)
                      : Colors.white.withValues(alpha: 0.09))
                : scheme.surfaceContainer,
            foregroundColor: scheme.onSurface,
            borderColor: isGlass
                ? Colors.white.withValues(alpha: isLight ? 0.90 : 0.18)
                : scheme.outlineVariant,
            onTap: () {
              AppHaptics.selection();
              onAdd(delta);
            },
          ),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
    required this.onTap,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TactileScale(
      child: Material(
        color: backgroundColor,
        shape: StadiumBorder(side: BorderSide(color: borderColor)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs + 3,
            ),
            child: Text(
              label,
              style: AppTheme.amountStyle(
                Theme.of(context).textTheme.labelMedium,
              )?.copyWith(color: foregroundColor),
            ),
          ),
        ),
      ),
    );
  }
}
