import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_khata/app/localization/locale_cubit.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/app/router/quick_add_sheet.dart';
import 'package:smart_khata/app/theme/bg_theme_cubit.dart';
import 'package:smart_khata/app/theme/bill_style_cubit.dart';
import 'package:smart_khata/app/theme/shop_upi_cubit.dart';
import 'package:smart_khata/app/theme/theme_cubit.dart';
import 'package:smart_khata/app/theme/ui_style_cubit.dart';
import 'package:smart_khata/core/domain/contact_text.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/theme/app_bg_theme.dart';
import 'package:smart_khata/core/theme/app_bill_template.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/dialogs.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/language_options.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';
import 'package:smart_khata/features/settings/presentation/more_cubit.dart';
import 'package:smart_khata/features/shop/domain/shop.dart';
import 'package:smart_khata/features/shop/presentation/widgets/shop_upi_qr_sheet.dart';

/// The More tab (WF-080): calm Apple iOS 26 / iCloud Account–inspired layout
/// with a centered glossy shop monogram hero, compact 2-column daily books
/// strip, unified sliding-pill Theme Studio with circular wallpaper orbs, one
/// inset grouped preferences card, and guarded "Reset app data" (ADR-022).
class MorePage extends StatelessWidget {
  const MorePage({required this.onAppReset, super.key});

  /// Restarts the app after the data has been erased.
  final VoidCallback onAppReset;

  ThemeCubit? _maybeThemeCubit(BuildContext context) {
    try {
      return context.watch<ThemeCubit>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  UiStyleCubit? _maybeUiStyleCubit(BuildContext context) {
    try {
      return context.watch<UiStyleCubit>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  BgThemeCubit? _maybeBgThemeCubit(BuildContext context) {
    try {
      return context.watch<BgThemeCubit>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  BillStyleCubit? _maybeBillStyleCubit(BuildContext context) {
    try {
      return context.watch<BillStyleCubit>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.watch<LocaleCubit>().state;
    final themeCubit = _maybeThemeCubit(context);
    final uiStyleCubit = _maybeUiStyleCubit(context);
    final bgThemeCubit = _maybeBgThemeCubit(context);
    final billStyleCubit = _maybeBillStyleCubit(context);
    final hasStudio =
        uiStyleCubit != null ||
        themeCubit != null ||
        bgThemeCubit != null ||
        billStyleCubit != null;

    return BlocConsumer<MoreCubit, MoreState>(
      listenWhen: (a, b) =>
          a.resetStatus != b.resetStatus ||
          a.sampleSeedStatus != b.sampleSeedStatus,
      listener: (context, state) {
        if (state.resetStatus == SubmitStatus.success) onAppReset();
        if (state.resetFailure case final failure?) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.failureMessage(failure))),
          );
        }
        if (state.sampleSeedStatus == SubmitStatus.success) {
          AppHaptics.confirm();
          showSavedMessage(context, l10n.sampleDataLoadedMessage);
        }
        if (state.sampleSeedFailure case final failure?) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.failureMessage(failure))),
          );
        }
      },
      builder: (context, state) {
        final cubit = context.read<MoreCubit>();
        final shop = state.shop.valueOrNull;
        final erasing =
            state.resetStatus == SubmitStatus.submitting ||
            state.resetStatus == SubmitStatus.success;
        final seeding = state.sampleSeedStatus == SubmitStatus.submitting;

        return Stack(
          children: [
            AppScaffold(
              appBar: AppBar(title: Text(l10n.navMore)),
              body: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xs,
                  AppSpacing.lg,
                  shellBottomPadding(context),
                ),
                children: [
                  if (shop != null) ...[
                    _ProfileHero(shop: shop),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  const _BooksStrip(),
                  if (hasStudio) ...[
                    SectionHeader(title: l10n.settingsThemeStudio),
                    _ThemeStudioCard(
                      uiStyleCubit: uiStyleCubit,
                      themeCubit: themeCubit,
                      bgThemeCubit: bgThemeCubit,
                      billStyleCubit: billStyleCubit,
                    ),
                  ],
                  SectionHeader(title: l10n.moreSectionApp),
                  _PreferencesCard(
                    locale: locale,
                    canLoadSampleData: cubit.canLoadSampleData,
                    seeding: seeding,
                    showGallery: kDebugMode,
                    onLanguageTap: () => unawaited(_showLanguageSheet(context)),
                    onSampleTap: () => unawaited(
                      _confirmLoadSample(context, locale.languageCode),
                    ),
                    onVaultTap: () =>
                        unawaited(context.push(AppRoutes.backupVault)),
                    onAuditTap: () =>
                        unawaited(context.push(AppRoutes.auditTrail)),
                    onGalleryTap: () =>
                        unawaited(context.push(AppRoutes.gallery)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _DangerCard(
                    enabled: shop != null,
                    onTap: shop == null
                        ? null
                        : () => unawaited(_confirmReset(context, shop)),
                  ),
                ],
              ),
            ),
            if (erasing) _BusyOverlay(label: l10n.resetInProgress),
            if (seeding) _BusyOverlay(label: l10n.sampleDataLoading),
          ],
        );
      },
    );
  }

