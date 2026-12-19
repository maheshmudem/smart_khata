import 'dart:async';

import 'package:flutter/material.dart';
import 'package:smart_khata/core/domain/balance_kind.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/money_text.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';

/// A crisp 1px hairline-bordered ledger sheet for grouping related content.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.color,
    this.borderColor,
    this.elevated = true,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;

  /// Adds a whisper-thin micro-shadow in light mode; off by default so ledger
  /// sheets read as sharp, high-density hairline cards.
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (context.isLiquidGlass && color == null) {
      return GlassSurface(
        padding: padding,
        borderColor: borderColor,
        elevated: elevated,
        onTap: onTap,
        child: child,
      );
    }
    final isLight = theme.brightness == Brightness.light;
    final stroke = borderColor ?? theme.colorScheme.outlineVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? theme.colorScheme.surfaceContainerLowest,
        borderRadius: AppRadius.card,
        border: Border.all(color: stroke),
        boxShadow: isLight && elevated ? AppShadows.card : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.card,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// A sleek midnight-slate or indigo hero surface with a razor-thin inner rim.
/// Content on it uses white ([AppGradients.onGradient]).
class GradientSurface extends StatelessWidget {
  const GradientSurface({
    required this.child,
    this.gradient = AppGradients.customers,
    this.borderRadius = AppRadius.card,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.raised = true,
    super.key,
  });

  final Widget child;
  final Gradient gradient;
  final BorderRadius borderRadius;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final bool raised;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: borderRadius,
        boxShadow: raised ? AppShadows.raised : null,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(
              color: AppGradients.onGradient.withValues(alpha: 0.08),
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
      ),
    );
  }
}

