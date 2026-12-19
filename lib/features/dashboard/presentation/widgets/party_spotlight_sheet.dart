import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/core/domain/balance_kind.dart';
import 'package:smart_khata/core/domain/contact_text.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/money_text.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/features/backup/domain/backup_vault.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/parties/domain/party.dart';
import 'package:smart_khata/features/parties/domain/party_repository.dart';

enum _SearchScope { all, parties, bills }

/// Opens an iOS 26 Spotlight–style Universal Counter Search sheet searching
/// active Customers, Suppliers (never netted), AND posted bills/payments/
/// expenses by UTR, Bill Ref No., Voucher code, note, or exact rupee amount.
Future<void> showPartySpotlightSheet(
  BuildContext context, {
  required PartyRepository parties,
  BackupVaultRepository? vault,
  ValueChanged<String>? onOpenTransaction,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => GlassSheetFrame(
      child: _PartySpotlightSheet(
        parties: parties,
        vault: vault,
        onOpenTransaction: onOpenTransaction,
      ),
    ),
  );
}

class _PartySpotlightSheet extends StatefulWidget {
  const _PartySpotlightSheet({
    required this.parties,
    this.vault,
    this.onOpenTransaction,
  });

  final PartyRepository parties;
  final BackupVaultRepository? vault;
  final ValueChanged<String>? onOpenTransaction;

  @override
  State<_PartySpotlightSheet> createState() => _PartySpotlightSheetState();
}

class _PartySpotlightSheetState extends State<_PartySpotlightSheet> {
  String _search = '';
  _SearchScope _scope = _SearchScope.all;
  List<PartyListItem> _customers = const [];
  List<PartyListItem> _suppliers = const [];
  List<TransactionSearchHit> _txHits = const [];
  int _txSearchToken = 0;
  bool _loadedCustomers = false;
  bool _loadedSuppliers = false;
  StreamSubscription<Result<List<PartyListItem>>>? _customerSub;
  StreamSubscription<Result<List<PartyListItem>>>? _supplierSub;

  @override
  void initState() {
    super.initState();
    _subscribe('');
  }

  @override
  void dispose() {
    unawaited(_customerSub?.cancel());
    unawaited(_supplierSub?.cancel());
    super.dispose();
  }

  void _subscribe(String search) {
    unawaited(_customerSub?.cancel());
    unawaited(_supplierSub?.cancel());
    _customerSub = widget.parties
        .watchList(
          PartyListQuery(
            role: PartyRole.customer,
            search: search,
            limit: 20,
          ),
        )
        .listen((res) {
          if (!mounted) return;
          setState(() {
            _loadedCustomers = true;
            _customers = res.valueOrNull ?? const [];
          });
        });
    _supplierSub = widget.parties
        .watchList(
          PartyListQuery(
            role: PartyRole.supplier,
            search: search,
            limit: 20,
          ),
        )
        .listen((res) {
          if (!mounted) return;
          setState(() {
            _loadedSuppliers = true;
            _suppliers = res.valueOrNull ?? const [];
          });
        });
  }

  void _onSearchChanged(String value) {
    setState(() => _search = value);
    _subscribe(value);
    unawaited(_searchBills(value));
  }

  Future<void> _searchBills(String query) async {
    final vault = widget.vault;
    if (vault == null) return;
    final token = ++_txSearchToken;
    if (query.trim().isEmpty) {
      if (mounted) setState(() => _txHits = const []);
      return;
    }
    final res = await vault.searchTransactions(query);
    if (!mounted || token != _txSearchToken) return;
    setState(() => _txHits = res.valueOrNull ?? const []);
  }

  void _openBill(BuildContext context, String transactionId) {
    final callback = widget.onOpenTransaction;
    AppHaptics.selection();
    Navigator.of(context).pop();
    if (callback != null) {
      callback(transactionId);
    }
  }

