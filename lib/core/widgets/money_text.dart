import 'package:flutter/material.dart';
import 'package:smart_khata/core/domain/balance_kind.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';

/// An amount in rupees with Indian digit grouping and tabular figures.
class MoneyText extends StatelessWidget {
  const MoneyText(
    this.amount, {
    this.style,
    this.color,
    this.alwaysShowPaise = false,
    super.key,
  });

  final Money amount;
  final TextStyle? style;
  final Color? color;
  final bool alwaysShowPaise;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.titleMedium;
    return Text(
      MoneyFormatter.format(amount, alwaysShowPaise: alwaysShowPaise),
      style: AppTheme.amountStyle(base)?.copyWith(color: color),
    );
  }
}

/// Smoothly interpolates an integer-paise amount when a balance changes,
/// respecting reduced-motion preferences. Uses integer interpolation only —
/// never `double` for money values.
class AnimatedMoneyText extends StatelessWidget {
  const AnimatedMoneyText(
    this.amount, {
    this.style,
    this.color,
    this.alwaysShowPaise = false,
    this.duration = AppDurations.emphasis,
    super.key,
  });

  final Money amount;
  final TextStyle? style;
  final Color? color;
  final bool alwaysShowPaise;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return MoneyText(
        amount,
        style: style,
        color: color,
        alwaysShowPaise: alwaysShowPaise,
      );
    }
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: amount.paise, end: amount.paise),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, paise, _) => MoneyText(
        Money.fromPaise(paise),
        style: style,
        color: color,
        alwaysShowPaise: alwaysShowPaise,
      ),
    );
  }
}

/// The supporting colour for a balance direction. Always shown with the
/// direction label, never alone.
Color balanceColor(BuildContext context, BalanceKind kind) {
  final semantic = context.semanticColors;
  return switch (kind) {
    BalanceKind.customerOwes => semantic.receivable,
    BalanceKind.youOweSupplier => semantic.payable,
    BalanceKind.customerAdvance ||
    BalanceKind.supplierAdvance => semantic.advance,
    BalanceKind.settled => semantic.neutral,
  };
}

/// The supporting icon for a balance direction.
IconData balanceIcon(BalanceKind kind) => AppIcons.forBalance(kind);

/// Semantic colour for an individual transaction event (not a running balance).
///
/// Distinct from [balanceColor]: a customer payment is money coming IN
/// (receivable/forest green), never a "Customer advance" blue label.
Color transactionColor(BuildContext context, TransactionType type) {
  final semantic = context.semanticColors;
  return switch (type) {
    TransactionType.customerPayment ||
    TransactionType.supplierRefund => semantic.receivable,
    TransactionType.supplierPayment ||
    TransactionType.customerRefund ||
    TransactionType.expense => semantic.payable,
    TransactionType.customerCredit ||
    TransactionType.supplierPurchase => semantic.neutral,
    TransactionType.transactionReversal => semantic.warning,
    TransactionType.openingBalance ||
    TransactionType.cashAdjustment ||
    TransactionType.bankAdjustment ||
    TransactionType.partyAdjustment ||
    TransactionType.customerSalesReturn ||
    TransactionType.supplierPurchaseReturn => semantic.advance,
  };
}

/// A crisp tonal icon badge representing a [TransactionType].
class TransactionIconBadge extends StatelessWidget {
  const TransactionIconBadge({
    required this.type,
    this.size = 34,
    super.key,
  });

  final TransactionType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tint = transactionColor(context, type);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tint.withValues(alpha: 0.10),
          borderRadius: AppRadius.badge,
        ),
        child: Icon(
          AppIcons.forTransaction(type),
          size: AppSizes.iconSm,
          color: tint,
        ),
      ),
    );
  }
}

/// A balance with its direction in words, an icon and a supporting colour.
///
/// The label carries the meaning ("Customer owes", "Customer advance"); the
/// amount is always shown as a magnitude so a minus sign is never the only
/// clue to direction (UI spec 3.2).
class BalanceSummary extends StatelessWidget {
  const BalanceSummary({
    required this.kind,
    required this.amount,
    this.amountStyle,
    super.key,
  });

  final BalanceKind kind;

  /// The balance; its sign is ignored for display.
  final Money amount;
  final TextStyle? amountStyle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = balanceColor(context, kind);
    final icon = balanceIcon(kind);
    final label = context.l10n.balanceLabel(kind);
    final formatted = MoneyFormatter.format(amount.abs());

    return Semantics(
      label: context.l10n.amountSemantics(label, formatted),
      container: true,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: AppSizes.iconXs, color: color),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          MoneyText(
            amount.abs(),
            style: amountStyle ?? theme.textTheme.headlineSmall,
            color: theme.colorScheme.onSurface,
          ),
        ],
      ),
    );
  }
}
