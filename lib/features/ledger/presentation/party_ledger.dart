import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/date_time/shop_time_zone.dart';
import 'package:smart_khata/core/domain/balance_kind.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/app_buttons.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/money_text.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';

final class PartyLedgerState extends Equatable {
  const PartyLedgerState({
    this.lines = const Loading(),
    this.hasMore = false,
  });

  final LoadState<List<LedgerLine>> lines;
  final bool hasMore;

  @override
  List<Object?> get props => [lines, hasMore];
}

/// Live, paginated ledger lines for one party account (WF-023).
class PartyLedgerCubit extends Cubit<PartyLedgerState> {
  PartyLedgerCubit(this._ledger, this._accountId)
    : super(const PartyLedgerState()) {
    _subscribe();
  }

  static const int pageSize = 20;

  final LedgerRepository _ledger;
  final String _accountId;
  int _limit = pageSize;
  StreamSubscription<Result<List<LedgerLine>>>? _subscription;

  void _subscribe() {
    unawaited(_subscription?.cancel());
    final limit = _limit;
    _subscription = _ledger.watchLedger(_accountId, limit + 1).listen((result) {
      switch (result) {
        case Ok(:final value):
          emit(
            PartyLedgerState(
              lines: Loaded(value.take(limit).toList()),
              hasMore: value.length > limit,
            ),
          );
        case Err(:final failure):
          emit(
            PartyLedgerState(
              lines: LoadFailed(failure),
              hasMore: state.hasMore,
            ),
          );
      }
    });
  }

  void loadMore() {
    if (state.lines is! Loaded) return;
    _limit += pageSize;
    _subscribe();
  }

  void retry() {
    emit(const PartyLedgerState());
    _subscribe();
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}

/// The party's entry history with running balance (WF-023).
class PartyLedgerSection extends StatelessWidget {
  const PartyLedgerSection({
    required this.role,
    this.onLineTap,
    super.key,
  });

  final PartyRole role;

  /// Optional tap callback for inspecting transaction detail / reversal.
  final ValueChanged<LedgerLine>? onLineTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state = context.watch<PartyLedgerCubit>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.ledgerTitle),
        switch (state.lines) {
          Loading() => const SizedBox(height: 120, child: LoadingView()),
          LoadFailed() => SizedBox(
            height: 260,
            child: ErrorView(
              message: l10n.errorLoadFailed,
              onRetry: context.read<PartyLedgerCubit>().retry,
            ),
          ),
          Loaded(value: final lines) when lines.isEmpty => AppCard(
            child: Row(
              children: [
                Icon(
                  AppIcons.creditGiven,
                  size: AppSizes.iconMd,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    l10n.ledgerEmpty,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Loaded(value: final lines) => AppCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                for (final (index, line) in lines.indexed) ...[
                  if (index > 0)
                    const Divider(
                      indent: AppSpacing.md + 34 + AppSpacing.md,
                      endIndent: AppSpacing.md,
                    ),
                  _LedgerRow(
                    line: line,
                    role: role,
                    onTap: onLineTap == null ? null : () => onLineTap!(line),
                  ),
                ],
              ],
            ),
          ),
        },
        if (state.hasMore) ...[
          const SizedBox(height: AppSpacing.sm),
          AppSecondaryButton(
            label: l10n.actionLoadMore,
            onPressed: context.read<PartyLedgerCubit>().loadMore,
          ),
        ],
      ],
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({
    required this.line,
    required this.role,
    this.onTap,
  });

  final LedgerLine line;
  final PartyRole role;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final zone = ShopTimeZone.resolve(ShopTimeZone.defaultName);
    String dayText(DateTime instant) {
      final day = BusinessDate.fromInstant(instant, zone);
      return DateFormat.MMMd(
        locale,
      ).format(DateTime.utc(day.year, day.month, day.day));
    }

    final isCharge = line.signedAmount.isPositive;
    final runningKind = BalanceKind.of(role, line.runningBalance);
    final description = line.description;
    final entryColor = transactionColor(context, line.type);

    return InkWell(
      onTap: onTap == null
          ? null
          : () {
              AppHaptics.selection();
              onTap!();
            },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 2,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TransactionIconBadge(type: line.type),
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
                        l10n.transactionLabel(line.type),
                        style: theme.textTheme.titleSmall?.copyWith(
                          decoration: line.isReversed
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      if (line.isReversed)
                        StatusPill(
                          label: l10n.ledgerReversedBadge,
                          backgroundColor: scheme.tertiaryContainer,
                          foregroundColor: scheme.onTertiaryContainer,
                        ),
                    ],
                  ),
                  if (description != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs + 2,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        dayText(line.effectiveAt),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (line.method case final method?)
                        StatusPill(
                          label: l10n.methodLabel(method),
                          backgroundColor: scheme.surfaceContainerHigh,
                          foregroundColor: scheme.onSurfaceVariant,
                          icon: AppIcons.forPaymentMethod(method),
                        ),
                      if (line.dueAt case final due?)
                        StatusPill(
                          label: l10n.ledgerDue(dayText(due)),
                          backgroundColor: scheme.tertiaryContainer,
                          foregroundColor: scheme.onTertiaryContainer,
                          icon: AppIcons.calendar,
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
                      '${isCharge ? '+' : '−'}'
                      '${MoneyFormatter.format(line.signedAmount.abs())}',
                      textAlign: TextAlign.end,
                      style: AppTheme.amountStyle(
                        theme.textTheme.titleSmall,
                      )?.copyWith(color: entryColor),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    l10n.ledgerBalanceAfter(
                      MoneyFormatter.format(line.runningBalance.abs()),
                    ),
                    textAlign: TextAlign.end,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    l10n.balanceLabel(runningKind),
                    textAlign: TextAlign.end,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: balanceColor(context, runningKind),
                      fontWeight: FontWeight.w600,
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
