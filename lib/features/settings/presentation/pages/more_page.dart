import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_khata/app/localization/locale_cubit.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/app/theme/theme_cubit.dart';
import 'package:smart_khata/app/theme/ui_style_cubit.dart';
import 'package:smart_khata/core/domain/contact_text.dart';
import 'package:smart_khata/core/errors/load_state.dart';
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

/// The More tab (WF-080): shop profile, visual style switch (Normal / Liquid
/// Glass), appearance mode, language, shop books, offline sample data loader,
/// and guarded "Reset app data" (ADR-022).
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.watch<LocaleCubit>().state;
    final themeCubit = _maybeThemeCubit(context);
    final uiStyleCubit = _maybeUiStyleCubit(context);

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
                  if (shop != null) _ShopCard(shop: shop),
                  if (uiStyleCubit != null) ...[
                    SectionHeader(title: l10n.settingsVisualStyle),
                    _VisualStyleSwitcher(
                      selected: uiStyleCubit.state,
                      onChanged: (style) =>
                          unawaited(uiStyleCubit.setUiStyle(style)),
                    ),
                  ],
                  SectionHeader(
                    title: l10n.moreSectionApp,
                    padding: const EdgeInsets.only(
                      top: AppSpacing.md,
                      bottom: AppSpacing.xs,
                    ),
                  ),
                  _Group(
                    children: [
                      _Row(
                        icon: AppIcons.language,
                        title: l10n.settingsLanguage,
                        subtitle: locale == AppLocales.telugu
                            ? l10n.languageTelugu
                            : l10n.languageEnglish,
                        onTap: () => unawaited(_showLanguageSheet(context)),
                      ),
                      if (themeCubit != null)
                        _Row(
                          icon: switch (themeCubit.state) {
                            ThemeMode.light => AppIcons.themeLight,
                            ThemeMode.dark => AppIcons.themeDark,
                            ThemeMode.system => AppIcons.themeSystem,
                          },
                          title: l10n.settingsAppearance,
                          subtitle: switch (themeCubit.state) {
                            ThemeMode.light => l10n.themeLight,
                            ThemeMode.dark => l10n.themeDark,
                            ThemeMode.system => l10n.themeSystem,
                          },
                          onTap: () => unawaited(
                            _showThemeSheet(context, themeCubit),
                          ),
                        ),
                      if (cubit.canLoadSampleData)
                        _Row(
                          icon: AppIcons.sampleData,
                          title: l10n.sampleDataLoadTitle,
                          subtitle: l10n.sampleDataLoadSubtitle,
                          onTap: seeding
                              ? null
                              : () => unawaited(
                                  _confirmLoadSample(
                                    context,
                                    locale.languageCode,
                                  ),
                                ),
                        ),
                      _Row(
                        icon: AppIcons.shieldOk,
                        title: l10n.moreVaultTitle,
                        subtitle: l10n.moreVaultSubtitle,
                      ),
                      if (kDebugMode)
                        _Row(
                          icon: AppIcons.gallery,
                          title: 'Widget gallery (debug)',
                          onTap: () => context.push(AppRoutes.gallery),
                        ),
                    ],
                  ),
                  SectionHeader(
                    title: l10n.moreSectionBooks,
                    padding: const EdgeInsets.only(
                      top: AppSpacing.md,
                      bottom: AppSpacing.xs,
                    ),
                  ),
                  _Group(
                    children: [
                      _Row(
                        icon: AppIcons.cashBook,
                        title: l10n.navCashBook,
                        subtitle: l10n.navCashBookSubtitle,
                        onTap: () => context.push(AppRoutes.cashBook),
                      ),
                      _Row(
                        icon: AppIcons.dailyClose,
                        title: l10n.actionDailyClose,
                        subtitle: l10n.actionDailyCloseSubtitle,
                        onTap: () => context.push(AppRoutes.dailyClose),
                      ),
                    ],
                  ),
                  SectionHeader(
                    title: l10n.moreSectionShop,
                    padding: const EdgeInsets.only(
                      top: AppSpacing.md,
                      bottom: AppSpacing.xs,
                    ),
                  ),
                  _Group(
                    children: [
                      _Row(
                        icon: AppIcons.shop,
                        title: l10n.shopProfileTitle,
                        onTap: () => context.push(AppRoutes.shopProfile),
                      ),
                    ],
                  ),
                  SectionHeader(
                    title: l10n.moreSectionDanger,
                    padding: const EdgeInsets.only(
                      top: AppSpacing.md,
                      bottom: AppSpacing.xs,
                    ),
                  ),
                  _Group(
                    children: [
                      _Row(
                        icon: AppIcons.delete,
                        title: l10n.resetTitle,
                        subtitle: l10n.resetSubtitle,
                        isDestructive: true,
                        onTap: shop == null
                            ? null
                            : () => unawaited(_confirmReset(context, shop)),
                      ),
                    ],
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

  Future<void> _showThemeSheet(BuildContext context, ThemeCubit cubit) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final l10n = sheetContext.l10n;
        final scheme = Theme.of(sheetContext).colorScheme;
        final options = [
          (ThemeMode.system, AppIcons.themeSystem, l10n.themeSystem),
          (ThemeMode.light, AppIcons.themeLight, l10n.themeLight),
          (ThemeMode.dark, AppIcons.themeDark, l10n.themeDark),
        ];
        return GlassSheetFrame(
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.settingsAppearance,
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, (mode, icon, label))
                            in options.indexed) ...[
                          if (i > 0) const Divider(),
                          ListTile(
                            leading: IconMedallion(
                              icon: icon,
                              tint: cubit.state == mode
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                              size: 32,
                              iconSize: AppSizes.iconSm,
                              filled: cubit.state == mode,
                            ),
                            title: Text(label),
                            trailing: cubit.state == mode
                                ? Icon(
                                    AppIcons.check,
                                    size: AppSizes.iconSm,
                                    color: scheme.primary,
                                  )
                                : null,
                            onTap: () {
                              AppHaptics.selection();
                              unawaited(cubit.setThemeMode(mode));
                              Navigator.of(sheetContext).pop();
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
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

/// Interactive two-card Visual Style selector letting the user switch anytime
/// between **Normal** (solid crisp cards) and **Liquid Glass** (iPhone-style
/// frosted glass surfaces and floating dock).
class _VisualStyleSwitcher extends StatelessWidget {
  const _VisualStyleSwitcher({
    required this.selected,
    required this.onChanged,
  });

  final UiStyle selected;
  final ValueChanged<UiStyle> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StyleOptionCard(
              icon: AppIcons.normalStyle,
              title: l10n.visualStyleNormal,
              subtitle: l10n.visualStyleNormalHint,
              selected: selected == UiStyle.normal,
              onTap: () {
                AppHaptics.selection();
                onChanged(UiStyle.normal);
              },
            ),
          ),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: _StyleOptionCard(
              icon: AppIcons.liquidGlass,
              title: l10n.visualStyleGlass,
              subtitle: l10n.visualStyleGlassHint,
              selected: selected == UiStyle.glass,
              onTap: () {
                AppHaptics.selection();
                onChanged(UiStyle.glass);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StyleOptionCard extends StatelessWidget {
  const _StyleOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: TactileScale(
        child: AppCard(
          onTap: onTap,
          borderColor: selected ? scheme.primary : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconMedallion(
                    icon: icon,
                    tint: selected ? scheme.primary : scheme.onSurfaceVariant,
                    size: 34,
                    iconSize: 17,
                    filled: selected,
                  ),
                  const Spacer(),
                  if (selected)
                    Icon(
                      AppIcons.checkCircle,
                      size: 18,
                      color: scheme.primary,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: selected ? scheme.primary : scheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({required this.shop});

  final Shop shop;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final phone = shop.profile.phone;
    return AppCard(
      onTap: () {
        AppHaptics.selection();
        unawaited(context.push(AppRoutes.shopProfile));
      },
      child: Row(
        children: [
          IconMedallion(
            icon: AppIcons.shop,
            tint: scheme.primary,
            size: 40,
            iconSize: AppSizes.iconMd,
            filled: true,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(shop.name, style: theme.textTheme.titleMedium),
                if (shop.profile.ownerName case final owner?)
                  Text(
                    owner,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                if (phone != null)
                  Text(
                    ContactText.displayPhone(phone),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          Icon(
            AppIcons.chevronRight,
            size: AppSizes.iconSm,
            color: scheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0)
              const Divider(indent: AppSpacing.xxxl + AppSpacing.md),
            child,
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tint = isDestructive ? scheme.error : scheme.primary;
    return ListTile(
      leading: IconMedallion(
        icon: icon,
        tint: tint,
        size: 34,
        iconSize: AppSizes.iconSm,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isDestructive ? scheme.error : scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: onTap == null
          ? null
          : Icon(
              AppIcons.chevronRight,
              size: AppSizes.iconSm,
              color: scheme.onSurfaceVariant,
            ),
      onTap: onTap == null
          ? null
          : () {
              AppHaptics.selection();
              onTap!();
            },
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