  void _navigate(BuildContext context, String location) {
    final router = GoRouter.of(context);
    AppHaptics.selection();
    Navigator.of(context).pop();
    unawaited(router.push(location));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isLoading = !_loadedCustomers && !_loadedSuppliers;
    final hasBillSearch = widget.vault != null;
    final showParties = _scope != _SearchScope.bills;
    final showBills =
        hasBillSearch &&
        _scope != _SearchScope.parties &&
        _search.trim().isNotEmpty;
    final combined = showParties
        ? <PartyListItem>[..._customers, ..._suppliers]
        : const <PartyListItem>[];
    final billHits = showBills ? _txHits : const <TransactionSearchHit>[];
    final hasAnyHits = combined.isNotEmpty || billHits.isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SafeArea(
          top: false,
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
                Text(l10n.spotlightTitle, style: theme.textTheme.headlineSmall),
                const SizedBox(height: AppSpacing.md),
                PartySearchField(
                  hintText: hasBillSearch
                      ? l10n.searchUniversalHint
                      : l10n.spotlightSearchHint,
                  onChanged: _onSearchChanged,
                ),
                if (hasBillSearch) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _ScopeBar(
                    selected: _scope,
                    onSelected: (next) {
                      AppHaptics.selection();
                      setState(() => _scope = next);
                    },
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                if (isLoading)
                  const SizedBox(height: 140, child: LoadingView())
                else if (_scope == _SearchScope.bills && _search.trim().isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.lg,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          AppIcons.receipt,
                          size: 30,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          l10n.searchNoBillsHint,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (!hasAnyHits)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.lg,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          AppIcons.search,
                          size: 30,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          _search.trim().isEmpty
                              ? l10n.spotlightEmpty
                              : l10n.spotlightNoMatches,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            GlassPill(
                              onTap: () => _navigate(
                                context,
                                AppRoutes.partyNewFor(PartyRole.customer),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    AppIcons.addCustomer,
                                    size: 14,
                                    color: scheme.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    l10n.actionAddCustomer,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: scheme.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            GlassPill(
                              onTap: () => _navigate(
                                context,
                                AppRoutes.partyNewFor(PartyRole.supplier),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    AppIcons.addSupplier,
                                    size: 14,
                                    color: scheme.secondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    l10n.actionAddSupplier,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: scheme.secondary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        if (billHits.isNotEmpty) ...[
                          if (combined.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.xs,
                              ),
                              child: Text(
                                l10n.searchSectionBills,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          AppCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: [
                                for (final (idx, hit) in billHits.indexed) ...[
                                  if (idx > 0)
                                    const Divider(indent: 58, height: 1),
                                  _BillHitRow(
                                    hit: hit,
                                    onTap: () =>
                                        _openBill(context, hit.transactionId),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (combined.isNotEmpty)
                            const SizedBox(height: AppSpacing.md),
                        ],
                        if (combined.isNotEmpty) ...[
                          if (billHits.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.xs,
                              ),
                              child: Text(
                                l10n.searchSectionParties,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          AppCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: [
                                for (final (idx, item) in combined.indexed) ...[
                                  if (idx > 0)
                                    const Divider(indent: 62, height: 1),
                                  _SpotlightRow(
                                    item: item,
                                    onOpenDetail: () => _navigate(
                                      context,
                                      AppRoutes.partyDetail(item.partyId),
                                    ),
                                    onCharge: () => _navigate(
                                      context,
                                      AppRoutes.entry(
                                        EntryType.chargeFor(item.role),
                                        partyId: item.partyId,
                                      ),
                                    ),
                                    onPayment: () => _navigate(
                                      context,
                                      AppRoutes.entry(
                                        EntryType.paymentFor(item.role),
                                        partyId: item.partyId,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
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

class _SpotlightRow extends StatelessWidget {
  const _SpotlightRow({
    required this.item,
    required this.onOpenDetail,
    required this.onCharge,
    required this.onPayment,
  });

  final PartyListItem item;
  final VoidCallback onOpenDetail;
  final VoidCallback onCharge;
  final VoidCallback onPayment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final isCustomer = item.role == PartyRole.customer;
    final roleColor = isCustomer ? scheme.primary : scheme.secondary;
    final kind = BalanceKind.of(item.role, item.balance);
    final amountColor = balanceColor(context, kind);

    return InkWell(
      onTap: onOpenDetail,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 2,
        ),
        child: Row(
          children: [
            PartyAvatar(name: item.name),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: roleColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          l10n.roleLabel(item.role),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: roleColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        item.balance.isZero
                            ? l10n.balanceSettled
                            : MoneyFormatter.format(item.balance.abs()),
                        style: AppTheme.amountStyle(
                          theme.textTheme.labelMedium,
                        )?.copyWith(color: amountColor),
                      ),
                      if (item.phone case final phone?)
                        Text(
                          ContactText.displayPhone(phone),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            _MiniActionPill(
              icon: isCustomer
                  ? AppIcons.creditGiven
                  : AppIcons.supplierPurchase,
              tooltip: isCustomer
                  ? l10n.actionGiveCredit
                  : l10n.actionAddPurchase,
              color: roleColor,
              onTap: onCharge,
            ),
            const SizedBox(width: 6),
            _MiniActionPill(
              icon: isCustomer ? AppIcons.moneyIn : AppIcons.moneyOut,
              tooltip: isCustomer
                  ? l10n.actionReceivePayment
                  : l10n.actionPaySupplier,
              color: isCustomer ? semantic.receivable : semantic.payable,
              onTap: onPayment,
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniActionPill extends StatelessWidget {
  const _MiniActionPill({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: 0.12),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(icon, size: 15, color: color),
          ),
        ),
      ),
    );
  }
}

class _ScopeBar extends StatelessWidget {
  const _ScopeBar({required this.selected, required this.onSelected});

  final _SearchScope selected;
  final ValueChanged<_SearchScope> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final items = [
      (_SearchScope.all, l10n.searchTabAll),
      (_SearchScope.parties, l10n.searchTabParties),
      (_SearchScope.bills, l10n.searchTabBills),
    ];

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(
          alpha: isDark ? 0.10 : 0.06,
        ),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        children: [
          for (final (scope, label) in items)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelected(scope),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: AppDurations.fast,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected == scope
                        ? (isDark
                              ? Colors.white.withValues(alpha: 0.16)
                              : Colors.white)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: selected == scope
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                      fontWeight: selected == scope
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BillHitRow extends StatelessWidget {
  const _BillHitRow({required this.hit, required this.onTap});

  final TransactionSearchHit hit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tag = Localizations.localeOf(context).toLanguageTag();
    final title =
        hit.partyName ?? hit.expenseCategory ?? l10n.transactionLabel(hit.type);
    final subtitleParts = <String>[
      hit.voucherCode,
      if (hit.referenceNumber case final ref? when ref.trim().isNotEmpty)
        ref.trim(),
      if (hit.description case final note? when note.trim().isNotEmpty)
        note.trim(),
    ];

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 2,
        ),
        child: Row(
          children: [
            TransactionIconBadge(type: hit.type),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      decoration: hit.isReversed
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitleParts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  MoneyFormatter.format(hit.amount),
                  style: AppTheme.amountStyle(theme.textTheme.titleSmall)
                      ?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: hit.isReversed
                            ? scheme.onSurfaceVariant
                            : scheme.onSurface,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormat.MMMd(tag).format(hit.effectiveAt.toLocal()),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
