import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/app_buttons.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/core/widgets/swipe_action_tile.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/parties/domain/party.dart';
import 'package:smart_khata/features/parties/presentation/bloc/parties_list_cubit.dart';
import 'package:smart_khata/features/parties/presentation/widgets/party_tile.dart';

/// WF-020: Parties directory — customers and suppliers kept strictly apart,
/// with search, sort, filters, summary ribbon, and swipe-to-transact gestures.
class PartiesPage extends StatelessWidget {
  const PartiesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final state = context.watch<PartiesListCubit>().state;
    final role = state.query.role;

    return AppScaffold(
      appBar: AppBar(
        title: Text(l10n.navParties),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: IconButton.filled(
              tooltip: role == PartyRole.customer
                  ? l10n.actionAddCustomer
                  : l10n.actionAddSupplier,
              style: IconButton.styleFrom(
                backgroundColor: role == PartyRole.customer
                    ? scheme.primary
                    : scheme.secondary,
                foregroundColor: role == PartyRole.customer
                    ? scheme.onPrimary
                    : scheme.onSecondary,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.control,
                ),
              ),
              onPressed: () {
                AppHaptics.light();
                unawaited(context.push(AppRoutes.partyNewFor(role)));
              },
              icon: Icon(
                role == PartyRole.customer
                    ? AppIcons.addCustomer
                    : AppIcons.addSupplier,
                size: AppSizes.iconSm,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          shellBottomPadding(context),
        ),
        children: [
          const _Header(),
          const SizedBox(height: AppSpacing.md),
          ..._body(context, state),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context, PartiesListState state) {
    final l10n = context.l10n;
    final cubit = context.read<PartiesListCubit>();
    final query = state.query;
    final semantic = context.semanticColors;
    final scheme = Theme.of(context).colorScheme;

    switch (state.items) {
      case Loading():
        return const [SizedBox(height: 200, child: LoadingView())];
      case LoadFailed():
        return [
          SizedBox(
            height: 320,
            child: ErrorView(
              message: l10n.errorLoadFailed,
              onRetry: cubit.retry,
            ),
          ),
        ];
      case Loaded(value: final items) when items.isEmpty:
        final searching = query.search.trim().isNotEmpty;
        final filtering = query.filter != PartyListFilter.all;
        return [
          if (searching)
            EmptyState(
              icon: AppIcons.search,
              title: l10n.partiesNoMatch(query.search.trim()),
            )
          else if (filtering)
            EmptyState(
              icon: AppIcons.filter,
              title: l10n.partiesNoFilterMatch,
            )
          else
            EmptyState(
              icon: query.role == PartyRole.customer
                  ? AppIcons.addCustomer
                  : AppIcons.addSupplier,
              title: query.role == PartyRole.customer
                  ? l10n.partiesEmptyCustomers
                  : l10n.partiesEmptySuppliers,
              message: l10n.partiesEmptyBody,
              actionLabel: query.role == PartyRole.customer
                  ? l10n.actionAddCustomer
                  : l10n.actionAddSupplier,
              onAction: () => context.push(AppRoutes.partyNewFor(query.role)),
            ),
        ];
      case Loaded(value: final items):
        final totalOwed = Money.sum(
          items.where((i) => i.balance.isPositive).map((i) => i.balance),
        );
        final isCustomer = query.role == PartyRole.customer;
        return [
          _SummaryStrip(
            count: items.length,
            totalOwed: totalOwed,
            role: query.role,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (index, item) in items.indexed) ...[
                  if (index > 0)
                    const Divider(
                      indent:
                          AppSpacing.md + 2 + AppSizes.avatar + AppSpacing.md,
                      endIndent: AppSpacing.md + 2,
                    ),
                  SwipeActionTile(
                    dismissKey: ValueKey('swipe-${item.accountId}'),
                    startToEnd: item.isArchived
                        ? null
                        : SwipeAction(
                            label: isCustomer
                                ? l10n.actionReceivePayment
                                : l10n.actionPaySupplier,
                            icon: isCustomer
                                ? AppIcons.moneyIn
                                : AppIcons.moneyOut,
                            backgroundColor: isCustomer
                                ? semantic.receivable
                                : semantic.payable,
                            foregroundColor: scheme.onPrimary,
                            onTriggered: () => context.push(
                              AppRoutes.entry(
                                EntryType.paymentFor(item.role),
                                partyId: item.partyId,
                              ),
                            ),
                          ),
                    endToStart: item.isArchived
                        ? null
                        : SwipeAction(
                            label: isCustomer
                                ? l10n.actionGiveCredit
                                : l10n.actionAddPurchase,
                            icon: isCustomer
                                ? AppIcons.creditGiven
                                : AppIcons.supplierPurchase,
                            backgroundColor: isCustomer
                                ? scheme.primary
                                : scheme.secondary,
                            foregroundColor: scheme.onPrimary,
                            onTriggered: () => context.push(
                              AppRoutes.entry(
                                EntryType.chargeFor(item.role),
                                partyId: item.partyId,
                              ),
                            ),
                          ),
                    child: PartyTile(
                      item: item,
                      inSheet: true,
                      onTap: () {
                        AppHaptics.selection();
                        unawaited(
                          context.push(AppRoutes.partyDetail(item.partyId)),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (state.hasMore) ...[
            const SizedBox(height: AppSpacing.md),
            AppSecondaryButton(
              label: l10n.actionLoadMore,
              onPressed: cubit.loadMore,
            ),
          ],
        ];
    }
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({
    required this.count,
    required this.totalOwed,
    required this.role,
  });

  final int count;
  final Money totalOwed;
  final PartyRole role;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final isCustomer = role == PartyRole.customer;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xs,
        children: [
          Text(
            l10n.partiesAccountSummary(count),
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (totalOwed.isPositive)
            Wrap(
              spacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  isCustomer
                      ? l10n.homeCustomersOweYou
                      : l10n.homeYouOweSuppliers,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  MoneyFormatter.format(totalOwed),
                  style: AppTheme.amountStyle(theme.textTheme.labelLarge)
                      ?.copyWith(
                        color: isCustomer
                            ? semantic.receivable
                            : semantic.payable,
                      ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  Future<void> _showSortSheet(BuildContext context, PartyListSort current) {
    final l10n = context.l10n;
    final cubit = context.read<PartiesListCubit>();
    return showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final scheme = theme.colorScheme;
        final options = [
          (PartyListSort.auto, l10n.sortAuto),
          (PartyListSort.highestDue, l10n.sortHighestDue),
          (PartyListSort.nameAsc, l10n.sortNameAZ),
          (PartyListSort.recentlyActive, l10n.sortRecent),
        ];
        return SafeArea(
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
                Text(l10n.sortLabel, style: theme.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (index, (sort, label)) in options.indexed) ...[
                        if (index > 0) const Divider(),
                        ListTile(
                          title: Text(label),
                          trailing: sort == current
                              ? Icon(
                                  AppIcons.check,
                                  color: scheme.primary,
                                  size: AppSizes.iconSm,
                                )
                              : null,
                          onTap: () {
                            AppHaptics.selection();
                            cubit.sortBy(sort);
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
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.read<PartiesListCubit>();
    final query = context.select<PartiesListCubit, PartyListQuery>(
      (cubit) => cubit.state.query,
    );
    final isSorted = query.sort != PartyListSort.auto;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<PartyRole>(
          segments: [
            ButtonSegment(
              value: PartyRole.customer,
              label: Text(l10n.roleCustomers),
              icon: const Icon(AppIcons.customer, size: AppSizes.iconSm),
            ),
            ButtonSegment(
              value: PartyRole.supplier,
              label: Text(l10n.roleSuppliers),
              icon: const Icon(AppIcons.supplier, size: AppSizes.iconSm),
            ),
          ],
          selected: {query.role},
          showSelectedIcon: false,
          onSelectionChanged: (s) {
            AppHaptics.selection();
            cubit.selectRole(s.first);
          },
        ),
        const SizedBox(height: AppSpacing.sm + 2),
        Row(
          children: [
            Expanded(
              child: PartySearchField(
                hintText: l10n.partiesSearchHint,
                onChanged: cubit.search,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(
              height: 44,
              width: 44,
              child: Material(
                color: isSorted
                    ? scheme.primaryContainer
                    : scheme.surfaceContainerLowest,
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.control,
                  side: BorderSide(
                    color: isSorted ? scheme.primary : scheme.outlineVariant,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: IconButton(
                  tooltip: l10n.sortLabel,
                  onPressed: () {
                    AppHaptics.selection();
                    unawaited(_showSortSheet(context, query.sort));
                  },
                  icon: Icon(
                    AppIcons.sort,
                    size: AppSizes.iconSm,
                    color: isSorted
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (filter, label) in [
                (PartyListFilter.all, l10n.filterAll),
                (PartyListFilter.hasDues, l10n.filterHasDues),
                (PartyListFilter.advance, l10n.filterAdvance),
                (PartyListFilter.archived, l10n.filterArchived),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: query.filter == filter,
                    showCheckmark: false,
                    onSelected: (_) {
                      AppHaptics.selection();
                      cubit.filter(filter);
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
