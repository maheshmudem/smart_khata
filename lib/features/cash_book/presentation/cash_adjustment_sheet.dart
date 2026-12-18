import 'package:flutter/material.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/app_buttons.dart';
import 'package:smart_khata/core/widgets/app_text_fields.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/features/cash_book/domain/cash_book.dart';

/// Opens a guarded bottom sheet to post an explicit, reasoned cash or bank
/// adjustment (never auto-posted by a daily count — Invariant 7 & 12).
Future<bool> showCashAdjustmentSheet(
  BuildContext context, {
  required String moneyAccountId,
  required String accountName,
  required PostCashAdjustment postAdjustment,
  required String operationId,
  MovementDirection initialDirection = MovementDirection.inflow,
  Money? initialAmount,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => GlassSheetFrame(
      child: _CashAdjustmentSheet(
        moneyAccountId: moneyAccountId,
        accountName: accountName,
        postAdjustment: postAdjustment,
        operationId: operationId,
        initialDirection: initialDirection,
        initialAmount: initialAmount,
      ),
    ),
  );
  return saved ?? false;
}

class _CashAdjustmentSheet extends StatefulWidget {
  const _CashAdjustmentSheet({
    required this.moneyAccountId,
    required this.accountName,
    required this.postAdjustment,
    required this.operationId,
    required this.initialDirection,
    this.initialAmount,
  });

  final String moneyAccountId;
  final String accountName;
  final PostCashAdjustment postAdjustment;
  final String operationId;
  final MovementDirection initialDirection;
  final Money? initialAmount;

  @override
  State<_CashAdjustmentSheet> createState() => _CashAdjustmentSheetState();
}

class _CashAdjustmentSheetState extends State<_CashAdjustmentSheet> {
  late MovementDirection _direction = widget.initialDirection;
  late Money? _amount = widget.initialAmount;
  String _reason = '';
  bool _submitting = false;
  Map<String, ValidationError> _errors = const {};
  Failure? _failure;

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _errors = const {};
      _failure = null;
    });
    final result = await widget.postAdjustment(
      CashAdjustmentCommand(
        moneyAccountId: widget.moneyAccountId,
        direction: _direction,
        amount: _amount,
        reason: _reason,
        operationId: widget.operationId,
      ),
    );
    if (!mounted) return;
    switch (result) {
      case Ok() || Err(failure: DuplicateOperationFailure()):
        Navigator.of(context).pop(true);
      case Err(failure: ValidationFailure(:final errors)):
        setState(() {
          _submitting = false;
          _errors = errors;
        });
      case Err(:final failure):
        setState(() {
          _submitting = false;
          _failure = failure;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final amountError = _errors[CashAdjustmentFields.amount];
    final reasonError = _errors[CashAdjustmentFields.reason];

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${l10n.cashAdjustmentTitle} (${widget.accountName})',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.cashAdjustmentSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.cashAdjustmentDirectionLabel,
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<MovementDirection>(
              segments: [
                ButtonSegment(
                  value: MovementDirection.inflow,
                  label: Text(l10n.cashAdjustmentInflow),
                  icon: const Icon(AppIcons.moneyIn, size: AppSizes.iconSm),
                ),
                ButtonSegment(
                  value: MovementDirection.outflow,
                  label: Text(l10n.cashAdjustmentOutflow),
                  icon: const Icon(AppIcons.moneyOut, size: AppSizes.iconSm),
                ),
              ],
              selected: {_direction},
              showSelectedIcon: false,
              onSelectionChanged: (s) {
                AppHaptics.selection();
                setState(() => _direction = s.first);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            MoneyAmountField(
              label: l10n.amountLabel,
              initialValue: _amount,
              autofocus: _amount == null,
              errorText: amountError == null
                  ? null
                  : l10n.validationMessage(amountError),
              onChanged: (m) => setState(() {
                _amount = m;
                _errors = const {};
              }),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: l10n.cashAdjustmentReasonLabel,
              helperText: l10n.cashAdjustmentReasonHint,
              leadingIcon: AppIcons.stickyNote,
              isRequired: true,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              errorText: reasonError == null
                  ? null
                  : l10n.validationMessage(reasonError),
              onChanged: (v) => setState(() {
                _reason = v;
                _errors = const {};
              }),
            ),
            if (_failure != null) ...[
              const SizedBox(height: AppSpacing.md),
              InlineError(message: l10n.failureMessage(_failure!)),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppPrimaryButton(
              label: l10n.actionSave,
              icon: AppIcons.check,
              isLoading: _submitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