  Future<void> _confirmLoadSample(
    BuildContext context,
    String localeCode,
  ) async {
    final l10n = context.l10n;
    final cubit = context.read<MoreCubit>();
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.sampleDataConfirmTitle,
      message: l10n.sampleDataConfirmBody,
      confirmLabel: l10n.sampleDataConfirmAction,
      cancelLabel: l10n.actionCancel,
    );
    if (!confirmed || !context.mounted) return;
    await cubit.loadSampleData(localeCode: localeCode);
    if (!context.mounted) return;
    try {
      await context.read<ShopUpiCubit>().reload();
    } on ProviderNotFoundException {
      // Optional in standalone widget tests.
    }
  }

  /// Two separate confirmations: a plain warning, then typing the shop name.
  Future<void> _confirmReset(BuildContext context, Shop shop) async {
    final l10n = context.l10n;
    final cubit = context.read<MoreCubit>();
    final first = await showConfirmDialog(
      context,
      title: l10n.resetStep1Title,
      message: l10n.resetStep1Body,
      confirmLabel: l10n.actionContinue,
      cancelLabel: l10n.actionCancel,
      isDestructive: true,
    );
    if (!first || !context.mounted) return;
    final second = await showDialog<bool>(
      context: context,
      builder: (_) => _TypeShopNameDialog(shopName: shop.name),
    );
    if (second ?? false) await cubit.eraseAllData();
  }

  Future<void> _showLanguageSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => GlassSheetFrame(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  sheetContext.l10n.languageTitle,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.lg),
                BlocBuilder<LocaleCubit, Locale>(
                  builder: (context, selected) => LanguageOptions(
                    selected: selected,
                    onSelected: (locale) async {
                      await context.read<LocaleCubit>().setLocale(locale);
                      if (sheetContext.mounted) {
                        Navigator.of(sheetContext).pop();
                      }
                    },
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

/// Centered Apple iOS 26 / iCloud Account–style merchant identity hero floating
/// directly over the silky backdrop: glossy circular Ocean Sapphire monogram
/// crest with offline-verified dot, crisp shop title, quiet tap-to-copy contact
/// pills, and balanced `Edit` + `Copy card` glass action pills.
class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.shop});

  final Shop shop;

  Future<void> _copyVisitingCard(BuildContext context) async {
    final p = shop.profile;
    final buf = StringBuffer()..writeln(p.name);
    if (p.ownerName case final owner? when owner.trim().isNotEmpty) {
      buf.writeln(owner.trim());
    }
    if (p.phone case final phone? when phone.trim().isNotEmpty) {
      buf.writeln(ContactText.displayPhone(phone));
    }
    final location = [
      if (p.address != null && p.address!.trim().isNotEmpty) p.address!.trim(),
      if (p.locality != null && p.locality!.trim().isNotEmpty)
        p.locality!.trim(),
    ].join(', ');
    if (location.isNotEmpty) buf.writeln(location);

    AppHaptics.confirm();
    await Clipboard.setData(ClipboardData(text: buf.toString().trimRight()));
    if (!context.mounted) return;
    showSavedMessage(context, context.l10n.shopCardCopied);
  }

  Future<void> _copyPhone(BuildContext context, String phone) async {
    AppHaptics.selection();
    await Clipboard.setData(ClipboardData(text: phone));
    if (!context.mounted) return;
    showSavedMessage(context, context.l10n.phoneCopied);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final l10n = context.l10n;
    final isGlass = context.isLiquidGlass;
    final isLight = theme.brightness == Brightness.light;
    final profile = shop.profile;
    final owner = profile.ownerName?.trim();
    final phone = profile.phone?.trim();
    final locality = profile.locality?.trim();
    final initials = PartyAvatar.initialsOf(shop.name);

    return Column(
      children: [
        // Circular glowing Ocean Sapphire monogram crest with verified badge.
        TactileScale(
          scale: 0.94,
          child: GestureDetector(
            onTap: () {
              AppHaptics.selection();
              unawaited(context.push(AppRoutes.shopProfile));
            },
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // Subtle luminous crystal halo ring.
                Container(
                  width: 74,
                  height: 74,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isGlass
                        ? Colors.white.withValues(alpha: isLight ? 0.42 : 0.08)
                        : scheme.primary.withValues(
                            alpha: isLight ? 0.08 : 0.16,
                          ),
                    border: Border.all(
                      color: isGlass
                          ? Colors.white.withValues(
                              alpha: isLight ? 0.92 : 0.24,
                            )
                          : scheme.primary.withValues(alpha: 0.20),
                      width: 1.2,
                    ),
                  ),
                  child: Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF3B95FF),
                          Color(0xFF005CE6),
                          Color(0xFF003B99),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(
                          alpha: isGlass ? 0.82 : 0.30,
                        ),
                        width: 1.4,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x42005CE6),
                          blurRadius: 18,
                          spreadRadius: -2,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Overhead liquid-crystal dome catch-light.
                        Positioned(
                          top: 3,
                          left: 11,
                          right: 11,
                          height: 22,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: const BorderRadius.all(
                                Radius.circular(999),
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(alpha: 0.46),
                                  Colors.white.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Text(
                          initials,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: AppGradients.onGradient,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Small emerald offline-verified dot perched at bottom-right.
                Positioned(
                  right: 2,
                  bottom: 2,
                  child: Tooltip(
                    message: l10n.badgeOfflineOnly,
                    child: Container(
                      width: 20,
                      height: 20,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: semantic.receivable,
                        border: Border.all(
                          color: isLight
                              ? Colors.white
                              : scheme.surfaceContainerLowest,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        AppIcons.shieldOk,
                        size: 10.5,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md - 2),
        // Centered crisp shop title.
        Text(
          shop.name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        if (owner != null && owner.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            owner,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        if ((phone != null && phone.isNotEmpty) ||
            (locality != null && locality.isNotEmpty)) ...[
          const SizedBox(height: AppSpacing.xs + 2),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.xs + 2,
            runSpacing: AppSpacing.xs,
            children: [
              if (phone != null && phone.isNotEmpty)
                _QuietDetailTag(
                  icon: AppIcons.phone,
                  label: ContactText.displayPhone(phone),
                  onTap: () => unawaited(_copyPhone(context, phone)),
                ),
              if (locality != null && locality.isNotEmpty)
                _QuietDetailTag(icon: AppIcons.mapPin, label: locality),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        // Balanced frosted glass action row: Edit shop, UPI QR, Copy card.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Row(
            children: [
              Expanded(
                child: _HeroActionPill(
                  icon: AppIcons.edit,
                  label: l10n.actionEditProfile,
                  accent: scheme.primary,
                  onTap: () {
                    AppHaptics.selection();
                    unawaited(context.push(AppRoutes.shopProfile));
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: _HeroActionPill(
                  icon: AppIcons.upi,
                  label: l10n.upiQrActionPill,
                  accent: context.semanticColors.receivable,
                  onTap: () {
                    AppHaptics.selection();
                    unawaited(
                      showShopUpiQrSheet(
                        context,
                        shopName: profile.name,
                        shopPhone: profile.phone,
                        shopLocality: profile.locality,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: _HeroActionPill(
                  icon: AppIcons.copy,
                  label: l10n.actionCopyShopCard,
                  accent: scheme.onSurface,
                  onTap: () => unawaited(_copyVisitingCard(context)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuietDetailTag extends StatelessWidget {
  const _QuietDetailTag({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isGlass = context.isLiquidGlass;
    final isLight = theme.brightness == Brightness.light;

    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: isGlass
            ? Colors.white.withValues(alpha: isLight ? 0.44 : 0.08)
            : scheme.surfaceContainerHigh.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: isGlass
              ? Colors.white.withValues(alpha: isLight ? 0.76 : 0.16)
              : scheme.outlineVariant.withValues(alpha: 0.65),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.5, color: scheme.onSurfaceVariant),
          const SizedBox(width: 4.5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return chip;
    return GestureDetector(onTap: onTap, child: chip);
  }
}

class _HeroActionPill extends StatelessWidget {
  const _HeroActionPill({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TactileScale(
      scale: 0.96,
      child: GlassPill(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        onTap: onTap,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: accent),
                const SizedBox(width: 6),
                Text(
                  label,
                  maxLines: 1,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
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

/// Compact 2x2 horizontal glass strip for daily counter books & utilities:
/// Cash book, Daily cash close, Add expense, and standalone Bill calculator.
class _BooksStrip extends StatelessWidget {
  const _BooksStrip();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semanticColors;

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _CompactBookTile(
                  icon: AppIcons.cashBook,
                  tint: semantic.receivable,
                  title: l10n.navCashBook,
                  onTap: () => unawaited(context.push(AppRoutes.cashBook)),
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: _CompactBookTile(
                  icon: AppIcons.dailyClose,
                  tint: scheme.primary,
                  title: l10n.actionDailyClose,
                  onTap: () => unawaited(context.push(AppRoutes.dailyClose)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm + 2),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _CompactBookTile(
                  icon: AppIcons.expense,
                  tint: semantic.payable,
                  title: l10n.quickAddExpense,
                  onTap: () => unawaited(context.push(AppRoutes.expenseNew)),
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: _CompactBookTile(
                  icon: AppIcons.receipt,
                  tint: scheme.secondary,
                  title: l10n.calculatorTitle,
                  onTap: () => unawaited(openStandaloneBillCalculator(context)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CompactBookTile extends StatelessWidget {
  const _CompactBookTile({
    required this.icon,
    required this.tint,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return TactileScale(
      scale: 0.97,
      child: AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 4,
          vertical: AppSpacing.sm + 3,
        ),
        onTap: () {
          AppHaptics.selection();
          onTap();
        },
        child: Row(
          children: [
            IconMedallion(
              icon: icon,
              tint: tint,
              size: 32,
              iconSize: 16,
              filled: true,
            ),
            const SizedBox(width: AppSpacing.sm + 1),
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              AppIcons.chevronRight,
              size: 14,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact Apple Control Center Theme Studio:
/// 1. Sliding `Normal | Liquid Glass` pill switch
/// 2. Sliding `System default | Light | Dark` pill switch
/// 3. 7 glossy circular Apple wallpaper orbs (`Studio`..`Titanium`)
class _ThemeStudioCard extends StatelessWidget {
  const _ThemeStudioCard({
    required this.uiStyleCubit,
    required this.themeCubit,
    required this.bgThemeCubit,
    this.billStyleCubit,
  });

  final UiStyleCubit? uiStyleCubit;
  final ThemeCubit? themeCubit;
  final BgThemeCubit? bgThemeCubit;
  final BillStyleCubit? billStyleCubit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (uiStyleCubit != null) ...[
            _StudioLabel(title: l10n.settingsVisualStyle),
            const SizedBox(height: AppSpacing.xs + 2),
            SlidingGlassSwitch<UiStyle>(
              height: 36,
              selected: uiStyleCubit!.state,
              onChanged: (style) => unawaited(uiStyleCubit!.setUiStyle(style)),
              options: [
                SlidingGlassOption(
                  value: UiStyle.normal,
                  label: l10n.visualStyleNormal,
                  icon: AppIcons.normalStyle,
                ),
                SlidingGlassOption(
                  value: UiStyle.glass,
                  label: l10n.visualStyleGlass,
                  icon: AppIcons.liquidGlass,
                ),
              ],
            ),
          ],
          if (themeCubit != null) ...[
            if (uiStyleCubit != null) const SizedBox(height: AppSpacing.md),
            _StudioLabel(title: l10n.settingsAppearance),
            const SizedBox(height: AppSpacing.xs + 2),
            SlidingGlassSwitch<ThemeMode>(
              height: 36,
              compact: true,
              selected: themeCubit!.state,
              onChanged: (mode) => unawaited(themeCubit!.setThemeMode(mode)),
              options: [
                SlidingGlassOption(
                  value: ThemeMode.system,
                  label: l10n.themeSystem,
                  icon: AppIcons.themeSystem,
                ),
                SlidingGlassOption(
                  value: ThemeMode.light,
                  label: l10n.themeLight,
                  icon: AppIcons.themeLight,
                ),
                SlidingGlassOption(
                  value: ThemeMode.dark,
                  label: l10n.themeDark,
                  icon: AppIcons.themeDark,
                ),
              ],
            ),
          ],
          if (bgThemeCubit != null) ...[
            if (uiStyleCubit != null || themeCubit != null)
              const SizedBox(height: AppSpacing.md),
            _StudioLabel(title: l10n.settingsBackground),
            const SizedBox(height: AppSpacing.xs + 3),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  for (final (i, preset) in AppBgTheme.values.indexed) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.sm),
                    _WallpaperOrbSwatch(
                      preset: preset,
                      label: _bgLabel(context, preset),
                      selected: bgThemeCubit!.state == preset,
                      onTap: () {
                        AppHaptics.selection();
                        unawaited(bgThemeCubit!.setBgTheme(preset));
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (billStyleCubit != null) ...[
            if (uiStyleCubit != null ||
                themeCubit != null ||
                bgThemeCubit != null)
              const SizedBox(height: AppSpacing.md),
            _StudioLabel(title: l10n.billStyleTitle),
            const SizedBox(height: AppSpacing.xs + 2),
            SlidingGlassSwitch<BillTemplateStyle>(
              height: 36,
              compact: true,
              selected: billStyleCubit!.state,
              onChanged: (style) =>
                  unawaited(billStyleCubit!.setBillStyle(style)),
              options: [
                SlidingGlassOption(
                  value: BillTemplateStyle.executive,
                  label: l10n.billStyleExecutive,
                  icon: AppIcons.receipt,
                ),
                SlidingGlassOption(
                  value: BillTemplateStyle.thermal,
                  label: l10n.billStyleThermal,
                  icon: AppIcons.expense,
                ),
                SlidingGlassOption(
                  value: BillTemplateStyle.heritage,
                  label: l10n.billStyleHeritage,
                  icon: AppIcons.creditGiven,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _bgLabel(BuildContext context, AppBgTheme preset) {
    final l10n = context.l10n;
    return switch (preset) {
      AppBgTheme.studio => l10n.bgThemeStudio,
      AppBgTheme.plain => l10n.bgThemePlain,
      AppBgTheme.ocean => l10n.bgThemeOcean,
      AppBgTheme.emerald => l10n.bgThemeEmerald,
      AppBgTheme.sunset => l10n.bgThemeSunset,
      AppBgTheme.iris => l10n.bgThemeIris,
      AppBgTheme.titanium => l10n.bgThemeTitanium,
    };
  }
}

class _StudioLabel extends StatelessWidget {
  const _StudioLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      title,
      style: theme.textTheme.labelMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// Glossy circular Apple iOS wallpaper orb swatch with curved overhead specular
/// dome, glowing primary selection ring, and crisp centered check mark.
class _WallpaperOrbSwatch extends StatelessWidget {
  const _WallpaperOrbSwatch({
    required this.preset,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final AppBgTheme preset;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isLight = theme.brightness == Brightness.light;
    final palette = AppBgThemes.paletteOf(preset);
    final swatchColors = isLight ? palette.swatchLight : palette.swatchDark;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: TactileScale(
        scale: 0.90,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: 50,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: selected ? 1.07 : 1.0,
                  duration: reducedMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  child: Container(
                    width: 42,
                    height: 42,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? scheme.primary
                            : scheme.outlineVariant.withValues(alpha: 0.85),
                        width: selected ? 2.2 : 1.0,
                      ),
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: scheme.primary.withValues(alpha: 0.28),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : null,
                    ),
                    child: ClipOval(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: swatchColors,
                                ),
                              ),
                            ),
                          ),
                          // Overhead crystal marble specular reflection arc.
                          Positioned(
                            top: 2,
                            left: 6,
                            right: 6,
                            height: 14,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(999),
                                ),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.white.withValues(
                                      alpha: isLight ? 0.62 : 0.24,
                                    ),
                                    Colors.white.withValues(alpha: 0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (selected)
                            Container(
                              width: 18,
                              height: 18,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: scheme.primary,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.4,
                                ),
                              ),
                              child: const Icon(
                                AppIcons.check,
                                size: 10.5,
                                color: Colors.white,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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

/// One unified Apple iOS 26 inset grouped card holding Language, Sample Shop
/// Data, Offline Ledger Vault assurance, and the debug Widget Gallery.
class _PreferencesCard extends StatelessWidget {
  const _PreferencesCard({
    required this.locale,
    required this.canLoadSampleData,
    required this.seeding,
    required this.showGallery,
    required this.onLanguageTap,
    required this.onSampleTap,
    required this.onVaultTap,
    required this.onAuditTap,
    required this.onGalleryTap,
  });

  final Locale locale;
  final bool canLoadSampleData;
  final bool seeding;
  final bool showGallery;
  final VoidCallback onLanguageTap;
  final VoidCallback onSampleTap;
  final VoidCallback onVaultTap;
  final VoidCallback onAuditTap;
  final VoidCallback onGalleryTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final isLight = theme.brightness == Brightness.light;
    final isTe = locale == AppLocales.telugu;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _GroupedRow(
            icon: AppIcons.language,
            tint: scheme.primary,
            title: l10n.settingsLanguage,
            subtitle: isTe ? l10n.languageTelugu : l10n.languageEnglish,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(
                      alpha: isLight ? 0.11 : 0.22,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    isTe ? 'తెలుగు' : 'EN',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  AppIcons.chevronRight,
                  size: 15,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
            onTap: onLanguageTap,
          ),
          if (canLoadSampleData) ...[
            const Divider(indent: 58, height: 1),
            _GroupedRow(
              icon: AppIcons.sampleData,
              tint: scheme.secondary,
              title: l10n.sampleDataLoadTitle,
              subtitle: l10n.sampleDataLoadSubtitle,
              trailing: Icon(
                AppIcons.chevronRight,
                size: 15,
                color: scheme.onSurfaceVariant,
              ),
              onTap: seeding ? null : onSampleTap,
            ),
          ],
          const Divider(indent: 58, height: 1),
          _GroupedRow(
            icon: AppIcons.shieldOk,
            tint: semantic.receivable,
            title: l10n.vaultTitle,
            subtitle: l10n.vaultSubtitle,
            trailing: Icon(
              AppIcons.chevronRight,
              size: 15,
              color: scheme.onSurfaceVariant,
            ),
            onTap: onVaultTap,
          ),
          const Divider(indent: 58, height: 1),
          _GroupedRow(
            icon: AppIcons.history,
            tint: scheme.primary,
            title: l10n.auditTitle,
            subtitle: l10n.auditSubtitle,
            trailing: Icon(
              AppIcons.chevronRight,
              size: 15,
              color: scheme.onSurfaceVariant,
            ),
            onTap: onAuditTap,
          ),
          if (showGallery) ...[
            const Divider(indent: 58, height: 1),
            _GroupedRow(
              icon: AppIcons.gallery,
              tint: scheme.primary,
              title: 'Widget gallery (debug)',
              trailing: Icon(
                AppIcons.chevronRight,
                size: 15,
                color: scheme.onSurfaceVariant,
              ),
              onTap: onGalleryTap,
            ),
          ],
        ],
      ),
    );
  }
}

class _GroupedRow extends StatelessWidget {
  const _GroupedRow({
    required this.icon,
    required this.tint,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md + 2,
        vertical: AppSpacing.sm + 4,
      ),
      child: Row(
        children: [
          IconMedallion(icon: icon, tint: tint, size: 32, iconSize: 16),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            trailing!,
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(
      onTap: () {
        AppHaptics.selection();
        onTap!();
      },
      child: content,
    );
  }
}

class _DangerCard extends StatelessWidget {
  const _DangerCard({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return TactileScale(
      enabled: enabled,
      child: AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md + 2,
          vertical: AppSpacing.sm + 4,
        ),
        borderColor: scheme.error.withValues(alpha: 0.28),
        onTap: onTap == null
            ? null
            : () {
                AppHaptics.selection();
                onTap!();
              },
        child: Row(
          children: [
            IconMedallion(
              icon: AppIcons.delete,
              tint: scheme.error,
              size: 32,
              iconSize: 16,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.resetTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    l10n.resetSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              AppIcons.chevronRight,
              size: 15,
              color: scheme.error.withValues(alpha: 0.78),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeShopNameDialog extends StatefulWidget {
  const _TypeShopNameDialog({required this.shopName});

  final String shopName;

  @override
  State<_TypeShopNameDialog> createState() => _TypeShopNameDialogState();
}

class _TypeShopNameDialogState extends State<_TypeShopNameDialog> {
  String _typed = '';

  bool get _matches =>
      ContactText.searchKey(_typed) == ContactText.searchKey(widget.shopName);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(l10n.resetStep2Title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.resetStep2Body(widget.shopName)),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              autofocus: true,
              decoration: InputDecoration(labelText: l10n.shopNameLabel),
              onChanged: (v) => setState(() => _typed = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: _matches ? () => Navigator.of(context).pop(true) : null,
          child: Text(l10n.actionEraseEverything),
        ),
      ],
    );
  }
}

class _BusyOverlay extends StatelessWidget {
  const _BusyOverlay({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Positioned.fill(
      child: ColoredBox(
        color: theme.colorScheme.scrim.withValues(alpha: 0.5),
        child: Center(
          child: AppCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: AppSpacing.lg),
                Text(label, style: theme.textTheme.titleMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
