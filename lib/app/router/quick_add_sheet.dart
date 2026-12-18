import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';

/// WF-011: Quick Add Bento sheet. Choosing an option opens its form; nothing
/// is ever posted directly from this sheet.
Future<void> showQuickAddSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => const GlassSheetFrame(child: _QuickAddSheet()),
  );
}

class _QuickAddSheet extends StatelessWidget {
  const _QuickAddSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final router = GoRouter.of(context);

    void open(String location) {
      AppHaptics.light();
      Navigator.of(context).pop();
      unawaited(router.push(location));
    }

    final entries = <_Option>[
      _Option(
        icon: AppIcons.creditGiven,
        title: l10n.quickAddGiveCredit,
        hint: l10n.quickAddGiveCreditHint,
        tint: scheme.primary,
        onTap: () => open(AppRoutes.entry(EntryType.customerCredit)),
      ),
      _Option(
        icon: AppIcons.moneyIn,
        title: l10n.quickAddReceivePayment,
        hint: l10n.quickAddReceivePaymentHint,
        tint: semantic.receivable,
        onTap: () => open(AppRoutes.entry(EntryType.customerPayment)),
      ),
      _Option(
        icon: AppIcons.supplierPurchase,
        title: l10n.quickAddSupplierPurchase,
        hint: l10n.quickAddSupplierPurchaseHint,
        tint: scheme.secondary,
        onTap: () => open(AppRoutes.entry(EntryType.supplierPurchase)),
      ),
      _Option(
        icon: AppIcons.moneyOut,
        title: l10n.quickAddPaySupplier,
        hint: l10n.quickAddPaySupplierHint,
        tint: semantic.payable,
        onTap: () => open(AppRoutes.entry(EntryType.supplierPayment)),
      ),
      _Option(
        icon: AppIcons.expense,
        title: l10n.quickAddExpense,
        hint: l10n.quickAddExpenseHint,
        tint: semantic.warning,
        onTap: () => open(AppRoutes.expenseNew),
      ),
      _Option(
        icon: AppIcons.dailyClose,
        title: l10n.quickAddCashCount,
        hint: l10n.quickAddCashCountHint,
        tint: semantic.advance,
        onTap: () => open(AppRoutes.dailyClose),
      ),
    ];

    final people = <_Option>[
      _Option(
        icon: AppIcons.addCustomer,
        title: l10n.actionAddCustomer,
        hint: l10n.quickAddAddCustomerHint,
        tint: scheme.primary,
        onTap: () => open(AppRoutes.partyNewFor(PartyRole.customer)),
      ),
      _Option(
        icon: AppIcons.addSupplier,
        title: l10n.actionAddSupplier,
        hint: l10n.quickAddAddSupplierHint,
        tint: scheme.secondary,
        onTap: () => open(AppRoutes.partyNewFor(PartyRole.supplier)),
      ),
    ];

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          children: [
            Text(l10n.quickAddTitle, style: theme.textTheme.headlineSmall),
            SectionHeader(
              title: l10n.quickAddSectionEntries,
              padding: const EdgeInsets.only(
                top: AppSpacing.md,
                bottom: AppSpacing.sm,
              ),
            ),
            for (var i = 0; i < entries.length; i += 2) ...[
              if (i > 0) const SizedBox(height: AppSpacing.sm),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _BentoOptionTile(option: entries[i])),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: i + 1 < entries.length
                          ? _BentoOptionTile(option: entries[i + 1])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ],
            SectionHeader(
              title: l10n.quickAddSectionPeople,
              padding: const EdgeInsets.only(
                top: AppSpacing.lg,
                bottom: AppSpacing.sm,
              ),
            ),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _BentoOptionTile(option: people[0])),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: _BentoOptionTile(option: people[1])),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Option {
  const _Option({
    required this.icon,
    required this.title,
    required this.hint,
    required this.tint,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String hint;
  final Color tint;
  final VoidCallback onTap;
}

class _BentoOptionTile extends StatelessWidget {
  const _BentoOptionTile({required this.option});

  final _Option option;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return TactileScale(
      child: AppCard(
        onTap: option.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconMedallion(
                  icon: option.icon,
                  tint: option.tint,
                  size: 36,
                  iconSize: 18,
                ),
                const Spacer(),
                Icon(
                  AppIcons.chevronRight,
                  size: 14,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              option.title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              option.hint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
