import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_khata/app/router/quick_add_sheet.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';

/// Top-level app chrome featuring Apple's iOS 26 **Split Floating Liquid Glass
/// Navigation Dock** in Glass mode (`extendBody: true` so vivid wallpaper waves
/// and scrolling cards visibly refract behind the crystal capsule & `+` orb)
/// and an executive floating fintech split dock in Normal mode.
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _selectBranch(int index) {
    final current = navigationShell.currentIndex;
    AppHaptics.selection();
    navigationShell.goBranch(index, initialLocation: index == current);
  }

  Future<void> _openQuickAdd(BuildContext context) async {
    AppHaptics.light();
    await showQuickAddSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isGlass = context.isLiquidGlass;
    final isLight = theme.brightness == Brightness.light;
    final l10n = context.l10n;

    final overlayStyle =
        (isLight ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
            .copyWith(statusBarColor: Colors.transparent);

    final navBar = SmartNavBar(
      selectedIndex: navigationShell.currentIndex,
      onSelectTab: _selectBranch,
      onQuickAdd: () => unawaited(_openQuickAdd(context)),
      quickAddLabel: l10n.navQuickAdd,
      items: [
        SmartNavItem(icon: AppIcons.home, label: l10n.navHome),
        SmartNavItem(icon: AppIcons.parties, label: l10n.navParties),
        SmartNavItem(icon: AppIcons.reports, label: l10n.navReports),
        SmartNavItem(icon: AppIcons.more, label: l10n.navMore),
      ],
    );

    if (isGlass) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlayStyle,
        child: LiquidGlassBackdropScope(
          child: Stack(
            fit: StackFit.expand,
            children: [
              const Positioned.fill(child: LiquidGlassBackdrop()),
              Scaffold(
                extendBody: true,
                backgroundColor: Colors.transparent,
                body: navigationShell,
                bottomNavigationBar: navBar,
              ),
            ],
          ),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        extendBody: true,
        body: navigationShell,
        bottomNavigationBar: navBar,
      ),
    );
  }
}

