import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/date_time/shop_time_zone.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/app_buttons.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/khata_book_card.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/money_text.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';
import 'package:smart_khata/features/dashboard/domain/dashboard.dart';
import 'package:smart_khata/features/dashboard/presentation/home_cubit.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';

/// WF-010: Home Dashboard — Precision Merchant Ledger command center.
///
/// Customer receivables and supplier payables are strictly separate and never
/// combined; there is no profit calculation in V1 (PRD 9.5).
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.watch<HomeCubit>().state;
    return AppScaffold(
      body: switch (state) {
        Loading() => const SafeArea(child: LoadingView()),
        LoadFailed() => SafeArea(
          child: ErrorView(
            message: l10n.errorLoadFailed,
            onRetry: context.read<HomeCubit>().retry,
          ),
        ),
        Loaded(value: final summary) => _Dashboard(summary: summary),
      },
    );
  }
}

class _Dashboard extends StatefulWidget {
  const _Dashboard({required this.summary});

  final DashboardSummary summary;

  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  bool _hideBalances = false;

  void _togglePrivacy() {
    AppHaptics.selection();
    setState(() => _hideBalances = !_hideBalances);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final summary = widget.summary;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          shellBottomPadding(context),
        ),
        children: [
          _HeroHeader(
            summary: summary,
            hideBalances: _hideBalances,
            onTogglePrivacy: _togglePrivacy,
          ),
          if (summary.overdueCount > 0) ...[
            const SizedBox(height: AppSpacing.sm + 2),
            _OverdueAlertStrip(
              count: summary.overdueCount,
              total: summary.overdueTotal,
              hideBalances: _hideBalances,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          const _QuickActionDeck(),
          const SizedBox(height: AppSpacing.md),
          if (summary.hasNoParties)
            const _FirstRunCard()
          else ...[
            SectionHeader(
              title: l10n.homeToday,
              padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
            ),
            _TodayLedgerPulse(summary: summary),
          ],
          SectionHeader(
            title: l10n.homeRecentActivity,
            actionLabel: summary.hasNoParties ? null : l10n.homeSeeAll,
            onAction: () => context.go(AppRoutes.parties),
          ),
          _RecentActivity(items: summary.recent),
        ],
      ),
    );
  }
}

/// Clean shop bar with counter privacy toggle + signature bound Bahi-Khata
/// ledger book card with separate Customer & Supplier totals and Cash Drawer.
class _HeroHeader extends StatelessWidget {
  const _HeroHeader({
    required this.summary,
    required this.hideBalances,
    required this.onTogglePrivacy,
  });

  final DashboardSummary summary;
  final bool hideBalances;
  final VoidCallback onTogglePrivacy;

  static const String _masked = '₹ •••••';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final today = summary.today;
    final dateText = DateFormat.MMMEd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(DateTime.utc(today.year, today.month, today.day));

    String? advanceNote(Money advance) {
      if (advance.isZero) return null;
      return l10n.homeAdvanceNote(
        hideBalances ? _masked : MoneyFormatter.format(advance),
      );
    }

