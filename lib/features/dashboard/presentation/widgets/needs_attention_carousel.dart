import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';
import 'package:smart_khata/features/dashboard/domain/dashboard.dart';
import 'package:smart_khata/features/dashboard/presentation/widgets/shop_share_formatter.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';

/// Actionable horizontal priority queue surfaced directly on Home.
///
/// Keeps customer receivables, supplier payables, and customer credit-limit
/// alerts strictly distinct (Invariant 4) while enabling 1-tap Remind,
/// Collect, Pay now, or Open Khata actions.
class NeedsAttentionCarousel extends StatelessWidget {
  const NeedsAttentionCarousel({
    required this.shopName,
    required this.alerts,
    required this.privacyHidden,
    super.key,
  });

  final String shopName;
  final List<ActionableAlert> alerts;
  final bool privacyHidden;

  @override
  Widget build(BuildContext context) {
    if (alerts.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.homeNeedsAttention,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              GlassPill(
                onTap: () {
                  AppHaptics.light();
                  context.go(AppRoutes.reportsFor('aging'));
                },
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.homeAttentionCount(alerts.length),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      AppIcons.chevronRight,
                      size: 14,
                      color: scheme.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < alerts.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm + 2),
                  _AlertCard(
                    shopName: shopName,
                    alert: alerts[i],
                    privacyHidden: privacyHidden,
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

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.shopName,
    required this.alert,
    required this.privacyHidden,
  });

  final String shopName;
  final ActionableAlert alert;
  final bool privacyHidden;

  static const String _masked = '₹ •••••';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final isGlass = context.isLiquidGlass;
    final isDark = theme.brightness == Brightness.dark;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final cardWidth = (textScale > 1.35 ? 268.0 : 242.0).clamp(
      232.0,
      MediaQuery.sizeOf(context).width - AppSpacing.lg * 2,
    );

    final (accent, icon, urgencyLabel) = switch (alert.kind) {
      ActionableAlertKind.overdueCustomer => (
        semantic.warning,
        AppIcons.clock,
        alert.daysCount > 0
            ? l10n.homeAlertOverdueDays(alert.daysCount)
            : l10n.homeAlertDueToday,
      ),
      ActionableAlertKind.overdueSupplier => (
        semantic.payable,
        AppIcons.supplierPurchase,
        alert.daysCount > 0
            ? l10n.homeAlertOverdueDays(alert.daysCount)
            : alert.daysCount == 0
            ? l10n.homeAlertDueToday
            : l10n.homeAlertDueInDays(alert.daysCount.abs()),
      ),
      ActionableAlertKind.nearCreditLimit => (
        scheme.primary,
        AppIcons.creditLimit,
        l10n.homeAlertCreditLimitUsed(alert.utilizationPercent),
      ),
    };

    final amountText = privacyHidden
        ? _masked
        : MoneyFormatter.format(alert.amount);

    final subtitle = switch (alert.kind) {
      ActionableAlertKind.nearCreditLimit =>
        privacyHidden
            ? _masked
            : l10n.partyCreditLimitValue(
                MoneyFormatter.format(alert.secondaryAmount ?? alert.amount),
              ),
      ActionableAlertKind.overdueCustomer ||
      ActionableAlertKind.overdueSupplier => l10n.homeAlertBillsCount(
        alert.billCount,
      ),
    };

    final inner = Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 12, color: accent),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          urgencyLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  subtitle,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            alert.partyName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amountText,
              style: AppTheme.amountStyle(theme.textTheme.titleLarge)?.copyWith(
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
          ),
          if (alert.kind == ActionableAlertKind.nearCreditLimit) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: SizedBox(
                height: 5,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: accent.withValues(alpha: isDark ? 0.22 : 0.14),
                    ),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: (alert.utilizationPercent / 100.0).clamp(
                        0.08,
                        1.0,
                      ),
                      child: ColoredBox(
                        color: alert.utilizationPercent >= 100
                            ? semantic.payable
                            : semantic.warning,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          const Spacer(),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _buildActions(context, accent, semantic),
          ),
        ],
      ),
    );

    void openParty() {
      AppHaptics.light();
      unawaited(context.push(AppRoutes.partyDetail(alert.partyId)));
    }

    return SizedBox(
      width: cardWidth,
      child: TactileScale(
        scale: 0.985,
        child: isGlass
            ? GlassSurface(
                padding: EdgeInsets.zero,
                tintColor: accent.withValues(alpha: isDark ? 0.08 : 0.05),
                onTap: openParty,
                child: inner,
              )
            : Material(
                color: scheme.surfaceContainerLowest,
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.card,
                  side: BorderSide(
                    color: accent.withValues(alpha: isDark ? 0.36 : 0.24),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(onTap: openParty, child: inner),
              ),
      ),
    );
  }

  List<Widget> _buildActions(
    BuildContext context,
    Color accent,
    AppSemanticColors semantic,
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return switch (alert.kind) {
      ActionableAlertKind.overdueCustomer => [
        _ActionMiniButton(
          label: l10n.homeActionRemind,
          icon: AppIcons.remind,
          filled: false,
          tint: scheme.onSurface,
          onTap: () => unawaited(
            ShopShareFormatter.copyPaymentReminder(
              context,
              partyName: alert.partyName,
              shopName: shopName,
              amount: alert.amount,
              phone: alert.phone,
            ),
          ),
        ),
        _ActionMiniButton(
          label: l10n.homeActionCollect,
          icon: AppIcons.moneyIn,
          filled: true,
          tint: semantic.receivable,
          onTap: () {
            AppHaptics.light();
            unawaited(
              context.push(
                AppRoutes.entry(
                  EntryType.customerPayment,
                  partyId: alert.partyId,
                  amountPaise: alert.amount.paise,
                ),
              ),
            );
          },
        ),
      ],
      ActionableAlertKind.overdueSupplier => [
        _ActionMiniButton(
          label: l10n.homeActionPayNow,
          icon: AppIcons.moneyOut,
          filled: true,
          tint: semantic.payable,
          onTap: () {
            AppHaptics.light();
            unawaited(
              context.push(
                AppRoutes.entry(
                  EntryType.supplierPayment,
                  partyId: alert.partyId,
                  amountPaise: alert.amount.paise,
                ),
              ),
            );
          },
        ),
      ],
      ActionableAlertKind.nearCreditLimit => [
        _ActionMiniButton(
          label: l10n.homeActionOpenKhata,
          icon: AppIcons.creditGiven,
          filled: false,
          tint: scheme.primary,
          onTap: () {
            AppHaptics.light();
            unawaited(context.push(AppRoutes.partyDetail(alert.partyId)));
          },
        ),
      ],
    };
  }
}

class _ActionMiniButton extends StatelessWidget {
  const _ActionMiniButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.tint,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Material(
      color: filled
          ? tint
          : theme.colorScheme.onSurface.withValues(alpha: isDark ? 0.10 : 0.06),
      borderRadius: BorderRadius.circular(AppRadius.pill),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 13,
                color: filled ? Colors.white : tint,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: filled ? Colors.white : tint,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
