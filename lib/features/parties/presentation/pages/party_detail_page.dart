import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/core/domain/balance_kind.dart';
import 'package:smart_khata/core/domain/contact_text.dart';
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
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/dialogs.dart';
import 'package:smart_khata/core/widgets/khata_book_card.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/money_text.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/ledger/presentation/party_ledger.dart';
import 'package:smart_khata/features/ledger/presentation/transaction_detail_sheet.dart';
import 'package:smart_khata/features/parties/domain/party.dart';
import 'package:smart_khata/features/parties/domain/party_use_cases.dart';
import 'package:smart_khata/features/parties/presentation/bloc/party_detail_cubit.dart';
import 'package:smart_khata/features/parties/presentation/widgets/opening_balance_sheet.dart';

/// WF-022: one party's detail ledger. Dual-role parties toggle cleanly between
/// separate Customer and Supplier accounts without ever netting them.
class PartyDetailPage extends StatelessWidget {
  const PartyDetailPage({
    required this.postOpeningBalance,
    required this.newOperationId,
    required this.ledger,
    super.key,
  });

  final PostOpeningBalance postOpeningBalance;
  final String Function() newOperationId;
  final LedgerRepository ledger;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<PartyDetailCubit, PartyDetailState>(
      listenWhen: (a, b) => a.actionFailure != b.actionFailure,
      listener: (context, state) {
        final failure = state.actionFailure;
        if (failure == null) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.failureMessage(failure))),
        );
        context.read<PartyDetailCubit>().clearActionFailure();
      },
      builder: (context, state) {
        switch (state.details) {
          case Loading():
            return AppScaffold(
              appBar: AppBar(),
              body: const LoadingView(),
            );
          case LoadFailed():
            return AppScaffold(
              appBar: AppBar(),
              body: ErrorView(
                message: l10n.errorLoadFailed,
                onRetry: context.read<PartyDetailCubit>().retry,
              ),
            );
          case Loaded(value: null):
            return AppScaffold(
              appBar: AppBar(),
              body: EmptyState(
                icon: AppIcons.customer,
                title: l10n.errorNotFound,
              ),
            );
          case Loaded(value: final party?):
            return _Loaded(
              party: party,
              role: state.role ?? party.accounts.first.role,
              isUpdating: state.isUpdating,
              postOpeningBalance: postOpeningBalance,
              newOperationId: newOperationId,
              ledger: ledger,
            );
        }
      },
    );
  }
}

enum _MenuAction { archive, reactivate }

class _Loaded extends StatelessWidget {
  const _Loaded({
    required this.party,
    required this.role,
    required this.isUpdating,
    required this.postOpeningBalance,
    required this.newOperationId,
    required this.ledger,
  });

  final PartyDetails party;
  final PartyRole role;
  final bool isUpdating;
  final PostOpeningBalance postOpeningBalance;
  final String Function() newOperationId;
  final LedgerRepository ledger;

