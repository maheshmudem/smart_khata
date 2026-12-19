import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/app_buttons.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/app_text_fields.dart';
import 'package:smart_khata/core/widgets/bill_calculator_sheet.dart';
import 'package:smart_khata/core/widgets/dialogs.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/payment_mode_selector.dart';
import 'package:smart_khata/core/widgets/quick_amount_bar.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';
import 'package:smart_khata/features/expenses/domain/expense.dart';
import 'package:smart_khata/features/expenses/presentation/expense_form_bloc.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/ledger/presentation/widgets/bill_share_sheet.dart';

/// WF-042: Shop expense entry screen (SK-0603) with Hero Amount Stage and
/// bespoke Kirana category icon medallions.
class ExpenseFormPage extends StatefulWidget {
  const ExpenseFormPage({this.ledger, super.key});

  /// Optional ledger repository powering the Post-Save Expense Voucher sheet.
  final LedgerRepository? ledger;

  @override
  State<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends State<ExpenseFormPage> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final initial = context.read<ExpenseFormBloc>().state;
    if (initial.amount != null) {
      _amountController.text = MoneyFormatter.toInputText(initial.amount!);
    }
    if (initial.note.isNotEmpty) {
      _noteController.text = initial.note;
    }
  }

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
    context.read<ExpenseFormBloc>().add(ExpenseAmountChanged(clamped));
  }

  Future<void> _openCalculator(Money? current) async {
    final result = await showBillCalculatorSheet(
      context,
      initialAmount: current,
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
      context.read<ExpenseFormBloc>().add(ExpenseNoteChanged(capped));
    }
  }

  Future<void> _promptNewCategory(BuildContext context) async {
    final l10n = context.l10n;
    final bloc = context.read<ExpenseFormBloc>();
    var typed = '';
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.expenseNewCategoryTitle),
        content: TextField(
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l10n.expenseCategoryLabel,
            hintText: l10n.expenseNewCategoryHint,
          ),
          onChanged: (v) => typed = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(typed.trim()),
            child: Text(l10n.actionSave),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      bloc.add(ExpenseCategoryAdded(name));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;

    return BlocConsumer<ExpenseFormBloc, ExpenseFormState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        if (state.status != SubmitStatus.success) return;
        unawaited(_handleSaved(context, state));
      },
      builder: (context, state) {
        final bloc = context.read<ExpenseFormBloc>();
        final amountError = state.errors[ExpenseFields.amount];
        final categoryError = state.errors[ExpenseFields.category];

        return DiscardChangesGuard(
          isDirty: state.isDirty && state.status != SubmitStatus.success,
          child: AppScaffold(
            appBar: AppBar(title: Text(l10n.expenseFormTitle)),
            body: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      HeroAmountStage(
                        controller: _amountController,
                        label: l10n.amountLabel,
                        accentColor: semantic.warning,
                        onCalculatorTap: () =>
                            unawaited(_openCalculator(state.amount)),
                        errorText: amountError == null
                            ? null
                            : l10n.validationMessage(amountError),
                        onChanged: (m) => bloc.add(ExpenseAmountChanged(m)),
                        bottom: QuickAmountBar(
                          increments: [
                            Money.fromPaise(5000),
                            Money.fromPaise(10000),
                            Money.fromPaise(50000),
                            Money.fromPaise(100000),
                          ],
                          onAdd: (delta) => _applyAmount(
                            (state.amount ?? Money.zero) + delta,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: AppSpacing.sm,
                              children: [
                                Text(
                                  l10n.expenseCategoryLabel,
                                  style: theme.textTheme.labelLarge,
                                ),
                                TextButton.icon(
                                  onPressed: () =>
                                      unawaited(_promptNewCategory(context)),
                                  icon: const Icon(
                                    AppIcons.add,
                                    size: AppSizes.iconXs,
                                  ),
                                  label: Text(l10n.expenseAddCategory),
                                ),
                              ],
                            ),
                            if (categoryError != null)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.xs,
                                ),
                                child: Text(
                                  l10n.expenseCategoryRequired,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.error,
                                  ),
                                ),
                              ),
                            const SizedBox(height: AppSpacing.xs),
                            switch (state.categories) {
                              Loading() => const SizedBox(
                                height: 64,
                                child: LoadingView(),
                              ),
                              LoadFailed() => Text(
                                l10n.errorLoadFailed,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.error,
                                ),
                              ),
                              Loaded(value: final categories) => Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.sm,
                                children: [
                                  for (final cat in categories)
                                    _CategoryMedallionChip(
                                      name: cat.name,
                                      selected: state.categoryId == cat.id,
                                      onTap: () {
                                        AppHaptics.selection();
                                        bloc.add(
                                          ExpenseCategorySelected(cat.id),
                                        );
                                      },
                                    ),
                                ],
                              ),
                            },
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l10n.entryMethodLabel,
                              style: theme.textTheme.labelLarge,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            PaymentModeSelector(
                              methods: offeredPaymentMethods,
                              selected: state.method,
                              onSelected: (method) =>
                                  bloc.add(ExpenseMethodChanged(method)),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppTextField(
                              label: l10n.expensePayeeLabel,
                              helperText: l10n.expensePayeeHint,
                              leadingIcon: AppIcons.user,
                              leadingTint: scheme.primary,
                              initialValue: state.payee,
                              textCapitalization: TextCapitalization.words,
                              maxLength: 100,
                              onChanged: (v) =>
                                  bloc.add(ExpensePayeeChanged(v)),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppTextField(
                              controller: _noteController,
                              label: l10n.entryNoteLabel,
                              leadingIcon: AppIcons.stickyNote,
                              leadingTint: semantic.warning,
                              textCapitalization: TextCapitalization.sentences,
                              maxLength: 200,
                              onChanged: (v) => bloc.add(ExpenseNoteChanged(v)),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppTextField(
                              label: l10n.billRefLabel,
                              helperText: l10n.billRefHintPayment,
                              leadingIcon: AppIcons.receipt,
                              leadingTint: semantic.warning,
                              initialValue: state.referenceNumber,
                              textCapitalization: TextCapitalization.characters,
                              maxLength: 64,
                              onChanged: (v) =>
                                  bloc.add(ExpenseReferenceChanged(v)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                FormActionBar(
                  children: [
                    if (state.failure case final failure?) ...[
                      InlineError(message: l10n.failureMessage(failure)),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    AppPrimaryButton(
                      label: l10n.actionSave,
                      icon: AppIcons.check,
                      isLoading: state.status == SubmitStatus.submitting,
                      onPressed: () => bloc.add(const ExpenseFormSubmitted()),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleSaved(
    BuildContext context,
    ExpenseFormState state,
  ) async {
    final repo = widget.ledger;
    final txId = state.savedTransactionId;
    if (repo != null && txId != null && txId.isNotEmpty) {
      await showPostSaveBillSheet(
        context,
        transactionId: txId,
        ledger: repo,
      );
      if (!context.mounted) return;
    } else {
      showSavedMessage(context, context.l10n.expenseSaved);
    }
    if (context.mounted) context.pop();
  }
}

class _CategoryMedallionChip extends StatelessWidget {
  const _CategoryMedallionChip({
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isGlass = context.isLiquidGlass;
    final isLight = theme.brightness == Brightness.light;
    final icon = AppIcons.forExpenseCategory(name);
    final tint = AppIcons.expenseCategoryTint(name, theme.brightness);

    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      child: TactileScale(
        child: AnimatedContainer(
          duration: AppDurations.fast,
          decoration: BoxDecoration(
            color: selected
                ? tint.withValues(alpha: isLight ? 0.14 : 0.28)
                : (isGlass
                      ? (isLight
                            ? Colors.white.withValues(alpha: 0.36)
                            : Colors.white.withValues(alpha: 0.08))
                      : scheme.surfaceContainerLowest),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected
                  ? tint
                  : (isGlass
                        ? Colors.white.withValues(alpha: isLight ? 0.88 : 0.16)
                        : scheme.outlineVariant),
              width: selected ? 1.6 : AppBorders.hairline,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? tint : tint.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        size: 13,
                        color: selected ? Colors.white : tint,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs + 2),
                    Flexible(
                      child: Text(
                        name,
                        softWrap: true,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurface,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
