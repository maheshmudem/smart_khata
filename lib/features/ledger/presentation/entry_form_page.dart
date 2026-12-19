import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/date_time/shop_time_zone.dart';
import 'package:smart_khata/core/domain/balance_kind.dart';
import 'package:smart_khata/core/domain/contact_text.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/app_buttons.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/app_text_fields.dart';
import 'package:smart_khata/core/widgets/bill_calculator_sheet.dart';
import 'package:smart_khata/core/widgets/dialogs.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/money_text.dart';
import 'package:smart_khata/core/widgets/payment_mode_selector.dart';
import 'package:smart_khata/core/widgets/quick_amount_bar.dart';
import 'package:smart_khata/core/widgets/receipt_paper.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/ledger/presentation/entry_form_bloc.dart';
import 'package:smart_khata/features/ledger/presentation/widgets/bill_share_sheet.dart';
import 'package:smart_khata/l10n/generated/app_localizations.dart';

/// The title for each entry type.
String entryTitle(AppLocalizations l10n, EntryType type) => switch (type) {
  EntryType.customerCredit => l10n.actionGiveCredit,
  EntryType.customerPayment => l10n.actionReceivePayment,
  EntryType.supplierPurchase => l10n.actionAddPurchase,
  EntryType.supplierPayment => l10n.actionPaySupplier,
};

/// WF-030 to WF-033: give credit, receive payment, add purchase, pay
/// supplier. Success is shown only after the commit returns.
class EntryFormPage extends StatelessWidget {
  const EntryFormPage({this.ledger, super.key});