/// One destination tab inside [SmartNavBar].
@immutable
class SmartNavItem {
  const SmartNavItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// Flagship split floating bottom navigation bar:
/// - **Liquid Glass:** Pure blown-crystal 4-tab floating stadium capsule
///   (`blurSigma: 18`) with a spring-animated glossy Liquid Glass droplet lens
///   + detached circular `+` sapphire crystal orb on the right.
/// - **Normal:** Crisp floating elevated stadium pill dock with a sleek sliding
///   active pill indicator + detached circular `+` action orb.
class SmartNavBar extends StatelessWidget {
  const SmartNavBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelectTab,
    required this.onQuickAdd,
    required this.quickAddLabel,
    super.key,
  });

  final List<SmartNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onQuickAdd;
  final String quickAddLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isGlass = context.isLiquidGlass;
    final isLight = theme.brightness == Brightness.light;
    final safeIndex = selectedIndex.clamp(0, items.length - 1);

    final track = SizedBox(
      height: 48,
      child: _SlidingTabTrack(
        items: items,
        selectedIndex: safeIndex,
        onSelectTab: onSelectTab,
        isGlass: isGlass,
      ),
    );

    final capsule = isGlass
        ? DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: AppRadius.floatingDock,
              boxShadow: isLight
                  ? AppShadows.floatingGlassDockLight
                  : AppShadows.floatingGlassDockDark,
            ),
            child: GlassSurface(
              borderRadius: AppRadius.floatingDock,
              padding: const EdgeInsets.all(4),
              blur: true,
              chrome: true,
              elevated: false,
              child: track,
            ),
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: AppRadius.floatingDock,
              border: Border.all(color: scheme.outlineVariant),
              boxShadow: isLight
                  ? const [
                      BoxShadow(
                        color: Color(0x160B1324),
                        blurRadius: 20,
                        spreadRadius: -4,
                        offset: Offset(0, 8),
                      ),
                      BoxShadow(
                        color: Color(0x0A0B1324),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ]
                  : AppShadows.floatingGlassDockDark,
            ),
            child: Padding(padding: const EdgeInsets.all(4), child: track),
          );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.sm,
        ),
        child: MediaQuery.removePadding(
          context: context,
          removeTop: true,
          removeBottom: true,
          child: Row(
            children: [
              Expanded(child: capsule),
              const SizedBox(width: 8),
              _DetachedQuickAddOrb(
                label: quickAddLabel,
                onTap: onQuickAdd,
                isGlass: isGlass,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlidingTabTrack extends StatelessWidget {
  const _SlidingTabTrack({
    required this.items,
    required this.selectedIndex,
    required this.onSelectTab,
    required this.isGlass,
  });

  final List<SmartNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;
  final bool isGlass;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isLight = theme.brightness == Brightness.light;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final tabWidth = constraints.maxWidth / items.length;
        return Stack(
          children: [
            // Spring-animated sliding Liquid Glass droplet lens (or crisp pill).
            AnimatedPositioned(
              duration: reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              left: selectedIndex * tabWidth,
              top: 0,
              bottom: 0,
              width: tabWidth,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(27),
                  gradient: isGlass
                      ? LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: isLight
                              ? const [
                                  Color(0xE8FFFFFF), // bright specular top arc
                                  Color(0x78F0F7FF), // clear liquid lens belly
                                  Color(0xCCFFFFFF), // crisp bottom caustic rim
                                ]
                              : const [
                                  Color(0x3CFFFFFF),
                                  Color(0x1C60A5FA),
                                  Color(0x2EFFFFFF),
                                ],
                        )
                      : null,
                  color: isGlass
                      ? null
                      : scheme.primary.withValues(alpha: isLight ? 0.11 : 0.22),
                  border: isGlass
                      ? Border.all(
                          color: Colors.white.withValues(
                            alpha: isLight ? 0.98 : 0.40,
                          ),
                          width: 1.35,
                        )
                      : Border.all(
                          color: scheme.primary.withValues(
                            alpha: isLight ? 0.20 : 0.34,
                          ),
                        ),
                  boxShadow: isGlass
                      ? [
                          BoxShadow(
                            color: isLight
                                ? const Color(0x24005CE6)
                                : const Color(0x48000000),
                            blurRadius: 14,
                            spreadRadius: -2,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _NavTabButton(
                      item: items[i],
                      selected: i == selectedIndex,
                      onTap: () => onSelectTab(i),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _NavTabButton extends StatelessWidget {
  const _NavTabButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final SmartNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(27),
          splashColor: scheme.primary.withValues(alpha: 0.10),
          highlightColor: Colors.transparent,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedScale(
                    scale: selected ? 1.07 : 1.0,
                    duration: reducedMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: Icon(item.icon, size: 18.5, color: color),
                  ),
                  const SizedBox(height: 1.5),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        item.label,
                        maxLines: 1,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: color,
                          fontSize: 9.8,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Apple iOS 26 detached circular Quick-Add sapphire crystal orb sitting beside
/// the floating 4-tab capsule.
class _DetachedQuickAddOrb extends StatelessWidget {
  const _DetachedQuickAddOrb({
    required this.label,
    required this.onTap,
    required this.isGlass,
  });

  final String label;
  final VoidCallback onTap;
  final bool isGlass;

  @override
  Widget build(BuildContext context) {
    const size = 54.0;

    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        child: TactileScale(
          scale: 0.90,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: isGlass
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF429CFF),
                        Color(0xFF005CE6),
                        Color(0xFF003B9E),
                      ],
                    )
                  : AppGradients.action,
              border: Border.all(
                color: Colors.white.withValues(alpha: isGlass ? 0.86 : 0.25),
                width: isGlass ? 1.5 : 1.0,
              ),
              boxShadow: isGlass
                  ? const [
                      BoxShadow(
                        color: Color(0x52005CE6),
                        blurRadius: 22,
                        spreadRadius: -3,
                        offset: Offset(0, 8),
                      ),
                      BoxShadow(
                        color: Color(0x1E0B1324),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ]
                  : const [
                      BoxShadow(
                        color: Color(0x3B005CE6),
                        blurRadius: 16,
                        spreadRadius: -3,
                        offset: Offset(0, 6),
                      ),
                    ],
            ),
            child: Material(
              type: MaterialType.transparency,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                customBorder: const CircleBorder(),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (isGlass)
                      Positioned(
                        top: 3,
                        left: 9,
                        right: 9,
                        height: size * 0.38,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.all(
                              Radius.circular(999),
                            ),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withValues(alpha: 0.56),
                                Colors.white.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    const Icon(
                      AppIcons.add,
                      color: AppGradients.onGradient,
                      size: 23,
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
