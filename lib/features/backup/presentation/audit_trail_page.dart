import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/features/backup/domain/backup_vault.dart';
import 'package:smart_khata/l10n/generated/app_localizations.dart';

/// Read-only timeline of the shop's immutable `audit_logs` table (reversals,
/// cash drawer adjustments, opening balances, party & shop lifecycle events).
class AuditTrailPage extends StatefulWidget {
  const AuditTrailPage({required this.vault, super.key});

  final BackupVaultRepository vault;

  @override
  State<AuditTrailPage> createState() => _AuditTrailPageState();
}

class _AuditTrailPageState extends State<AuditTrailPage> {
  late Stream<Result<List<AuditTrailEntry>>> _auditStream;

  @override
  void initState() {
    super.initState();
    _auditStream = widget.vault.watchAuditTrail();
  }

  @override
  void didUpdateWidget(covariant AuditTrailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.vault != widget.vault) {
      _auditStream = widget.vault.watchAuditTrail();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final tag = Localizations.localeOf(context).toLanguageTag();

    return AppScaffold(
      appBar: AppBar(title: Text(l10n.auditTitle)),
      body: StreamBuilder<Result<List<AuditTrailEntry>>>(
        stream: _auditStream,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const LoadingView();
          final res = snapshot.data!;
          if (res case Err(:final failure)) {
            return ErrorView(
              message: l10n.failureMessage(failure),
              onRetry: () => setState(() {
                _auditStream = widget.vault.watchAuditTrail();
              }),
            );
          }
          final entries = res.valueOrNull ?? const <AuditTrailEntry>[];
          if (entries.isEmpty) {
            return EmptyState(
              icon: AppIcons.history,
              title: l10n.auditEmptyTitle,
              message: l10n.auditEmptyBody,
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final (idx, entry) in entries.indexed) ...[
                      if (idx > 0) const Divider(height: 1, indent: 58),
                      _AuditRow(
                        entry: entry,
                        dateLabel: DateFormat.yMMMd(
                          tag,
                        ).add_jm().format(entry.createdAt.toLocal()),
                        actionLabel: _actionLabel(
                          l10n,
                          entry.entityType,
                          entry.action,
                        ),
                        accent: _actionColor(
                          entry.entityType,
                          entry.action,
                          scheme,
                          semantic,
                        ),
                        icon: _actionIcon(entry.entityType, entry.action),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static String _actionLabel(
    AppLocalizations l10n,
    String entityType,
    String action,
  ) {
    if (entityType == 'daily_closing') {
      return l10n.actionDailyClose;
    }
    if (entityType == 'money_account') {
      return l10n.navCashBook;
    }
    if (entityType == 'party') {
      return switch (action) {
        'created' || 'party_created' => l10n.auditActionPartyCreated,
        'updated' || 'party_updated' => l10n.auditActionPartyUpdated,
        'archived' || 'party_archived' => l10n.auditActionPartyArchived,
        'reactivated' ||
        'party_reactivated' => l10n.auditActionPartyReactivated,
        _ => l10n.auditActionPartyUpdated,
      };
    }
    if (entityType == 'shop') {
      return switch (action) {
        'created' || 'shop_created' => l10n.auditActionShopCreated,
        _ => l10n.auditActionShopUpdated,
      };
    }
    if (entityType == 'expense_category') {
      return action == 'archived'
          ? l10n.auditActionCategoryArchived
          : l10n.expenseCategoryLabel;
    }
    if (action.endsWith('_posted')) {
      final rawType = action.substring(0, action.length - '_posted'.length);
      if (rawType == 'cash_adjustment' || rawType == 'bank_adjustment') {
        return l10n.auditActionCashAdjusted;
      }
      if (rawType == 'opening_balance') {
        return l10n.auditActionOpeningBalance;
      }
      for (final txType in TransactionType.values) {
        if (txType.code == rawType) {
          return l10n.transactionLabel(txType);
        }
      }
    }
    return switch (action) {
      'opening_balance_posted' ||
      'opening_balance' => l10n.auditActionOpeningBalance,
      'transaction_reversed' ||
      'reversed' ||
      'reversal' => l10n.auditActionReversed,
      'cash_adjusted' || 'cash_adjustment' => l10n.auditActionCashAdjusted,
      'category_archived' => l10n.auditActionCategoryArchived,
      _ => l10n.auditActionOther,
    };
  }

  static IconData _actionIcon(String entityType, String action) {
    if (entityType == 'daily_closing') return AppIcons.dailyClose;
    if (entityType == 'money_account') return AppIcons.cashBook;
    if (entityType == 'shop') return AppIcons.shop;
    if (entityType == 'party') {
      return switch (action) {
        'archived' => AppIcons.archive,
        'reactivated' => AppIcons.reactivate,
        _ => AppIcons.parties,
      };
    }
    if (entityType == 'expense_category') return AppIcons.expense;
    if (action.endsWith('_posted')) {
      final rawType = action.substring(0, action.length - '_posted'.length);
      for (final txType in TransactionType.values) {
        if (txType.code == rawType) return AppIcons.forTransaction(txType);
      }
    }
    return switch (action) {
      'transaction_reversed' || 'reversed' || 'reversal' => AppIcons.reversal,
      'cash_adjusted' || 'cash_adjustment' => AppIcons.cashBook,
      'opening_balance_posted' || 'opening_balance' => AppIcons.openingBalance,
      _ => AppIcons.shieldOk,
    };
  }

  static Color _actionColor(
    String entityType,
    String action,
    ColorScheme scheme,
    AppSemanticColors semantic,
  ) {
    if (entityType == 'daily_closing') return scheme.primary;
    if (action == 'transaction_reversed' ||
        action == 'reversed' ||
        action == 'reversal') {
      return scheme.error;
    }
    if (action.startsWith('cash_adjustment') ||
        action.startsWith('bank_adjustment') ||
        action == 'archived') {
      return semantic.warning;
    }
    if (action == 'expense_posted' || action == 'supplier_payment_posted') {
      return semantic.payable;
    }
    if (action == 'customer_payment_posted') return semantic.receivable;
    if (action == 'customer_credit_posted' ||
        action == 'opening_balance_posted' ||
        entityType == 'shop') {
      return scheme.primary;
    }
    if (action == 'supplier_purchase_posted') return scheme.secondary;
    return semantic.receivable;
  }
}

class _AuditRow extends StatelessWidget {
  const _AuditRow({
    required this.entry,
    required this.dateLabel,
    required this.actionLabel,
    required this.accent,
    required this.icon,
  });

  final AuditTrailEntry entry;
  final String dateLabel;
  final String actionLabel;
  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reason = entry.reason?.trim();

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 17, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  actionLabel,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dateLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (reason != null && reason.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    reason,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
