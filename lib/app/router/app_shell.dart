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

/// Top-level app chrome: four live tabs flanking a tactile center Quick-Add
/// jewel button.
///
/// Adapts between an **iPhone iOS 26 Floating Liquid Glass Capsule Dock**
/// (`UiStyle.glass`, with `extendBody: true` so content visibly refracts
/// behind the frosted capsule) and a crisp solid modern dock (`UiStyle.normal`).
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const int _quickAddIndex = 2;

  Future<void> _select(BuildContext context, int index) async {
    final branch = navigationShell.currentIndex;
    if (index == _quickAddIndex) {
      AppHaptics.light();
      await showQuickAddSheet(context);
      return;
    }
    AppHaptics.selection();
    final target = index < _quickAddIndex ? index : index - 1;
    navigationShell.goBranch(
      target,
      initialLocation: target == branch,
    );
  }

  List<NavigationDestination> _destinations(BuildContext context) {
    final l10n = context.l10n;
    return [
      NavigationDestination(
        icon: const Icon(AppIcons.home),
        selectedIcon: const Icon(AppIcons.home),
        label: l10n.navHome,
      ),
      NavigationDestination(
        icon: const Icon(AppIcons.parties),
        selectedIcon: const Icon(AppIcons.parties),
        label: l10n.navParties,
      ),
      NavigationDestination(
        icon: const _QuickAddButton(),
        label: l10n.navQuickAdd,
      ),
      NavigationDestination(
        icon: const Icon(AppIcons.reports),
        selectedIcon: const Icon(AppIcons.reports),
        label: l10n.navReports,
      ),
      NavigationDestination(
        icon: const Icon(AppIcons.more),
        selectedIcon: const Icon(AppIcons.more),
        label: l10n.navMore,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isGlass = context.isLiquidGlass;
    final isLight = theme.brightness == Brightness.light;
    final branch = navigationShell.currentIndex;
    final selectedIndex = branch < _quickAddIndex ? branch : branch + 1;

    final navBar = NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) => unawaited(_select(context, index)),
      destinations: _destinations(context),
    );

    if (isGlass) {
      final overlayStyle =
          (isLight ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
              .copyWith(statusBarColor: Colors.transparent);
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlayStyle,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const Positioned.fill(child: LiquidGlassBackdrop()),
            Scaffold(
              extendBody: true,
              backgroundColor: Colors.transparent,
              body: navigationShell,
              bottomNavigationBar: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md + 2,
                    0,
                    AppSpacing.md + 2,
                    AppSpacing.sm + 2,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: AppRadius.floatingDock,
                      boxShadow: isLight
                          ? AppShadows.floatingGlassDockLight
                          : AppShadows.floatingGlassDockDark,
                    ),
                    child: GlassSurface(
                      borderRadius: AppRadius.floatingDock,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      blurSigma: 28,
                      chrome: true,
                      elevated: false,
                      child: MediaQuery.removePadding(
                        context: context,
                        removeTop: true,
                        removeBottom: true,
                        child: navBar,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          border: Border(
            top: BorderSide(color: scheme.outlineVariant),
          ),
          boxShadow: isLight ? AppShadows.dock : null,
        ),
        child: SafeArea(top: false, child: navBar),
      ),
    );
  }
}

class _QuickAddButton extends StatelessWidget {
  const _QuickAddButton();

  @override
  Widget build(BuildContext context) {
    final isGlass = context.isLiquidGlass;
    return Container(
      width: 48,
      height: 34,
      decoration: BoxDecoration(
        gradient: isGlass
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF2E85FF),
                  Color(0xFF005CE6),
                  Color(0xFF0043B3),
                ],
              )
            : AppGradients.action,
        borderRadius: isGlass ? BorderRadius.circular(18) : AppRadius.control,
        border: isGlass
            ? Border.all(
                color: Colors.white.withValues(alpha: 0.70),
                width: 1.2,
              )
            : null,
        boxShadow: AppShadows.raised,
      ),
      child: const Icon(
        AppIcons.add,
        color: AppGradients.onGradient,
        size: AppSizes.iconSm + 3,
      ),
    );
  }
}
