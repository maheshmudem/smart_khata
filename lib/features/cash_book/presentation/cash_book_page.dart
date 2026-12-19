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
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/dialogs.dart';
import 'package:smart_khata/core/widgets/khata_book_card.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/money_text.dart';
import 'package:smart_khata/core/widgets/motion.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/features/cash_book/domain/cash_book.dart';
import 'package:smart_khata/features/cash_book/presentation/cash_adjustment_sheet.dart';
import 'package:smart_khata/features/cash_book/presentation/cash_book_cubit.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/ledger/presentation/transaction_detail_sheet.dart';

/// WF-040: Cash Book — derived balances for Cash and Bank & UPI accounts with
/// chronological inflows/outflows, expense launch, daily close, and adjustments.
class CashBookPage extends StatelessWidget {
  const CashBookPage({
    required this.ledger,
    required this.reverseTransaction,
    required this.postAdjustment,
    required this.newOperationId,
    super.key,
  });

  final LedgerRepository ledger;
  final ReverseTransaction reverseTransaction;
  final PostCashAdjustment postAdjustment;
  final String Function() newOperationId;

  Future<void> _openAdjustment(
    BuildContext context,
    MoneyAccountSummary account,
  ) async {
    final saved = await showCashAdjustmentSheet(
      context,
      moneyAccountId: account.id,
      accountName: account.name,
      postAdjustment: postAdjustment,
      operationId: newOperationId(),
    );
    if (saved && context.mounted) {
      showSavedMessage(context, context.l10n.cashAdjustmentSaved);
    }
  }