  /// Optional ledger repository used to display the Instant Post-Save Proof
  /// Bill Sheet right after committing an entry.
  final LedgerRepository? ledger;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<EntryFormBloc, EntryFormState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        if (state.status != SubmitStatus.success) return;
        unawaited(_handleSaved(context, state));
      },
      builder: (context, state) => DiscardChangesGuard(
        isDirty: state.isDirty && state.status != SubmitStatus.success,
        child: AppScaffold(
          appBar: AppBar(title: Text(entryTitle(l10n, state.type))),
          body: state.isLoading
              ? const LoadingView()
              : Column(
                  children: [
                    Expanded(child: _Fields(state: state)),
                    _SaveBar(state: state),
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _handleSaved(BuildContext context, EntryFormState state) async {
    final l10n = context.l10n;
    final repo = ledger;
    final txId = state.postedTransactionId;
    if (repo != null && txId != null && txId.isNotEmpty) {
      await showPostSaveBillSheet(
        context,
        transactionId: txId,
        ledger: repo,
      );
      if (!context.mounted) return;
    } else {
      final after = state.balanceAfter;
      if (after != null) {
        final kind = BalanceKind.of(state.type.role, after);
        showSavedMessage(
          context,
          l10n.entrySaved(
            l10n.amountSemantics(
              l10n.balanceLabel(kind),
              MoneyFormatter.format(after.abs()),
            ),
          ),
        );
      }
    }
    if (context.mounted) context.pop();
  }
}

class _Fields extends StatelessWidget {
  const _Fields({required this.state});

  final EntryFormState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<EntryFormBloc>();
    final party = state.party;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm + 2,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (party == null)
            _PartyPicker(state: state)
          else ...[
            _SelectedParty(
              party: party,
              role: state.type.role,
              canChange: bloc.partyId == null,
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            _AmountAndDetailsCard(
              key: ValueKey('entry-fields-${party.accountId}'),
              state: state,
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            _Review(state: state),
          ],
        ],
      ),
    );
  }
}

class _AmountAndDetailsCard extends StatefulWidget {
  const _AmountAndDetailsCard({required this.state, super.key});

  final EntryFormState state;

  @override
  State<_AmountAndDetailsCard> createState() => _AmountAndDetailsCardState();
}

class _AmountAndDetailsCardState extends State<_AmountAndDetailsCard> {
  late final TextEditingController _amountController = TextEditingController(
    text: widget.state.amount == null
        ? ''
        : MoneyFormatter.toInputText(widget.state.amount!),
  );
  late final TextEditingController _noteController = TextEditingController(
    text: widget.state.note,
  );

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _applyAmount(Money value) {
    final clamped = value.paise > Money.maxPaise
        ? Money.fromPaise(Money.maxPaise)
        : value;
    final text = MoneyFormatter.toInputText(clamped);
    _amountController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    context.read<EntryFormBloc>().add(EntryAmountChanged(clamped));
  }

  Future<void> _openCalculator() async {
    final result = await showBillCalculatorSheet(
      context,
      initialAmount: widget.state.amount,
    );
    if (result == null || !mounted) return;
    _applyAmount(result.amount);
    if (result.breakdown case final breakdown?) {
      final merged = _noteController.text.trim().isEmpty
          ? breakdown
          : '${_noteController.text.trim()} ($breakdown)';
      final capped = merged.length > 200 ? merged.substring(0, 200) : merged;
      _noteController.value = TextEditingValue(
        text: capped,
        selection: TextSelection.collapsed(offset: capped.length),
      );
      context.read<EntryFormBloc>().add(EntryNoteChanged(capped));
    }
  }

  void _applyQuickNote(String tag) {
    AppHaptics.selection();
    final current = _noteController.text.trim();
    final next = current.isEmpty
        ? tag
        : current.toLowerCase().contains(tag.toLowerCase())
        ? current
        : '$current, $tag';
    final capped = next.length > 200 ? next.substring(0, 200) : next;
    _noteController.value = TextEditingValue(
      text: capped,
      selection: TextSelection.collapsed(offset: capped.length),
    );
    context.read<EntryFormBloc>().add(EntryNoteChanged(capped));
  }

  List<String> _noteSuggestions(AppLocalizations l10n, EntryType type) =>
      switch (type) {
        EntryType.customerCredit => [
          l10n.quickNoteGroceries,
          l10n.quickNoteRiceDal,
          l10n.quickNoteOilSpices,
          l10n.quickNoteMonthlyRation,
        ],
        EntryType.customerPayment => [
          l10n.quickNoteCounterCash,
          l10n.quickNoteUpiPayment,
          l10n.quickNotePartPayment,
          l10n.quickNoteFullSettlement,
        ],
        EntryType.supplierPurchase => [
          l10n.quickNoteWholesaleStock,
          l10n.quickNoteRiceDal,
          l10n.quickNoteOilSpices,
          l10n.quickNoteBeverages,
        ],
        EntryType.supplierPayment => [
          l10n.quickNoteBankTransfer,
          l10n.quickNoteUpiPayment,
          l10n.quickNoteCounterCash,
          l10n.quickNotePartPayment,
        ],
      };

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final l10n = context.l10n;
    final bloc = context.read<EntryFormBloc>();
    final amountError = state.errors[EntryFields.amount];
    final party = state.party!;
    final showFullDue = state.type.isPayment && party.balance.isPositive;
    final accent = transactionColor(context, state.type.transactionType);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeroAmountStage(
          controller: _amountController,
          label: l10n.amountLabel,
          accentColor: accent,
          onCalculatorTap: () => unawaited(_openCalculator()),
          errorText: amountError == null
              ? null
              : l10n.validationMessage(amountError),
          onChanged: (m) => bloc.add(EntryAmountChanged(m)),
          bottom: QuickAmountBar(
            fullDue: showFullDue ? party.balance : null,
            fullDueLabel: l10n.quickFullDue,
            onSetExact: _applyAmount,
            onAdd: (delta) =>
                _applyAmount((state.amount ?? Money.zero) + delta),
          ),
        ),
        const SizedBox(height: AppSpacing.sm + 2),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.type.isPayment) ...[
                Text(
                  l10n.entryMethodLabel,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                PaymentModeSelector(
                  methods: offeredPaymentMethods,
                  selected: state.method,
                  onSelected: (method) => bloc.add(EntryMethodChanged(method)),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (state.type.isCharge) ...[
                _DueDateSection(dueAt: state.dueAt),
                const SizedBox(height: AppSpacing.md),
              ],
              AppTextField(
                controller: _noteController,
                label: l10n.entryNoteLabel,
                helperText: l10n.entryNoteHint,
                leadingIcon: AppIcons.stickyNote,
                leadingTint: accent,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 200,
                onChanged: (v) => bloc.add(EntryNoteChanged(v)),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: l10n.billRefLabel,
                helperText: state.type.isPayment
                    ? l10n.billRefHintPayment
                    : l10n.billRefHintCharge,
                leadingIcon: AppIcons.receipt,
                leadingTint: accent,
                initialValue: state.referenceNumber,
                textCapitalization: TextCapitalization.characters,
                maxLength: 64,
                onChanged: (v) => bloc.add(EntryReferenceChanged(v)),
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (i, tag) in _noteSuggestions(
                      l10n,
                      state.type,
                    ).indexed) ...[
                      if (i > 0) const SizedBox(width: AppSpacing.xs + 2),
                      GlassPill(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        onTap: () => _applyQuickNote(tag),
                        child: Text(
                          tag,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Search and pick the customer or supplier, or add a new one.
class _PartyPicker extends StatelessWidget {
  const _PartyPicker({required this.state});

  final EntryFormState state;

  Future<void> _addNew(BuildContext context) async {
    final bloc = context.read<EntryFormBloc>();
    final partyId = await context.push<String>(
      AppRoutes.partyNewToPick(state.type.role),
    );
    if (partyId != null) bloc.add(EntryPartyCreated(partyId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bloc = context.read<EntryFormBloc>();
    final isCustomer = state.type.role == PartyRole.customer;
    final partyError = state.errors[EntryFields.party];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isCustomer ? l10n.entryChooseCustomer : l10n.entryChooseSupplier,
          style: theme.textTheme.titleMedium,
        ),
        if (partyError != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              l10n.entryPartyRequired,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        PartySearchField(
          hintText: l10n.partiesSearchHint,
          onChanged: (text) => bloc.add(EntrySearchChanged(text)),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: Container(
                  width: AppSizes.avatar,
                  height: AppSizes.avatar,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: AppRadius.control,
                  ),
                  child: Icon(
                    isCustomer ? AppIcons.addCustomer : AppIcons.addSupplier,
                    color: scheme.onPrimary,
                    size: AppSizes.iconMd,
                  ),
                ),
                title: Text(
                  isCustomer ? l10n.actionAddCustomer : l10n.actionAddSupplier,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                  ),
                ),
                trailing: Icon(
                  AppIcons.chevronRight,
                  size: AppSizes.iconSm,
                  color: scheme.primary,
                ),
                onTap: () => unawaited(_addNew(context)),
              ),
              ...switch (state.candidates) {
                Loading() => const [
                  Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: LoadingView(),
                  ),
                ],
                LoadFailed() => [
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(l10n.errorLoadFailed),
                  ),
                ],
                Loaded(value: final items) when items.isEmpty => [
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      l10n.entryNoMatch,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
                Loaded(value: final items) => [
                  for (final item in items) ...[
                    const Divider(indent: AppSpacing.lg),
                    InkWell(
                      onTap: () {
                        AppHaptics.selection();
                        bloc.add(EntryPartyPicked(item));
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        child: Row(
                          children: [
                            PartyAvatar(name: item.name),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  if (item.phone case final phone?)
                                    Text(
                                      ContactText.displayPhone(phone),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Flexible(
                              child: _BalanceChip(
                                kind: BalanceKind.of(item.role, item.balance),
                                amount: item.balance,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              },
            ],
          ),
        ),
      ],
    );
  }
}

class _SelectedParty extends StatelessWidget {
  const _SelectedParty({
    required this.party,
    required this.role,
    required this.canChange,
  });

  final EntryParty party;
  final PartyRole role;
  final bool canChange;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final phone = party.phone;
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          PartyAvatar(name: party.name),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(party.name, style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xxs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusPill(
                      label: l10n.roleLabel(role),
                      backgroundColor: role == PartyRole.customer
                          ? scheme.primaryContainer
                          : scheme.secondaryContainer,
                      foregroundColor: role == PartyRole.customer
                          ? scheme.onPrimaryContainer
                          : scheme.onSecondaryContainer,
                    ),
                    if (phone != null)
                      Text(
                        ContactText.displayPhone(phone),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (canChange)
            TextButton(
              onPressed: () {
                AppHaptics.selection();
                context.read<EntryFormBloc>().add(const EntryPartyCleared());
              },
              child: Text(l10n.entryChangeParty),
            ),
        ],
      ),
    );
  }
}

/// Due-date quick preset pills (`Tomorrow`, `In 7 days`, `In 15 days`,
/// `In 30 days`, `Pick date`) plus removable active date display.
class _DueDateSection extends StatelessWidget {
  const _DueDateSection({required this.dueAt});

  final DateTime? dueAt;

  void _setOffsetDays(BuildContext context, int days) {
    AppHaptics.selection();
    final bloc = context.read<EntryFormBloc>();
    final zone = ShopTimeZone.resolve(ShopTimeZone.defaultName);
    final today = BusinessDate.fromInstant(bloc.nowUtc, zone);
    final target = today.addDays(days);
    bloc.add(EntryDueDateChanged(target.startUtc(zone)));
  }

  Future<void> _pick(BuildContext context) async {
    final bloc = context.read<EntryFormBloc>();
    final zone = ShopTimeZone.resolve(ShopTimeZone.defaultName);
    final today = bloc.nowUtc;
    final picked = await showDatePicker(
      context: context,
      initialDate: today.add(const Duration(days: 7)),
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today.add(const Duration(days: 365 * 3)),
    );
    if (picked == null) return;
    bloc.add(
      EntryDueDateChanged(
        BusinessDate(picked.year, picked.month, picked.day).startUtc(zone),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final due = dueAt;

    if (due != null) {
      final day = BusinessDate.fromInstant(
        due,
        ShopTimeZone.resolve(ShopTimeZone.defaultName),
      );
      final text = DateFormat.yMMMd(
        Localizations.localeOf(context).toLanguageTag(),
      ).format(DateTime.utc(day.year, day.month, day.day));
      return InputDecorator(
        decoration: InputDecoration(
          labelText: l10n.entryDueDate,
          prefixIcon: const Icon(AppIcons.calendar, size: AppSizes.iconSm),
          suffixIcon: IconButton(
            tooltip: l10n.entryRemoveDueDate,
            icon: const Icon(AppIcons.close, size: AppSizes.iconSm),
            onPressed: () {
              AppHaptics.selection();
              context.read<EntryFormBloc>().add(
                const EntryDueDateChanged(null),
              );
            },
          ),
        ),
        child: InkWell(
          onTap: () => unawaited(_pick(context)),
          child: Text(text, style: theme.textTheme.bodyLarge),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.entryAddDueDate,
          style: theme.textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ActionChip(
                label: Text(l10n.dueTomorrow),
                onPressed: () => _setOffsetDays(context, 1),
              ),
              const SizedBox(width: AppSpacing.sm),
              ActionChip(
                label: Text(l10n.dueInDays(7)),
                onPressed: () => _setOffsetDays(context, 7),
              ),
              const SizedBox(width: AppSpacing.sm),
              ActionChip(
                label: Text(l10n.dueInDays(15)),
                onPressed: () => _setOffsetDays(context, 15),
              ),
              const SizedBox(width: AppSpacing.sm),
              ActionChip(
                label: Text(l10n.dueInDays(30)),
                onPressed: () => _setOffsetDays(context, 30),
              ),
              const SizedBox(width: AppSpacing.sm),
              ActionChip(
                avatar: const Icon(AppIcons.calendar, size: AppSizes.iconXs),
                label: Text(l10n.duePickDate),
                onPressed: () => unawaited(_pick(context)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Receipt-style balance impact preview: current balance, this entry, and
/// resulting balance with direction in plain words.
class _Review extends StatelessWidget {
  const _Review({required this.state});

  final EntryFormState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final party = state.party!;
    final role = state.type.role;
    final after = state.preview!;
    final excess = state.excess;
    final changeColor = transactionColor(context, state.type.transactionType);

    Widget line(String caption, Widget value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              caption,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerRight,
              child: value,
            ),
          ),
        ],
      ),
    );

    return ReceiptPaperCard(
      topAccentColor: changeColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                AppIcons.receipt,
                size: AppSizes.iconSm,
                color: changeColor,
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    Text(
                      l10n.reviewTitle,
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      l10n.receiptHeaderSlip,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const ReceiptDashedDivider(verticalPadding: AppSpacing.sm),
          line(
            l10n.reviewCurrent,
            _BalanceChip(
              kind: BalanceKind.of(role, party.balance),
              amount: party.balance,
            ),
          ),
          line(
            l10n.reviewThisEntry,
            Text(
              '${state.change.isNegative ? '−' : '+'}'
              '${MoneyFormatter.format(state.change.abs())}',
              textAlign: TextAlign.end,
              style: AppTheme.amountStyle(
                theme.textTheme.titleSmall,
              )?.copyWith(color: changeColor),
            ),
          ),
          const ReceiptDashedDivider(
            verticalPadding: AppSpacing.xs,
            showNotches: true,
          ),
          line(
            l10n.reviewAfter,
            _BalanceChip(
              kind: BalanceKind.of(role, after),
              amount: after,
              emphasised: true,
            ),
          ),
          if (excess.isPositive) ...[
            const SizedBox(height: AppSpacing.sm),
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.secondaryContainer,
                borderRadius: AppRadius.control,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      AppIcons.info,
                      size: AppSizes.iconSm,
                      color: scheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.entryExcessAdvance(MoneyFormatter.format(excess)),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BalanceChip extends StatelessWidget {
  const _BalanceChip({
    required this.kind,
    required this.amount,
    this.emphasised = false,
  });

  final BalanceKind kind;
  final Money amount;
  final bool emphasised;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: l10n.amountSemantics(
        l10n.balanceLabel(kind),
        MoneyFormatter.format(amount.abs()),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          MoneyText(
            amount.abs(),
            style: emphasised
                ? theme.textTheme.titleLarge
                : theme.textTheme.titleSmall,
          ),
          Text(
            l10n.balanceLabel(kind),
            textAlign: TextAlign.end,
            style: theme.textTheme.labelSmall?.copyWith(
              color: balanceColor(context, kind),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.state});

  final EntryFormState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final failure = state.failure;
    return FormActionBar(
      children: [
        if (failure != null) ...[
          InlineError(message: l10n.failureMessage(failure)),
          const SizedBox(height: AppSpacing.md),
        ],
        AppPrimaryButton(
          label: l10n.actionSave,
          icon: AppIcons.check,
          isLoading: state.status == SubmitStatus.submitting,
          onPressed: state.party == null
              ? null
              : () => context.read<EntryFormBloc>().add(
                  const EntryFormSubmitted(),
                ),
        ),
      ],
    );
  }
}