    final customers = summary.customers;
    final suppliers = summary.suppliers;
    final customersOwe = hideBalances
        ? _masked
        : MoneyFormatter.format(customers.owed);
    final youOwe = hideBalances
        ? _masked
        : MoneyFormatter.format(suppliers.owed);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              IconMedallion(
                icon: AppIcons.shop,
                tint: scheme.primary,
                size: 36,
                iconSize: AppSizes.iconSm + 2,
                filled: true,
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        summary.shopName,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.xs + 2,
                      children: [
                        GlassPill(
                          child: Text(
                            dateText,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Tooltip(
                          message: hideBalances
                              ? l10n.tooltipShowBalances
                              : l10n.tooltipHideBalances,
                          child: GlassPill(
                            padding: const EdgeInsets.all(AppSpacing.xs + 3),
                            onTap: onTogglePrivacy,
                            child: Icon(
                              hideBalances ? AppIcons.eyeOff : AppIcons.eye,
                              size: AppSizes.iconSm,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        KhataBookCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    AppIcons.creditGiven,
                    size: 13,
                    color: Color(0xFF93C5FD),
                  ),
                  const SizedBox(width: AppSpacing.xs + 1),
                  Expanded(
                    child: Text(
                      l10n.khataBookLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppGradients.onGradientMuted,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: GlassTile(
                        icon: AppIcons.receivable,
                        accentColor: const Color(0xFF34D399),
                        label: l10n.homeCustomersOweYou,
                        value: customersOwe,
                        footnote: advanceNote(customers.advance),
                        semanticsLabel: l10n.amountSemantics(
                          l10n.homeCustomersOweYou,
                          MoneyFormatter.format(customers.owed),
                        ),
                        onTap: () => context.go(
                          AppRoutes.partiesFor(PartyRole.customer),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: GlassTile(
                        icon: AppIcons.payable,
                        accentColor: const Color(0xFFFB7185),
                        label: l10n.homeYouOweSuppliers,
                        value: youOwe,
                        footnote: advanceNote(suppliers.advance),
                        semanticsLabel: l10n.amountSemantics(
                          l10n.homeYouOweSuppliers,
                          MoneyFormatter.format(suppliers.owed),
                        ),
                        onTap: () => context.go(
                          AppRoutes.partiesFor(PartyRole.supplier),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _CashDrawerStrip(
                cashBalance: summary.cashBalance,
                bankBalance: summary.bankBalance,
                hideBalances: hideBalances,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Actionable overdue customer bills strip routing directly into Aging.
class _OverdueAlertStrip extends StatelessWidget {
  const _OverdueAlertStrip({
    required this.count,
    required this.total,
    required this.hideBalances,
  });

  final int count;
  final Money total;
  final bool hideBalances;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final isGlass = context.isLiquidGlass;
    final rowContent = Row(
      children: [
        Icon(
          AppIcons.clock,
          size: AppSizes.iconSm,
          color: semantic.warning,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          flex: 3,
          child: Text(
            l10n.homeOverdueTitle(count),
            style: theme.textTheme.labelLarge?.copyWith(
              color: scheme.onTertiaryContainer,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          flex: 2,
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                hideBalances ? '₹ •••••' : MoneyFormatter.format(total),
                style: AppTheme.amountStyle(
                  theme.textTheme.labelLarge,
                )?.copyWith(color: semantic.warning),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Icon(
          AppIcons.chevronRight,
          size: AppSizes.iconXs,
          color: semantic.warning,
        ),
      ],
    );

    void openReports() {
      AppHaptics.selection();
      context.go(AppRoutes.reports);
    }

    return TactileScale(
      child: isGlass
          ? GlassSurface(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              tintColor: AppColors.brandAmberBright,
              borderColor: semantic.warning.withValues(alpha: 0.45),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md + 2,
                vertical: AppSpacing.sm + 2,
              ),
              onTap: openReports,
              child: rowContent,
            )
          : AppCard(
              color: scheme.tertiaryContainer.withValues(alpha: 0.65),
              borderColor: semantic.warning.withValues(alpha: 0.35),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm + 1,
              ),
              onTap: openReports,
              child: rowContent,
            ),
    );
  }
}

/// Live derived Cash & Bank balance ribbon embedded cleanly in the header.
class _CashDrawerStrip extends StatelessWidget {
  const _CashDrawerStrip({
    required this.cashBalance,
    required this.bankBalance,
    required this.hideBalances,
  });

  final Money cashBalance;
  final Money bankBalance;
  final bool hideBalances;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final isGlass = context.isLiquidGlass;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () {
          AppHaptics.selection();
          unawaited(context.push(AppRoutes.cashBook));
        },
        borderRadius: AppRadius.control,
        child: Ink(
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
                : AppGradients.onGradient.withValues(alpha: 0.08),
            borderRadius: AppRadius.control,
            border: Border.all(
              color: AppGradients.onGradient.withValues(
                alpha: isGlass ? 0.34 : 0.14,
              ),
              width: isGlass ? 1.1 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      AppIcons.cashBook,
                      size: AppSizes.iconXs,
                      color: AppGradients.onGradientMuted,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      flex: 3,
                      child: Text(
                        l10n.homeCashInDrawer,
                        style: text.labelMedium?.copyWith(
                          color: AppGradients.onGradientMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      flex: 2,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            hideBalances
                                ? '₹ •••••'
                                : MoneyFormatter.format(cashBalance),
                            style: AppTheme.amountStyle(
                              text.titleSmall,
                            )?.copyWith(color: AppGradients.onGradient),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    const Icon(
                      AppIcons.chevronRight,
                      size: AppSizes.iconXs,
                      color: AppGradients.onGradientMuted,
                    ),
                  ],
                ),
                if (!bankBalance.isZero) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      const Icon(
                        AppIcons.bank,
                        size: AppSizes.iconXs,
                        color: AppGradients.onGradientMuted,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        flex: 3,
                        child: Text(
                          l10n.homeBankAndUpi,
                          style: text.labelSmall?.copyWith(
                            color: AppGradients.onGradientMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        flex: 2,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              hideBalances
                                  ? '₹ •••••'
                                  : MoneyFormatter.format(bankBalance),
                              style: AppTheme.amountStyle(
                                text.labelMedium,
                              )?.copyWith(color: AppGradients.onGradientMuted),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs + AppSizes.iconXs),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// High-frequency daily actions in one crisp hairline ledger sheet, with
/// distinct semantic tints so counter actions are instantly recognizable.
class _QuickActionDeck extends StatelessWidget {
  const _QuickActionDeck();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semanticColors;

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: CircleAction(
              icon: AppIcons.creditGiven,
              label: l10n.actionGiveCredit,
              color: scheme.primary,
              onTap: () =>
                  context.push(AppRoutes.entry(EntryType.customerCredit)),
            ),
          ),
          Expanded(
            child: CircleAction(
              icon: AppIcons.moneyIn,
              label: l10n.actionReceivePayment,
              color: semantic.receivable,
              onTap: () =>
                  context.push(AppRoutes.entry(EntryType.customerPayment)),
            ),
          ),
          Expanded(
            child: CircleAction(
              icon: AppIcons.supplierPurchase,
              label: l10n.actionAddPurchase,
              color: scheme.secondary,
              onTap: () =>
                  context.push(AppRoutes.entry(EntryType.supplierPurchase)),
            ),
          ),
          Expanded(
            child: CircleAction(
              icon: AppIcons.moneyOut,
              label: l10n.actionPaySupplier,
              color: semantic.payable,
              onTap: () =>
                  context.push(AppRoutes.entry(EntryType.supplierPayment)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Today's figures in a single crisp three-column ledger strip.
class _TodayLedgerPulse extends StatelessWidget {
  const _TodayLedgerPulse({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semanticColors;
    final divider = VerticalDivider(
      width: AppSpacing.lg,
      color: scheme.outlineVariant,
    );

    return AppCard(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: StatTile(
                icon: AppIcons.creditGiven,
                label: l10n.todayCredit,
                amount: summary.todayCredit,
                tint: scheme.primary,
              ),
            ),
            divider,
            Expanded(
              child: StatTile(
                icon: AppIcons.moneyIn,
                label: l10n.todayCollected,
                amount: summary.todayCollections,
                tint: semantic.receivable,
              ),
            ),
            divider,
            Expanded(
              child: StatTile(
                icon: AppIcons.expense,
                label: l10n.todayExpenses,
                amount: summary.todayExpenses,
                tint: semantic.payable,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// First-run onboarding card shown when the shop has no parties yet.
class _FirstRunCard extends StatelessWidget {
  const _FirstRunCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm + AppSpacing.xxs),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: AppRadius.control,
                ),
                child: Icon(
                  AppIcons.addCustomer,
                  color: scheme.onPrimaryContainer,
                  size: AppSizes.iconMd,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.homeEmptyTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      l10n.homeEmptyBody,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppPrimaryButton(
            label: l10n.actionAddCustomer,
            icon: AppIcons.addCustomer,
            onPressed: () =>
                context.push(AppRoutes.partyNewFor(PartyRole.customer)),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSecondaryButton(
            label: l10n.actionAddSupplier,
            icon: AppIcons.addSupplier,
            onPressed: () =>
                context.push(AppRoutes.partyNewFor(PartyRole.supplier)),
          ),
        ],
      ),
    );
  }
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity({required this.items});

  final List<ActivityItem> items;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    if (items.isEmpty) {
      return AppCard(
        child: Row(
          children: [
            Icon(
              AppIcons.history,
              size: AppSizes.iconMd,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                l10n.homeNoActivity,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }
    final locale = Localizations.localeOf(context).toLanguageTag();
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        children: [
          for (final (index, item) in items.indexed) ...[
            if (index > 0)
              const Divider(
                indent: AppSpacing.md + 34 + AppSpacing.md,
                endIndent: AppSpacing.md,
              ),
            _ActivityRow(item: item, locale: locale),
          ],
        ],
      ),
    );
  }
}

/// One recent ledger event. Displays the exact transaction type and semantic
/// flow colour — fixing the prior bug where negative payment entries were
/// mislabelled as "Customer advance".
class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.item, required this.locale});

  final ActivityItem item;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final day = BusinessDate.fromInstant(
      item.effectiveAt,
      ShopTimeZone.resolve(ShopTimeZone.defaultName),
    );
    final date = DateFormat.MMMd(
      locale,
    ).format(DateTime.utc(day.year, day.month, day.day));
    final color = transactionColor(context, item.type);
    final isCharge = item.signedAmount.isPositive;
    final prefix = switch (item.type) {
      TransactionType.customerPayment || TransactionType.supplierPayment => '−',
      TransactionType.customerCredit ||
      TransactionType.supplierPurchase ||
      TransactionType.openingBalance => isCharge ? '+' : '−',
      _ => isCharge ? '+' : '−',
    };

    return InkWell(
      onTap: () {
        AppHaptics.selection();
        unawaited(context.push(AppRoutes.partyDetail(item.partyId)));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 2,
        ),
        child: Row(
          children: [
            TransactionIconBadge(type: item.type),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.partyName, style: theme.textTheme.titleSmall),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    l10n.transactionLabel(item.type),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      '$prefix${MoneyFormatter.format(item.signedAmount.abs())}',
                      textAlign: TextAlign.end,
                      style: AppTheme.amountStyle(
                        theme.textTheme.titleSmall,
                      )?.copyWith(color: color),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    date,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