  Future<void> _openDetail(BuildContext context, String transactionId) async {
    final reversed = await showTransactionDetailSheet(
      context,
      transactionId: transactionId,
      ledger: ledger,
      reverseTransaction: reverseTransaction,
      operationId: newOperationId(),
    );
    if (reversed && context.mounted) {
      showSavedMessage(context, context.l10n.reverseSaved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.watch<CashBookCubit>().state;
    final cubit = context.read<CashBookCubit>();

    return AppScaffold(
      appBar: AppBar(title: Text(l10n.cashBookTitle)),
      body: switch (state.snapshot) {
        Loading() => const LoadingView(),
        LoadFailed() => ErrorView(
          message: l10n.errorLoadFailed,
          onRetry: cubit.retry,
        ),
        Loaded(value: final snapshot) => _LoadedBody(
          snapshot: snapshot,
          period: state.period,
          onSelectAccount: cubit.selectAccount,
          onSelectPeriod: cubit.selectPeriod,
          onAdjust: (account) => unawaited(_openAdjustment(context, account)),
          onMovementTap: (txId) => unawaited(_openDetail(context, txId)),
        ),
      },
    );
  }
}

class _LoadedBody extends StatelessWidget {
  const _LoadedBody({
    required this.snapshot,
    required this.period,
    required this.onSelectAccount,
    required this.onSelectPeriod,
    required this.onAdjust,
    required this.onMovementTap,
  });

  final CashBookSnapshot snapshot;
  final CashBookPeriod period;
  final ValueChanged<String> onSelectAccount;
  final ValueChanged<CashBookPeriod> onSelectPeriod;
  final ValueChanged<MoneyAccountSummary> onAdjust;
  final ValueChanged<String> onMovementTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final account = snapshot.selectedAccount;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        if (snapshot.accounts.length > 1) ...[
          if (snapshot.accounts.length <= 3)
            SlidingGlassSwitch<String>(
              selected: account?.id ?? snapshot.accounts.first.id,
              onChanged: onSelectAccount,
              options: [
                for (final acc in snapshot.accounts)
                  SlidingGlassOption(
                    value: acc.id,
                    label: acc.name,
                    icon: acc.accountType == MoneyAccountType.cash
                        ? AppIcons.cashBook
                        : AppIcons.bank,
                  ),
              ],
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final acc in snapshot.accounts)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: ChoiceChip(
                        label: Text(acc.name),
                        selected: acc.id == account?.id,
                        showCheckmark: false,
                        onSelected: (_) {
                          AppHaptics.selection();
                          onSelectAccount(acc.id);
                        },
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (account != null) ...[
          StaggeredEntrance(
            child: KhataBookCard(
              gradient: account.accountType == MoneyAccountType.cash
                  ? AppGradients.treasury
                  : AppGradients.suppliers,
              spineColor: account.accountType == MoneyAccountType.cash
                  ? AppColors.brandBrassSafe
                  : AppColors.brandIndigo,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        account.accountType == MoneyAccountType.cash
                            ? AppIcons.cashBook
                            : AppIcons.bank,
                        size: AppSizes.iconSm,
                        color: AppGradients.onGradientMuted,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          account.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: AppGradients.onGradientMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: AnimatedMoneyText(
                      account.balance,
                      style: theme.textTheme.displaySmall,
                      color: AppGradients.onGradient,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      _HeroMetric(
                        label: l10n.cashBookOpening,
                        value: MoneyFormatter.format(account.openingBalance),
                      ),
                      _HeroMetric(
                        label: l10n.cashBookInflows,
                        value:
                            '+${MoneyFormatter.format(snapshot.periodInflows)}',
                      ),
                      _HeroMetric(
                        label: l10n.cashBookOutflows,
                        value:
                            '−${MoneyFormatter.format(snapshot.periodOutflows)}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: CircleAction(
                    icon: AppIcons.expense,
                    color: semantic.payable,
                    label: l10n.actionAddExpense,
                    onTap: () => context.push(AppRoutes.expenseNew),
                  ),
                ),
                Expanded(
                  child: CircleAction(
                    icon: AppIcons.dailyClose,
                    color: scheme.primary,
                    label: l10n.actionDailyClose,
                    onTap: () => context.push(AppRoutes.dailyClose),
                  ),
                ),
                Expanded(
                  child: CircleAction(
                    icon: AppIcons.filter,
                    color: semantic.advance,
                    label: l10n.actionCashAdjustment,
                    onTap: () => onAdjust(account),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (p, label) in [
                  (CashBookPeriod.today, l10n.cashBookPeriodToday),
                  (CashBookPeriod.last7Days, l10n.cashBookPeriod7d),
                  (CashBookPeriod.last30Days, l10n.cashBookPeriod30d),
                  (CashBookPeriod.all, l10n.cashBookPeriodAll),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: period == p,
                      showCheckmark: false,
                      onSelected: (_) {
                        AppHaptics.selection();
                        onSelectPeriod(p);
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (snapshot.movements.isEmpty)
            EmptyState(
              icon: AppIcons.cashBook,
              title: l10n.cashBookEmpty,
            )
          else
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                children: [
                  for (final (index, m) in snapshot.movements.indexed) ...[
                    if (index > 0)
                      const Divider(
                        indent: AppSpacing.md + 34 + AppSpacing.md,
                        endIndent: AppSpacing.md,
                      ),
                    _MovementRow(
                      movement: m,
                      onTap: () => onMovementTap(m.transactionId),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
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
          horizontal: AppSpacing.sm + 2,
          vertical: AppSpacing.xs,
        ),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '$label  '),
              TextSpan(
                text: value,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: AppGradients.onGradient),
        ),
      ),
    );
  }
}

class _MovementRow extends StatelessWidget {
  const _MovementRow({required this.movement, required this.onTap});

  final CashBookMovement movement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final isIn = movement.direction == MovementDirection.inflow;
    final color = isIn ? semantic.receivable : semantic.payable;

    final title =
        movement.partyName ??
        movement.expenseCategory ??
        l10n.transactionLabel(movement.type);
    final subtitle =
        movement.description ?? l10n.transactionLabel(movement.type);
    final day = BusinessDate.fromInstant(
      movement.effectiveAt,
      ShopTimeZone.resolve(ShopTimeZone.defaultName),
    );
    final date = DateFormat.MMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(DateTime.utc(day.year, day.month, day.day));

    return InkWell(
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            TransactionIconBadge(type: movement.type),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.xs + 2,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          decoration: movement.isReversed
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      if (movement.isReversed)
                        StatusPill(
                          label: l10n.ledgerReversedBadge,
                          backgroundColor: scheme.tertiaryContainer,
                          foregroundColor: scheme.onTertiaryContainer,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    subtitle,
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
                      '${isIn ? '+' : '−'}'
                      '${MoneyFormatter.format(movement.amount)}',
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