  void _openEntry(BuildContext context, EntryType type) {
    if (party.isArchived) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.errorPartyArchived)),
        );
      return;
    }
    unawaited(context.push(AppRoutes.entry(type, partyId: party.id)));
  }

  Future<void> _copyReminder(
    BuildContext context,
    PartyAccountSummary account,
  ) async {
    final l10n = context.l10n;
    AppHaptics.confirm();
    final text = l10n.reminderTemplate(
      party.name,
      l10n.appTitle,
      MoneyFormatter.format(account.balance.abs()),
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    showSavedMessage(context, l10n.reminderCopied);
  }

  Future<void> _onMenu(BuildContext context, _MenuAction action) async {
    final l10n = context.l10n;
    final cubit = context.read<PartyDetailCubit>();
    if (action == _MenuAction.archive) {
      final ok = await showConfirmDialog(
        context,
        title: l10n.archiveTitle,
        message: l10n.archiveBody,
        confirmLabel: l10n.actionArchive,
        cancelLabel: l10n.actionCancel,
        isDestructive: true,
      );
      if (ok) await cubit.setArchived(archived: true);
    } else {
      await cubit.setArchived(archived: false);
    }
  }

  Future<void> _addOpening(
    BuildContext context,
    PartyAccountSummary account,
  ) async {
    final posted = await showOpeningBalanceSheet(
      context,
      role: account.role,
      accountId: account.accountId,
      currentBalance: account.balance,
      postOpeningBalance: postOpeningBalance,
      operationId: newOperationId(),
    );
    if (posted && context.mounted) {
      showSavedMessage(context, context.l10n.openingBalanceSaved);
    }
  }

  Future<void> _openTransactionDetail(
    BuildContext context,
    String transactionId,
  ) async {
    final reversed = await showTransactionDetailSheet(
      context,
      transactionId: transactionId,
      ledger: ledger,
      reverseTransaction: ReverseTransaction(ledger),
      operationId: newOperationId(),
    );
    if (reversed && context.mounted) {
      showSavedMessage(context, context.l10n.reverseSaved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final cubit = context.read<PartyDetailCubit>();
    final account = party.account(role) ?? party.accounts.first;
    final isCustomer = account.role == PartyRole.customer;
    final canAddOpening = !account.hasOpeningBalance && !party.isArchived;

    return AppScaffold(
      appBar: AppBar(
        title: Text(party.name),
        actions: [
          PopupMenuButton<_MenuAction>(
            tooltip: l10n.tooltipMoreActions,
            enabled: !isUpdating,
            icon: const Icon(AppIcons.moreVertical),
            onSelected: (action) => unawaited(_onMenu(context, action)),
            itemBuilder: (_) => [
              if (party.isArchived)
                PopupMenuItem(
                  value: _MenuAction.reactivate,
                  child: Row(
                    children: [
                      const Icon(AppIcons.reactivate, size: AppSizes.iconSm),
                      const SizedBox(width: AppSpacing.sm),
                      Text(l10n.actionReactivate),
                    ],
                  ),
                )
              else
                PopupMenuItem(
                  value: _MenuAction.archive,
                  child: Row(
                    children: [
                      const Icon(AppIcons.archive, size: AppSizes.iconSm),
                      const SizedBox(width: AppSpacing.sm),
                      Text(l10n.actionArchive),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: _DualEntryBar(
        isCustomer: isCustomer,
        isArchived: party.isArchived,
        onCharge: () => _openEntry(context, EntryType.chargeFor(account.role)),
        onPayment: () =>
            _openEntry(context, EntryType.paymentFor(account.role)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          _ProfileHeader(
            party: party,
            account: account,
            onRoleSelected: (r) {
              AppHaptics.selection();
              cubit.selectRole(r);
            },
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  if (isCustomer && account.balance.isPositive)
                    ActionChip(
                      avatar: Icon(
                        AppIcons.remind,
                        size: AppSizes.iconXs,
                        color: semantic.receivable,
                      ),
                      label: Text(l10n.actionCopyReminder),
                      onPressed: () =>
                          unawaited(_copyReminder(context, account)),
                    ),
                  if (canAddOpening)
                    ActionChip(
                      avatar: Icon(
                        AppIcons.openingBalance,
                        size: AppSizes.iconXs,
                        color: semantic.advance,
                      ),
                      label: Text(l10n.openingBalanceTitle),
                      onPressed: () => unawaited(_addOpening(context, account)),
                    ),
                  ActionChip(
                    avatar: Icon(
                      AppIcons.edit,
                      size: AppSizes.iconXs,
                      color: scheme.onSurfaceVariant,
                    ),
                    label: Text(l10n.actionEdit),
                    onPressed: () {
                      AppHaptics.selection();
                      unawaited(context.push(AppRoutes.partyEdit(party.id)));
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              if (isCustomer && party.creditLimit != null) ...[
                _CreditLimitCard(
                  balance: account.balance,
                  limit: party.creditLimit!,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (party.isArchived) ...[
                _Notice(
                  icon: AppIcons.archive,
                  text: l10n.archivedBanner,
                  actionLabel: l10n.actionReactivate,
                  onAction: isUpdating
                      ? null
                      : () => unawaited(cubit.setArchived(archived: false)),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (account.hasOpeningBalance)
                _Notice(
                  icon: AppIcons.checkCircle,
                  text: l10n.openingBalanceRecorded,
                )
              else if (canAddOpening)
                AppCard(
                  onTap: () => unawaited(_addOpening(context, account)),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer,
                          borderRadius: AppRadius.control,
                        ),
                        child: Icon(
                          AppIcons.openingBalance,
                          size: AppSizes.iconMd,
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.openingBalanceAction,
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              l10n.openingBalanceIntro,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        AppIcons.chevronRight,
                        size: AppSizes.iconSm,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              BlocProvider(
                key: ValueKey(account.accountId),
                create: (_) => PartyLedgerCubit(ledger, account.accountId),
                child: PartyLedgerSection(
                  role: account.role,
                  onLineTap: (line) {
                    if (line.transactionId.isEmpty) return;
                    unawaited(
                      _openTransactionDetail(context, line.transactionId),
                    );
                  },
                ),
              ),
              SectionHeader(title: l10n.partyContactSection),
              _ContactCard(party: party),
            ],
          ),
        ],
      ),
    );
  }
}

/// Architectural gradient profile header with role pill, tappable copyable
/// phone chip (zero dangling middle-dots!), dual-role toggle, and hero balance.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.party,
    required this.account,
    required this.onRoleSelected,
  });

  final PartyDetails party;
  final PartyAccountSummary account;
  final ValueChanged<PartyRole> onRoleSelected;

  Future<void> _copyPhone(BuildContext context, String phone) async {
    AppHaptics.selection();
    await Clipboard.setData(ClipboardData(text: phone));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.phoneCopied)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isCustomer = account.role == PartyRole.customer;
    final kind = BalanceKind.of(account.role, account.balance);
    final label = l10n.balanceLabel(kind);
    final amountText = MoneyFormatter.format(account.balance.abs());
    final phone = party.phone;

    final roleBadge = party.roles.length == 2
        ? l10n.partyBothRoles
        : l10n.roleLabel(account.role);

    return KhataBookCard(
      gradient: isCustomer ? AppGradients.customers : AppGradients.suppliers,
      spineColor: isCustomer ? AppColors.brandCrimson : AppColors.brandIndigo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppGradients.onGradient.withValues(alpha: 0.14),
                  borderRadius: AppRadius.badge,
                ),
                child: Text(
                  PartyAvatar.initialsOf(party.name),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppGradients.onGradient,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppGradients.onGradient.withValues(alpha: 0.14),
                        borderRadius: AppRadius.badge,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xxs,
                        ),
                        child: Text(
                          roleBadge,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppGradients.onGradient,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    if (phone != null)
                      InkWell(
                        borderRadius: AppRadius.badge,
                        onTap: () => unawaited(_copyPhone(context, phone)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: AppSpacing.xxs,
                          ),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                const WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      right: AppSpacing.xs,
                                    ),
                                    child: Icon(
                                      AppIcons.phone,
                                      size: 12,
                                      color: AppGradients.onGradientMuted,
                                    ),
                                  ),
                                ),
                                TextSpan(text: ContactText.displayPhone(phone)),
                              ],
                            ),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppGradients.onGradientMuted,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (party.accounts.length > 1) ...[
            const SizedBox(height: AppSpacing.md),
            _RoleToggle(
              selected: account.role,
              onSelected: onRoleSelected,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Semantics(
            label: l10n.amountSemantics(label, amountText),
            container: true,
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      balanceIcon(kind),
                      size: AppSizes.iconXs,
                      color: AppGradients.onGradientMuted,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppGradients.onGradientMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AnimatedMoneyText(
                    account.balance.abs(),
                    style: theme.textTheme.displaySmall,
                    color: AppGradients.onGradient,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleToggle extends StatelessWidget {
  const _RoleToggle({required this.selected, required this.onSelected});

  final PartyRole selected;
  final ValueChanged<PartyRole> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isCustomer = selected == PartyRole.customer;
    final activeTextColor = isCustomer
        ? AppColors.brandForest
        : AppColors.brandIndigo;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppGradients.onGradient.withValues(alpha: 0.14),
        borderRadius: AppRadius.control,
        border: Border.all(
          color: AppGradients.onGradient.withValues(alpha: 0.18),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          children: [
            for (final role in const [PartyRole.customer, PartyRole.supplier])
              Expanded(
                child: Semantics(
                  button: true,
                  selected: role == selected,
                  child: InkWell(
                    borderRadius: AppRadius.badge,
                    onTap: () => onSelected(role),
                    child: AnimatedContainer(
                      duration: AppDurations.fast,
                      constraints: const BoxConstraints(
                        minHeight: AppSizes.minTouchTarget - 8,
                      ),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: role == selected
                            ? AppGradients.onGradient
                            : Colors.transparent,
                        borderRadius: AppRadius.badge,
                      ),
                      child: Text(
                        l10n.roleLabel(role),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: role == selected
                              ? activeTextColor
                              : AppGradients.onGradient,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Visual credit-limit utilization bar for customer accounts.
class _CreditLimitCard extends StatelessWidget {
  const _CreditLimitCard({required this.balance, required this.limit});

  final Money balance;
  final Money limit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;

    final used = balance.isPositive ? balance : Money.zero;
    final over = used > limit ? used - limit : Money.zero;
    // Percentage purely for progress bar rendering (never persisted money math).
    final ratio = limit.isPositive
        ? (used.paise / limit.paise).clamp(0.0, 1.0)
        : 0.0;
    final barColor = over.isPositive
        ? semantic.payable
        : ratio >= 0.8
        ? semantic.warning
        : semantic.receivable;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xxs,
            children: [
              Text(
                l10n.creditLimitLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                '${MoneyFormatter.format(used)} / '
                '${MoneyFormatter.format(limit)}',
                style: AppTheme.amountStyle(theme.textTheme.labelLarge),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: scheme.surfaceContainerHigh,
              color: barColor,
            ),
          ),
          if (over.isPositive) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.creditLimitExceeded(MoneyFormatter.format(over)),
              style: theme.textTheme.labelSmall?.copyWith(
                color: semantic.payable,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: AppRadius.control,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + AppSpacing.xxs,
        ),
        child: Row(
          children: [
            Icon(icon, size: AppSizes.iconSm, color: scheme.primary),
            const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
            Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
            if (actionLabel != null)
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({required this.party});

  final PartyDetails party;

  Future<void> _copy(BuildContext context, String phone) async {
    AppHaptics.selection();
    await Clipboard.setData(ClipboardData(text: phone));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.phoneCopied)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rows = <Widget>[
      if (party.phone case final phone?)
        InfoRow(
          icon: AppIcons.phone,
          label: l10n.phoneLabel,
          value: ContactText.displayPhone(phone),
          trailing: IconButton(
            tooltip: l10n.actionCopyNumber,
            icon: const Icon(AppIcons.copy, size: AppSizes.iconSm),
            onPressed: () => unawaited(_copy(context, phone)),
          ),
        ),
      if (party.alternatePhone case final alt?)
        InfoRow(
          icon: AppIcons.phone,
          label: l10n.partyAltPhoneLabel,
          value: ContactText.displayPhone(alt),
          trailing: IconButton(
            tooltip: l10n.actionCopyNumber,
            icon: const Icon(AppIcons.copy, size: AppSizes.iconSm),
            onPressed: () => unawaited(_copy(context, alt)),
          ),
        ),
      if (party.address case final address?)
        InfoRow(
          icon: AppIcons.shop,
          label: l10n.addressLabel,
          value: address,
        ),
      if (party.locality case final locality?)
        InfoRow(
          icon: AppIcons.tag,
          label: l10n.localityLabel,
          value: locality,
        ),
      if (party.creditLimit case final limit?)
        InfoRow(
          icon: AppIcons.cashBook,
          label: l10n.partyCreditLimitLabel,
          value: MoneyFormatter.format(limit),
        ),
      if (party.notes case final notes?)
        InfoRow(
          icon: AppIcons.info,
          label: l10n.partyNotesLabel,
          value: notes,
        ),
    ];
    if (rows.isEmpty) {
      return AppCard(
        child: Text(
          l10n.partyNoContact,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) const Divider(),
            row,
          ],
        ],
      ),
    );
  }
}

/// Sticky Khatabook-style dual-action bottom dock for 1-tap credit/payment
/// logging from anywhere inside a party's ledger.
class _DualEntryBar extends StatelessWidget {
  const _DualEntryBar({
    required this.isCustomer,
    required this.isArchived,
    required this.onCharge,
    required this.onPayment,
  });

  final bool isCustomer;
  final bool isArchived;
  final VoidCallback onCharge;
  final VoidCallback onPayment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;

    final chargeBg = isArchived
        ? scheme.surfaceContainerHighest
        : (isCustomer ? AppColors.brandSapphire : AppColors.brandIndigo);
    final paymentBg = isArchived
        ? scheme.surfaceContainerHighest
        : (isCustomer ? AppColors.brandEmerald : semantic.payable);
    final fg = isArchived ? scheme.onSurfaceVariant : Colors.white;
    final isGlass = context.isLiquidGlass;
    final isLight = theme.brightness == Brightness.light;

    Widget actionButton({
      required IconData icon,
      required String label,
      required Color bg,
      required VoidCallback onTap,
    }) {
      return TactileScale(
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: fg,
            minimumSize: const Size(48, 46),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm + 2,
              vertical: AppSpacing.sm,
            ),
          ),
          onPressed: () {
            AppHaptics.light();
            onTap();
          },
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: AppSizes.iconSm),
                const SizedBox(width: AppSpacing.xs + 2),
                Text(label),
              ],
            ),
          ),
        ),
      );
    }

    final barContent = SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm + 2,
        ),
        child: Row(
          children: [
            Expanded(
              child: actionButton(
                icon: isCustomer
                    ? AppIcons.creditGiven
                    : AppIcons.supplierPurchase,
                label: isCustomer
                    ? l10n.actionGiveCredit
                    : l10n.actionAddPurchase,
                bg: chargeBg,
                onTap: onCharge,
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: actionButton(
                icon: isCustomer ? AppIcons.moneyIn : AppIcons.moneyOut,
                label: isCustomer
                    ? l10n.actionReceivePayment
                    : l10n.actionPaySupplier,
                bg: paymentBg,
                onTap: onPayment,
              ),
            ),
          ],
        ),
      ),
    );

    if (isGlass) {
      return ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isLight
                    ? AppGlassColors.lightChromeFill
                    : AppGlassColors.darkChromeFill,
              ),
              border: Border(
                top: BorderSide(
                  color: Colors.white.withValues(alpha: isLight ? 0.90 : 0.18),
                  width: 1.1,
                ),
              ),
            ),
            child: barContent,
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
        boxShadow: isLight ? AppShadows.dock : null,
      ),
      child: barContent,
    );
  }
}