/// A compact translucent stat tile on a dark hero card: inline icon + label,
/// crisp tabular amount, and optional footnote.
class GlassTile extends StatelessWidget {
  const GlassTile({
    required this.icon,
    required this.label,
    required this.value,
    this.accentColor,
    this.semanticsLabel,
    this.footnote,
    this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? accentColor;

  /// A small line under the amount, e.g. "Advance ₹200".
  final String? footnote;
  final VoidCallback? onTap;

  /// What a screen reader says for the whole tile.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isGlass = context.isLiquidGlass;
    final iconColor = accentColor ?? AppGradients.onGradientMuted;
    return Semantics(
      container: true,
      excludeSemantics: semanticsLabel != null,
      label: semanticsLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: isGlass
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.22),
                    Colors.white.withValues(alpha: 0.08),
                  ],
                )
              : null,
          color: isGlass
              ? null
              : AppGradients.onGradient.withValues(alpha: 0.07),
          borderRadius: AppRadius.control,
          border: Border.all(
            color: AppGradients.onGradient.withValues(
              alpha: isGlass ? 0.34 : 0.12,
            ),
            width: isGlass ? 1.1 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap == null
                ? null
                : () {
                    AppHaptics.selection();
                    onTap!();
                  },
            borderRadius: AppRadius.control,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: AppSizes.iconXs, color: iconColor),
                      const SizedBox(width: AppSpacing.xs + 1),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: text.labelSmall?.copyWith(
                              color: AppGradients.onGradientMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      if (onTap != null) ...[
                        const SizedBox(width: 2),
                        const Icon(
                          AppIcons.chevronRight,
                          size: 12,
                          color: AppGradients.onGradientMuted,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: AppTheme.amountStyle(text.headlineSmall)?.copyWith(
                        color: AppGradients.onGradient,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (footnote != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      footnote!,
                      style: text.labelSmall?.copyWith(
                        color: AppGradients.onGradientMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A crisp tonal squircle quick-action tile with its label underneath.
/// [comingSoon] dims it and adds an attention dot.
class CircleAction extends StatelessWidget {
  const CircleAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.comingSoon = false,
    this.filled = false,
    this.color,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool comingSoon;
  final bool filled;

  /// Icon and tint colour; defaults to the brand colour.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tint = comingSoon
        ? theme.colorScheme.onSurfaceVariant
        : color ?? theme.colorScheme.primary;
    return Semantics(
      button: true,
      label: comingSoon ? '$label, ${context.l10n.badgeComingSoon}' : label,
      excludeSemantics: true,
      child: TactileScale(
        child: InkWell(
          onTap: () {
            AppHaptics.light();
            onTap();
          },
          borderRadius: AppRadius.control,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconMedallion(
                      icon: icon,
                      tint: tint,
                      size: AppSizes.circleAction,
                      iconSize: AppSizes.iconMd,
                      filled: filled && !comingSoon,
                    ),
                    if (comingSoon)
                      Positioned(
                        right: -3,
                        top: -3,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.tertiary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.colorScheme.surfaceContainerLowest,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs + AppSpacing.xxs),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: comingSoon
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A compact pill badge for statuses (`Reversed`, `Archived`, `Cash`, `UPI`).
class StatusPill extends StatelessWidget {
  const StatusPill({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
    super.key,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.badge,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs + 1,
        ),
        child: Text.rich(
          TextSpan(
            children: [
              if (icon != null)
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: Icon(icon, size: 12, color: foregroundColor),
                  ),
                ),
              TextSpan(text: label),
            ],
          ),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: foregroundColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// A section title with an optional compact action button on the right.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.only(
      top: AppSpacing.lg,
      bottom: AppSpacing.xs + 2,
    ),
    super.key,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              ),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

/// Which side of the business a hero card shows.
enum HeroTone { customers, suppliers, treasury }

/// A secondary figure under the hero amount, e.g. "Advance ₹200".
class HeroStat {
  const HeroStat({required this.label, required this.value});

  final String label;
  final String value;
}

/// The headline gradient card at the top of a screen: direction label in
/// words, hero amount, and supporting pills.
class BalanceHeroCard extends StatelessWidget {
  const BalanceHeroCard({
    required this.title,
    required this.kind,
    required this.amount,
    required this.tone,
    this.stats = const [],
    this.onTap,
    super.key,
  });

  final String title;
  final BalanceKind kind;
  final Money amount;
  final HeroTone tone;
  final List<HeroStat> stats;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final label = l10n.balanceLabel(kind);
    final formatted = MoneyFormatter.format(amount.abs());
    const fg = AppGradients.onGradient;
    const muted = AppGradients.onGradientMuted;

    return GradientSurface(
      gradient: switch (tone) {
        HeroTone.customers => AppGradients.customers,
        HeroTone.suppliers => AppGradients.suppliers,
        HeroTone.treasury => AppGradients.treasury,
      },
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                switch (tone) {
                  HeroTone.customers => AppIcons.customer,
                  HeroTone.suppliers => AppIcons.supplier,
                  HeroTone.treasury => AppIcons.cashBook,
                },
                color: muted,
                size: AppSizes.iconSm,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(color: muted),
                ),
              ),
              if (onTap != null)
                const Icon(
                  AppIcons.chevronRight,
                  color: muted,
                  size: AppSizes.iconSm,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            label: l10n.amountSemantics(label, formatted),
            container: true,
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(color: muted),
                ),
                const SizedBox(height: AppSpacing.xxs),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatted,
                    style: AppTheme.amountStyle(
                      theme.textTheme.displaySmall,
                    )?.copyWith(color: fg),
                  ),
                ),
              ],
            ),
          ),
          if (stats.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final stat in stats) _HeroStatPill(stat: stat),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroStatPill extends StatelessWidget {
  const _HeroStatPill({required this.stat});

  final HeroStat stat;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppGradients.onGradient.withValues(alpha: 0.12),
        borderRadius: AppRadius.badge,
        border: Border.all(
          color: AppGradients.onGradient.withValues(alpha: 0.16),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '${stat.label}  '),
              TextSpan(
                text: stat.value,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          style: text.labelMedium?.copyWith(color: AppGradients.onGradient),
        ),
      ),
    );
  }
}

/// A small labelled amount, used in a row of daily figures.
class StatTile extends StatelessWidget {
  const StatTile({
    required this.label,
    required this.amount,
    required this.icon,
    this.tint,
    super.key,
  });

  final String label;
  final Money amount;
  final IconData icon;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = tint ?? theme.colorScheme.primary;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: context.l10n.amountSemantics(
        label,
        MoneyFormatter.format(amount),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: AppSizes.iconXs, color: accent),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: MoneyText(amount, style: theme.textTheme.titleSmall),
          ),
        ],
      ),
    );
  }
}

