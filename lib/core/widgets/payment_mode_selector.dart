import 'package:flutter/material.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';

/// Equal-width tactile payment-mode tiles (`Cash`, `UPI`, `Bank transfer`)
/// with glowing medallion icons that remain crisp at 2x Telugu font scale.
class PaymentModeSelector extends StatelessWidget {
  const PaymentModeSelector({
    required this.methods,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<PaymentMethod> methods;
  final PaymentMethod selected;
  final ValueChanged<PaymentMethod> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, method) in methods.indexed) ...[
            if (index > 0) const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ModeTile(
                icon: AppIcons.forPaymentMethod(method),
                label: l10n.methodLabel(method),
                isSelected: method == selected,
                scheme: scheme,
                onTap: () {
                  AppHaptics.selection();
                  onSelected(method);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.scheme,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final ColorScheme scheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isGlass = context.isLiquidGlass;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final bg = isSelected
        ? scheme.primaryContainer.withValues(alpha: isGlass ? 0.85 : 1)
        : (isGlass
              ? (isLight
                    ? Colors.white.withValues(alpha: 0.36)
                    : Colors.white.withValues(alpha: 0.08))
              : scheme.surfaceContainerLowest);
    final fg = isSelected ? scheme.onPrimaryContainer : scheme.onSurface;
    final border = isSelected
        ? scheme.primary
        : (isGlass
              ? Colors.white.withValues(alpha: isLight ? 0.88 : 0.18)
              : scheme.outlineVariant);

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      child: TactileScale(
        child: AnimatedContainer(
          duration: AppDurations.fast,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: AppRadius.control,
            border: Border.all(
              color: border,
              width: isSelected ? 1.7 : AppBorders.hairline,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: scheme.primary.withValues(alpha: 0.16),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: AppRadius.control,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.sm + 2,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconMedallion(
                      icon: icon,
                      tint: isSelected
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                      size: 32,
                      iconSize: AppSizes.iconSm,
                      filled: isSelected,
                    ),
                    const SizedBox(height: AppSpacing.xs + 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: fg,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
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
