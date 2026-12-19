import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/app/router/quick_add_sheet.dart';
import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/date_time/shop_time_zone.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/app_buttons.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/dialogs.dart';
import 'package:smart_khata/core/widgets/khata_book_card.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/money_text.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/core/widgets/swipe_action_tile.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';
import 'package:smart_khata/features/backup/domain/backup_vault.dart';
import 'package:smart_khata/features/dashboard/domain/dashboard.dart';
import 'package:smart_khata/features/dashboard/presentation/home_cubit.dart';
import 'package:smart_khata/features/dashboard/presentation/widgets/business_pulse_chart.dart';
import 'package:smart_khata/features/dashboard/presentation/widgets/needs_attention_carousel.dart';
import 'package:smart_khata/features/dashboard/presentation/widgets/party_spotlight_sheet.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/ledger/presentation/transaction_detail_sheet.dart';
import 'package:smart_khata/features/parties/domain/party_repository.dart';
import 'package:smart_khata/features/shop/presentation/widgets/shop_upi_qr_sheet.dart';

enum _ActivityFilter { all, credit, payments, purchases, expenses }

/// WF-010: Kirana Business Command Center — sculpted Bahi-Khata pass,
/// frameless floating counter orbs, actionable Needs Attention snap deck,
/// interactive 7-day Business Pulse chart, and filterable recent ledger.
///
/// Customer receivables and supplier payables are strictly separate and never
/// combined; there is no profit calculation in V1 (PRD 9.5).
class HomePage extends StatelessWidget {
  const HomePage({
    this.parties,
    this.ledger,
    this.vault,
    this.newOperationId,
    super.key,
  });

  /// Optional repository powering the top-bar Spotlight Quick-Find sheet.
  final PartyRepository? parties;

  /// Optional ledger repository powering direct thermal receipt inspection
  /// when swiping or long-pressing a Recent Activity row.
  final LedgerRepository? ledger;

  /// Optional vault repository enabling Universal Counter Search across
  /// UTRs, voucher codes, notes, and rupee amounts.
  final BackupVaultRepository? vault;
  final String Function()? newOperationId;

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
        Loaded(value: final summary) => _Dashboard(
          summary: summary,
          parties: parties,
          ledger: ledger,
          vault: vault,
          newOperationId: newOperationId,
        ),
      },
    );
  }
}

class _Dashboard extends StatefulWidget {
  const _Dashboard({
    required this.summary,
    this.parties,
    this.ledger,
    this.vault,
    this.newOperationId,
  });

  final DashboardSummary summary;
  final PartyRepository? parties;
  final LedgerRepository? ledger;
  final BackupVaultRepository? vault;
  final String Function()? newOperationId;

  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  bool _hideBalances = false;
  _ActivityFilter _activityFilter = _ActivityFilter.all;

  void _togglePrivacy() {
    AppHaptics.selection();
    setState(() => _hideBalances = !_hideBalances);
  }

  Future<void> _refresh() async {
    AppHaptics.selection();
    context.read<HomeCubit>().retry();
    await Future<void>.delayed(const Duration(milliseconds: 220));
  }

  Future<void> _openReceipt(BuildContext context, String transactionId) async {
    final ledger = widget.ledger;
    final opId = widget.newOperationId;
    if (ledger == null || opId == null || transactionId.isEmpty) return;
    AppHaptics.light();
    final reversed = await showTransactionDetailSheet(
      context,
      transactionId: transactionId,
      ledger: ledger,
      reverseTransaction: ReverseTransaction(ledger),
      operationId: opId(),
    );
    if (reversed && context.mounted) {
      showSavedMessage(context, context.l10n.reverseSaved);
    }
  }