/// Marks an action that arrives in a later update, so a button never looks
/// broken.
class ComingSoonBadge extends StatelessWidget {
  const ComingSoonBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return StatusPill(
      label: context.l10n.badgeComingSoon,
      backgroundColor: scheme.tertiaryContainer,
      foregroundColor: scheme.onTertiaryContainer,
    );
  }
}

/// A party's monogram on a crisp tonal rounded-square badge. The colour is
/// deterministic per name so a party is recognizable at a glance.
class PartyAvatar extends StatelessWidget {
  const PartyAvatar({
    required this.name,
    this.size = AppSizes.avatar,
    super.key,
  });

  final String name;
  final double size;

  static String initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final letters = [
      for (final word in words.take(2)) word.characters.first.toUpperCase(),
    ];
    return letters.isEmpty ? '?' : letters.join();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = [
      (scheme.primaryContainer, scheme.onPrimaryContainer),
      (scheme.secondaryContainer, scheme.onSecondaryContainer),
      (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      (scheme.surfaceContainerHighest, scheme.onSurface),
    ];
    final hash = name.codeUnits.fold<int>(
      0,
      (h, c) => (h * 31 + c) & 0x7fffffff,
    );
    final (bg, fg) = palette[hash % palette.length];
    final isGlass = context.isLiquidGlass;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isGlass ? bg.withValues(alpha: 0.85) : bg,
          borderRadius: AppRadius.control,
          border: Border.all(
            color: isGlass
                ? Colors.white.withValues(alpha: 0.65)
                : fg.withValues(alpha: 0.14),
          ),
        ),
        child: Text(
          initialsOf(name),
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: fg,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Local search box with crisp hairline border and clear button.
class PartySearchField extends StatefulWidget {
  const PartySearchField({
    required this.hintText,
    required this.onChanged,
    this.debounce = const Duration(milliseconds: 250),
    super.key,
  });

  final String hintText;
  final ValueChanged<String> onChanged;
  final Duration debounce;

  @override
  State<PartySearchField> createState() => _PartySearchFieldState();
}

class _PartySearchFieldState extends State<PartySearchField> {
  final TextEditingController _controller = TextEditingController();
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _changed(String text) {
    setState(() {});
    _timer?.cancel();
    _timer = Timer(widget.debounce, () => widget.onChanged(text));
  }

  void _clear() {
    AppHaptics.selection();
    _timer?.cancel();
    _controller.clear();
    setState(() {});
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TextField(
      controller: _controller,
      onChanged: _changed,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: widget.hintText,
        isDense: true,
        prefixIcon: Icon(
          AppIcons.search,
          size: AppSizes.iconSm,
          color: scheme.onSurfaceVariant,
        ),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: context.l10n.actionClearSearch,
                icon: const Icon(AppIcons.close, size: AppSizes.iconSm),
                onPressed: _clear,
              ),
      ),
    );
  }
}

/// A labelled detail row inside a sheet: icon, caption, value, optional
/// trailing action (e.g., copy or call).
class InfoRow extends StatelessWidget {
  const InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Icon(
              icon,
              size: AppSizes.iconSm + 2,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(value, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
