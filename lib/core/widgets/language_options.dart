import 'package:flutter/material.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';

/// The English / తెలుగు choice, used in first-run setup and in settings.
class LanguageOptions extends StatelessWidget {
  const LanguageOptions({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final Locale selected;
  final ValueChanged<Locale> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final options = <(Locale, String, String)>[
      (const Locale('en'), l10n.languageEnglish, 'En'),
      (const Locale('te'), l10n.languageTelugu, 'తె'),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (locale, name, badge) in options) ...[
          _LanguageTile(
            name: name,
            scriptBadge: badge,
            isSelected: locale == selected,
            onTap: () {
              AppHaptics.selection();
              onSelected(locale);
            },
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.name,
    required this.scriptBadge,
    required this.isSelected,
    required this.onTap,
  });

  final String name;
  final String scriptBadge;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isGlass = context.isLiquidGlass;
    final isLight = theme.brightness == Brightness.light;

    final rowContent = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected
                  ? scheme.primary
                  : (isGlass
                        ? Colors.white.withValues(alpha: isLight ? 0.56 : 0.12)
                        : scheme.surfaceContainerHigh),
              border: isGlass && !isSelected
                  ? Border.all(
                      color: Colors.white.withValues(
                        alpha: isLight ? 0.85 : 0.20,
                      ),
                    )
                  : null,
            ),
            child: Text(
              scriptBadge,
              style: theme.textTheme.labelLarge?.copyWith(
                color: isSelected ? scheme.onPrimary : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              name,
              style: theme.textTheme.titleMedium?.copyWith(
                color: isSelected ? scheme.primary : scheme.onSurface,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? scheme.primary : Colors.transparent,
              border: Border.all(
                color: isSelected ? scheme.primary : scheme.outline,
                width: 1.5,
              ),
            ),
            child: isSelected
                ? Icon(AppIcons.check, size: 14, color: scheme.onPrimary)
                : null,
          ),
        ],
      ),
    );

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      button: true,
      child: TactileScale(
        scale: 0.98,
        child: isGlass
            ? GlassSurface(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm + 4,
                ),
                tintColor: isSelected ? scheme.primary : null,
                borderColor: isSelected ? scheme.primary : null,
                onTap: onTap,
                child: rowContent,
              )
            : Material(
                color: isSelected
                    ? scheme.primaryContainer
                    : scheme.surfaceContainerLowest,
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.card,
                  side: BorderSide(
                    color: isSelected ? scheme.primary : scheme.outlineVariant,
                    width: isSelected ? 1.8 : AppBorders.hairline,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm + 4,
                    ),
                    child: rowContent,
                  ),
                ),
              ),
      ),
    );
  }
}