  List<ActivityItem> _filteredActivity(List<ActivityItem> items) {
    return switch (_activityFilter) {
      _ActivityFilter.all => items,
      _ActivityFilter.credit => [
        for (final item in items)
          if (item.type == TransactionType.customerCredit) item,
      ],
      _ActivityFilter.payments => [
        for (final item in items)
          if (item.type == TransactionType.customerPayment ||
              item.type == TransactionType.supplierPayment)
            item,
      ],
      _ActivityFilter.purchases => [
        for (final item in items)
          if (item.type == TransactionType.supplierPurchase) item,
      ],
      _ActivityFilter.expenses => [
        for (final item in items)
          if (item.isExpense || item.type == TransactionType.expense) item,
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final summary = widget.summary;
    final canOpenReceipt =
        widget.ledger != null && widget.newOperationId != null;
    final filteredRecent = _filteredActivity(summary.recent);

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            top: AppSpacing.sm,
            bottom: shellBottomPadding(context),
          ),
          children: [
            // 1. Top bar + Sculpted Bahi-Khata Pass.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: _HeroSection(
                summary: summary,
                hideBalances: _hideBalances,
                onTogglePrivacy: _togglePrivacy,
                onOpenSpotlight: widget.parties == null
                    ? null
                    : () {
                        AppHaptics.selection();
                        unawaited(
                          showPartySpotlightSheet(
                            context,
                            parties: widget.parties!,
                            vault: widget.vault,
                            onOpenTransaction: canOpenReceipt
                                ? (txId) =>
                                      unawaited(_openReceipt(context, txId))
                                : null,
                          ),
                        );
                      },
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            // 2. Frameless floating counter actions + quick tool pills.
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: _FloatingCounterDeck(),
            ),
            // 3. Edge-to-edge actionable priority follow-up carousel.
            if (summary.alerts.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              NeedsAttentionCarousel(
                shopName: summary.shopName,
                alerts: summary.alerts,
                privacyHidden: _hideBalances,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            // 4. First-run onboarding or Interactive 7-day Business Pulse.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: summary.hasNoParties
                  ? const _FirstRunCard()
                  : BusinessPulseCard(
                      summary: summary,
                      privacyHidden: _hideBalances,
                    ),
            ),
            const SizedBox(height: AppSpacing.md),
            // 5. Filterable Recent Activity feed.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: SectionHeader(
                title: l10n.homeRecentActivity,
                actionLabel: summary.hasNoParties ? null : l10n.homeSeeAll,
                onAction: () => context.go(AppRoutes.parties),
                padding: const EdgeInsets.only(
                  top: AppSpacing.xs,
                  bottom: AppSpacing.xs + 2,
                ),
              ),
            ),
            if (summary.recent.isNotEmpty) ...[
              _ActivityFilterStrip(
                selected: _activityFilter,
                onSelected: (next) {
                  AppHaptics.selection();
                  setState(() => _activityFilter = next);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: _RecentActivity(
                items: filteredRecent,
                hasAnyItems: summary.recent.isNotEmpty,
                hideBalances: _hideBalances,
                onOpenReceipt: canOpenReceipt
                    ? (txId) => unawaited(_openReceipt(context, txId))
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Top header bar (shop crest + live drawer status + Search + Privacy) above
/// the sculptural double-tap-to-mask Bahi-Khata ledger pass.
class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.summary,
    required this.hideBalances,
    required this.onTogglePrivacy,
    this.onOpenSpotlight,
  });

  final DashboardSummary summary;
  final bool hideBalances;
  final VoidCallback onTogglePrivacy;
  final VoidCallback? onOpenSpotlight;

  static const String _masked = '₹ •••••';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = DateFormat.MMMEd(locale).format(
      DateTime(summary.today.year, summary.today.month, summary.today.day),
    );

    final customersOwed = hideBalances
        ? _masked
        : MoneyFormatter.format(summary.customers.owed);
    final suppliersOwed = hideBalances
        ? _masked
        : MoneyFormatter.format(summary.suppliers.owed);
    final cashText = hideBalances
        ? _masked
        : MoneyFormatter.format(summary.cashBalance);
    final bankText = hideBalances
        ? _masked
        : MoneyFormatter.format(summary.bankBalance);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Row 1: Shop Identity + Search & Privacy orbs.
        Row(
          children: [
            _ShopCrest(name: summary.shopName),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summary.shopName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.25,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        date,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.15,
                        ),
                      ),
                      _DrawerStatusChip(
                        closing: summary.todayClosing,
                        hideBalances: hideBalances,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (onOpenSpotlight != null) ...[
              _TopCircleButton(
                icon: AppIcons.search,
                tooltip: l10n.spotlightTooltip,
                onTap: onOpenSpotlight!,
              ),
              const SizedBox(width: 8),
            ],
            _TopCircleButton(
              icon: AppIcons.upi,
              tooltip: l10n.upiQrTitle,
              onTap: () => unawaited(
                showShopUpiQrSheet(
                  context,
                  shopName: summary.shopName,
                ),
              ),
            ),
            const SizedBox(width: 8),
            _TopCircleButton(
              icon: hideBalances ? AppIcons.eyeOff : AppIcons.eye,
              tooltip: hideBalances
                  ? l10n.tooltipShowBalances
                  : l10n.tooltipHideBalances,
              active: hideBalances,
              onTap: onTogglePrivacy,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        // Row 2: Sculpted Stitched Bahi-Khata Ledger Pass (zero nested boxes).
        GestureDetector(
          onDoubleTap: onTogglePrivacy,
          child: KhataBookCard(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Side-by-side Customer Receivables & Supplier Payables.
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _LedgerColumn(
                          icon: AppIcons.receivable,
                          iconColor: const Color(0xFF6EF5C0),
                          label: l10n.homeCustomersOweYou,
                          amount: customersOwed,
                          subtext: l10n.homeHeroPartiesDue(
                            summary.customers.accountsWithDues,
                          ),
                          advanceText: summary.customers.advance.isPositive
                              ? (hideBalances
                                    ? l10n.homeAdvanceNote(_masked)
                                    : l10n.homeAdvanceNote(
                                        MoneyFormatter.format(
                                          summary.customers.advance,
                                        ),
                                      ))
                              : null,
                          onTap: () {
                            AppHaptics.light();
                            context.go(
                              AppRoutes.partiesFor(PartyRole.customer),
                            );
                          },
                        ),
                      ),
                      Container(
                        width: 1,
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                      Expanded(
                        child: _LedgerColumn(
                          icon: AppIcons.payable,
                          iconColor: const Color(0xFFFFA0AA),
                          label: l10n.homeYouOweSuppliers,
                          amount: suppliersOwed,
                          subtext: l10n.homeHeroPartiesDue(
                            summary.suppliers.accountsWithDues,
                          ),
                          advanceText: summary.suppliers.advance.isPositive
                              ? (hideBalances
                                    ? l10n.homeAdvanceNote(_masked)
                                    : l10n.homeAdvanceNote(
                                        MoneyFormatter.format(
                                          summary.suppliers.advance,
                                        ),
                                      ))
                              : null,
                          onTap: () {
                            AppHaptics.light();
                            context.go(
                              AppRoutes.partiesFor(PartyRole.supplier),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // Integrated frosted Cash & Bank footer dock.
                InkWell(
                  onTap: () {
                    AppHaptics.light();
                    unawaited(context.push(AppRoutes.cashBook));
                  },
                  borderRadius: AppRadius.control,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.13),
                      borderRadius: AppRadius.control,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.20),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _FooterAccountPill(
                            icon: AppIcons.cashBook,
                            label: l10n.homeHeroCashLabel,
                            amount: cashText,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 22,
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                        Expanded(
                          child: _FooterAccountPill(
                            icon: AppIcons.bank,
                            label: l10n.homeHeroBankLabel,
                            amount: bankText,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            AppIcons.chevronRight,
                            size: 14,
                            color: Colors.white.withValues(alpha: 0.94),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (summary.overdueCount > 0 ||
                    summary.supplierOverdueCount > 0) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (summary.overdueCount > 0)
                        _HeroAlertTag(
                          dotColor: const Color(0xFFFFCC66),
                          label:
                              '${l10n.homeOverdueTitle(summary.overdueCount)}  '
                              '${hideBalances ? _masked : MoneyFormatter.format(summary.overdueTotal)}',
                          onTap: () {
                            AppHaptics.light();
                            context.go(AppRoutes.reportsFor('aging'));
                          },
                        ),
                      if (summary.supplierOverdueCount > 0)
                        _HeroAlertTag(
                          dotColor: semantic.payable.withValues(alpha: 0.95),
                          label:
                              '${l10n.homeAlertBillsCount(summary.supplierOverdueCount)}  '
                              '${hideBalances ? _masked : MoneyFormatter.format(summary.supplierOverdueTotal)}',
                          onTap: () {
                            AppHaptics.light();
                            context.go(
                              AppRoutes.partiesFor(PartyRole.supplier),
                            );
                          },
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ShopCrest extends StatelessWidget {
  const _ShopCrest({required this.name});

  final String name;

  String _initials(String raw) {
    final parts = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'SK';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(scheme.primary, Colors.white, 0.16)!,
            scheme.primary,
            Color.lerp(scheme.primary, Colors.black, 0.16)!,
          ],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white.withValues(alpha: 0.42)),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.28),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        _initials(name),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 13.5,
          letterSpacing: -0.2,
        ),
      ),
    );
  }
}

class _DrawerStatusChip extends StatelessWidget {
  const _DrawerStatusChip({
    required this.closing,
    required this.hideBalances,
  });

  final TodayClosingStatus closing;
  final bool hideBalances;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final isDark = theme.brightness == Brightness.dark;

    final (color, label, icon) = switch (closing.state) {
      TodayClosingState.tallied => (
        semantic.receivable,
        l10n.homeDrawerTallied,
        AppIcons.check,
      ),
      TodayClosingState.short => (
        semantic.warning,
        l10n.homeDrawerShort(
          hideBalances ? '•••' : MoneyFormatter.format(closing.variance),
        ),
        AppIcons.warning,
      ),
      TodayClosingState.excess => (
        semantic.advance,
        l10n.homeDrawerExcess(
          hideBalances ? '•••' : MoneyFormatter.format(closing.variance),
        ),
        AppIcons.info,
      ),
      TodayClosingState.notClosed => (
        scheme.primary,
        l10n.homeDrawerNotClosed,
        AppIcons.dailyClose,
      ),
    };

    return GestureDetector(
      onTap: () {
        AppHaptics.light();
        unawaited(context.push(AppRoutes.dailyClose));
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.22 : 0.12),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: color.withValues(alpha: isDark ? 0.36 : 0.26),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopCircleButton extends StatelessWidget {
  const _TopCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isGlass = context.isLiquidGlass;
    final isDark = theme.brightness == Brightness.dark;

    final inner = SizedBox(
      width: 38,
      height: 38,
      child: Center(
        child: Icon(
          icon,
          size: 18,
          color: active ? scheme.primary : scheme.onSurface,
        ),
      ),
    );

    return Tooltip(
      message: tooltip,
      child: TactileScale(
        child: isGlass
            ? GlassSurface(
                padding: EdgeInsets.zero,
                borderRadius: BorderRadius.circular(19),
                tintColor: active
                    ? scheme.primary.withValues(alpha: 0.14)
                    : null,
                onTap: onTap,
                child: inner,
              )
            : Material(
                color: active
                    ? scheme.primaryContainer
                    : scheme.surfaceContainerLowest,
                shape: CircleBorder(
                  side: BorderSide(
                    color: scheme.outlineVariant.withValues(
                      alpha: isDark ? 0.65 : 0.85,
                    ),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(onTap: onTap, child: inner),
              ),
      ),
    );
  }
}

class _LedgerColumn extends StatelessWidget {
  const _LedgerColumn({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.amount,
    required this.subtext,
    required this.onTap,
    this.advanceText,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String amount;
  final String subtext;
  final String? advanceText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.control,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 13, color: iconColor),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                amount,
                style: AppTheme.amountStyle(theme.textTheme.headlineMedium)
                    ?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                      height: 1.08,
                    ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtext,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
                fontWeight: FontWeight.w500,
              ),
            ),
            if (advanceText != null) ...[
              const SizedBox(height: 2),
              Text(
                advanceText!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.90),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FooterAccountPill extends StatelessWidget {
  const _FooterAccountPill({
    required this.icon,
    required this.label,
    required this.amount,
  });

  final IconData icon;
  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 15, color: Colors.white.withValues(alpha: 0.86)),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 10.5,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  amount,
                  style: AppTheme.amountStyle(theme.textTheme.titleSmall)
                      ?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroAlertTag extends StatelessWidget {
  const _HeroAlertTag({
    required this.dotColor,
    required this.label,
    required this.onTap,
  });

  final Color dotColor;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.94),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Frameless floating iOS 26 glossy counter action orbs + secondary tool pills.
/// Intentionally has NO outer box wrapper to break stacked-card monotony.
class _FloatingCounterDeck extends StatelessWidget {
  const _FloatingCounterDeck();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semanticColors;

    final actions = [
      (
        icon: AppIcons.creditGiven,
        label: l10n.actionGiveCredit,
        tint: scheme.primary,
        onTap: () => context.push(AppRoutes.entry(EntryType.customerCredit)),
      ),
      (
        icon: AppIcons.moneyIn,
        label: l10n.actionReceivePayment,
        tint: semantic.receivable,
        onTap: () => context.push(AppRoutes.entry(EntryType.customerPayment)),
      ),
      (
        icon: AppIcons.supplierPurchase,
        label: l10n.actionAddPurchase,
        tint: scheme.secondary,
        onTap: () => context.push(AppRoutes.entry(EntryType.supplierPurchase)),
      ),
      (
        icon: AppIcons.moneyOut,
        label: l10n.actionPaySupplier,
        tint: semantic.payable,
        onTap: () => context.push(AppRoutes.entry(EntryType.supplierPayment)),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final action in actions)
              Expanded(
                child: _FloatingOrbButton(
                  icon: action.icon,
                  label: action.label,
                  tint: action.tint,
                  onTap: () {
                    AppHaptics.light();
                    unawaited(action.onTap());
                  },
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md - 2),
        Row(
          children: [
            Expanded(
              child: _CounterToolPill(
                icon: AppIcons.expense,
                label: l10n.quickAddExpense,
                tint: semantic.payable,
                onTap: () {
                  AppHaptics.light();
                  unawaited(context.push(AppRoutes.expenseNew));
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _CounterToolPill(
                icon: AppIcons.dailyClose,
                label: l10n.calculatorTitle,
                tint: scheme.primary,
                onTap: () {
                  AppHaptics.light();
                  unawaited(openStandaloneBillCalculator(context));
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FloatingOrbButton extends StatelessWidget {
  const _FloatingOrbButton({
    required this.icon,
    required this.label,
    required this.tint,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return TactileScale(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(tint, Colors.white, isDark ? 0.14 : 0.22)!,
                      tint,
                      Color.lerp(tint, Colors.black, 0.16)!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: isDark ? 0.24 : 0.55),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tint.withValues(alpha: isDark ? 0.34 : 0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 22, color: Colors.white),
              ),
              const SizedBox(height: 7),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                  height: 1.18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CounterToolPill extends StatelessWidget {
  const _CounterToolPill({
    required this.icon,
    required this.label,
    required this.tint,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isGlass = context.isLiquidGlass;
    final isDark = theme.brightness == Brightness.dark;

    final inner = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: tint),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    return TactileScale(
      child: isGlass
          ? GlassSurface(
              padding: EdgeInsets.zero,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              onTap: onTap,
              child: inner,
            )
          : Material(
              color: scheme.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                side: BorderSide(
                  color: scheme.outlineVariant.withValues(
                    alpha: isDark ? 0.6 : 0.8,
                  ),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(onTap: onTap, child: inner),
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
          const SizedBox(height: AppSpacing.xs),
          TextButton.icon(
            onPressed: () {
              AppHaptics.selection();
              context.go(AppRoutes.more);
            },
            icon: const Icon(AppIcons.sampleData, size: AppSizes.iconSm),
            label: Text(l10n.sampleDataTryAction),
          ),
        ],
      ),
    );
  }
}

class _ActivityFilterStrip extends StatelessWidget {
  const _ActivityFilterStrip({
    required this.selected,
    required this.onSelected,
  });

  final _ActivityFilter selected;
  final ValueChanged<_ActivityFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final filters = [
      (_ActivityFilter.all, l10n.homeFilterAll),
      (_ActivityFilter.credit, l10n.homeFilterCredit),
      (_ActivityFilter.payments, l10n.homeFilterPayments),
      (_ActivityFilter.purchases, l10n.homeFilterPurchases),
      (_ActivityFilter.expenses, l10n.homeFilterExpenses),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          for (final (index, (filter, label)) in filters.indexed) ...[
            if (index > 0) const SizedBox(width: 7),
            GestureDetector(
              onTap: () => onSelected(filter),
              child: AnimatedContainer(
                duration: AppDurations.fast,
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: selected == filter
                      ? scheme.primary
                      : (isDark
                            ? Colors.white.withValues(alpha: 0.10)
                            : Colors.white.withValues(alpha: 0.72)),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: selected == filter
                        ? scheme.primary
                        : (isDark
                              ? Colors.white.withValues(alpha: 0.16)
                              : Colors.white.withValues(alpha: 0.85)),
                  ),
                ),
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: selected == filter
                        ? Colors.white
                        : scheme.onSurfaceVariant,
                    fontWeight: selected == filter
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity({
    required this.items,
    required this.hasAnyItems,
    required this.hideBalances,
    this.onOpenReceipt,
  });

  final List<ActivityItem> items;
  final bool hasAnyItems;
  final bool hideBalances;
  final ValueChanged<String>? onOpenReceipt;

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
                hasAnyItems ? l10n.homeFilterEmpty : l10n.homeNoActivity,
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
            _ActivityRow(
              item: item,
              locale: locale,
              hideBalances: hideBalances,
              onOpenReceipt: onOpenReceipt == null || item.transactionId.isEmpty
                  ? null
                  : () => onOpenReceipt!(item.transactionId),
            ),
          ],
        ],
      ),
    );
  }
}

/// One recent ledger or expense row with description, payment method pill,
/// tap navigation, swipe-right quick-pay, and swipe-left/long-press receipt.
class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.item,
    required this.locale,
    required this.hideBalances,
    this.onOpenReceipt,
  });

  final ActivityItem item;
  final String locale;
  final bool hideBalances;
  final VoidCallback? onOpenReceipt;

  static const String _masked = '₹ •••••';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final isDark = theme.brightness == Brightness.dark;
    final isCustomer = item.role == PartyRole.customer;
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
      TransactionType.customerPayment ||
      TransactionType.supplierPayment ||
      TransactionType.expense => '−',
      TransactionType.customerCredit ||
      TransactionType.supplierPurchase ||
      TransactionType.openingBalance => isCharge ? '+' : '−',
      _ => isCharge ? '+' : '−',
    };
    final amountLabel = hideBalances
        ? _masked
        : '$prefix${MoneyFormatter.format(item.signedAmount.abs())}';
    final noteText = (item.description?.trim().isNotEmpty ?? false)
        ? item.description!.trim()
        : l10n.transactionLabel(item.type);

    final row = InkWell(
      onTap: () {
        AppHaptics.selection();
        if (item.isExpense || item.partyId.isEmpty) {
          if (onOpenReceipt != null) {
            onOpenReceipt!();
          } else {
            unawaited(context.push(AppRoutes.cashBook));
          }
          return;
        }
        unawaited(context.push(AppRoutes.partyDetail(item.partyId)));
      },
      onLongPress: onOpenReceipt,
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
                  Text(
                    item.partyName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 6,
                    runSpacing: 3,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        noteText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (item.paymentMethod != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.onSurface.withValues(
                              alpha: isDark ? 0.10 : 0.06,
                            ),
                            borderRadius: AppRadius.badge,
                          ),
                          child: Text(
                            l10n.methodLabel(item.paymentMethod!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 9.5,
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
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
                      amountLabel,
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

    if (item.isExpense || item.partyId.isEmpty) {
      if (onOpenReceipt == null) return row;
      return SwipeActionTile(
        dismissKey: ValueKey(
          'home-exp-${item.transactionId}-${item.effectiveAt.millisecondsSinceEpoch}',
        ),
        endToStart: SwipeAction(
          label: l10n.homeReceiptAction,
          icon: AppIcons.receipt,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          onTriggered: onOpenReceipt!,
        ),
        child: row,
      );
    }

    return SwipeActionTile(
      dismissKey: ValueKey(
        'home-act-${item.transactionId}-${item.partyId}-${item.effectiveAt.millisecondsSinceEpoch}',
      ),
      startToEnd: SwipeAction(
        label: isCustomer ? l10n.actionReceivePayment : l10n.actionPaySupplier,
        icon: isCustomer ? AppIcons.moneyIn : AppIcons.moneyOut,
        backgroundColor: isCustomer ? semantic.receivable : semantic.payable,
        foregroundColor: scheme.onPrimary,
        onTriggered: () => context.push(
          AppRoutes.entry(
            EntryType.paymentFor(item.role),
            partyId: item.partyId,
          ),
        ),
      ),
      endToStart: onOpenReceipt == null
          ? null
          : SwipeAction(
              label: l10n.homeReceiptAction,
              icon: AppIcons.receipt,
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              onTriggered: onOpenReceipt!,
            ),
      child: row,
    );
  }
}
