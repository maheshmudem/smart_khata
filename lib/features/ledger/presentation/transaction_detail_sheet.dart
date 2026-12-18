import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/date_time/shop_time_zone.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/app_buttons.dart';
import 'package:smart_khata/core/widgets/app_text_fields.dart';
import 'package:smart_khata/core/widgets/dialogs.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/money_text.dart';
import 'package:smart_khata/core/widgets/receipt_paper.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';

/// Opens the auditable detail sheet for [transactionId] with an optional
/// reasoned reversal flow (SK-0408). Returns `true` if the transaction was
/// reversed.
Future<bool> showTransactionDetailSheet(
  BuildContext context, {
  required String transactionId,
  required LedgerRepository ledger,
  required ReverseTransaction reverseTransaction,
  required String operationId,
}) async {
  final reversed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => GlassSheetFrame(
      child: _TransactionDetailSheet(
        transactionId: transactionId,
        ledger: ledger,
        reverseTransaction: reverseTransaction,
        operationId: operationId,
      ),
    ),
  );
  return reversed ?? false;
}

class _TransactionDetailSheet extends StatefulWidget {
  const _TransactionDetailSheet({
    required this.transactionId,
    required this.ledger,
    required this.reverseTransaction,
    required this.operationId,
  });

  final String transactionId;
  final LedgerRepository ledger;
  final ReverseTransaction reverseTransaction;
  final String operationId;

  @override
  State<_TransactionDetailSheet> createState() =>
      _TransactionDetailSheetState();
}

class _TransactionDetailSheetState extends State<_TransactionDetailSheet> {
  LoadState<TransactionDetail?> _loadState = const Loading();
  bool _confirmingReverse = false;
  bool _submitting = false;
  Failure? _submitFailure;
  ValidationError? _reasonError;
  final TextEditingController _reasonController = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loadState = const Loading());
    final result = await widget.ledger.getTransactionDetail(
      widget.transactionId,
    );
    if (!mounted) return;
    setState(() => _loadState = LoadState.from(result));
  }

  void _pickPreset(String text) {
    AppHaptics.selection();
    _reasonController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {
      _reasonError = null;
      _submitFailure = null;
    });
  }

  Future<void> _submitReversal() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _submitFailure = null;
      _reasonError = null;
    });

    final result = await widget.reverseTransaction(
      ReverseTransactionCommand(
        transactionId: widget.transactionId,
        reason: _reasonController.text,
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
          _reasonError = errors[EntryFields.reason];
        });
      case Err(:final failure):
        setState(() {
          _submitting = false;
          _submitFailure = failure;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: switch (_loadState) {
          Loading() => const SizedBox(height: 220, child: LoadingView()),
          LoadFailed() => SizedBox(
            height: 260,
            child: ErrorView(message: l10n.errorLoadFailed, onRetry: _load),
          ),
          Loaded(value: null) => SizedBox(
            height: 220,
            child: EmptyState(
              icon: AppIcons.alert,
              title: l10n.errorNotFound,
            ),
          ),
          Loaded(value: final detail?) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            child: _confirmingReverse
                ? _buildReverseForm(context, theme, detail)
                : _buildDetailBody(context, theme, detail),
          ),
        },
      ),
    );
  }

  Widget _buildDetailBody(
    BuildContext context,
    ThemeData theme,
    TransactionDetail detail,
  ) {
    final l10n = context.l10n;
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final zone = ShopTimeZone.resolve(ShopTimeZone.defaultName);

    String formatDay(DateTime utc) {
      final day = BusinessDate.fromInstant(utc, zone);
      return DateFormat.yMMMd(
        locale,
      ).format(DateTime.utc(day.year, day.month, day.day));
    }

    String formatStamp(DateTime utc) {
      final day = BusinessDate.fromInstant(utc, zone);
      final local = utc.add(zone.timeZone(utc.millisecondsSinceEpoch).offset);
      final time = DateFormat.jm(locale).format(local);
      final date = DateFormat.MMMd(
        locale,
      ).format(DateTime.utc(day.year, day.month, day.day));
      return '$date, $time';
    }

    final slipId = detail.transactionId.length > 6
        ? detail.transactionId
              .substring(detail.transactionId.length - 6)
              .toUpperCase()
        : detail.transactionId.toUpperCase();
    final accent = detail.isReversed
        ? semantic.warning
        : transactionColor(context, detail.type);

    final (stampLabel, stampColor) = detail.isReversed
        ? (l10n.receiptStampReversed, semantic.payable)
        : switch (detail.type) {
            TransactionType.customerPayment ||
            TransactionType.supplierPayment => (
              l10n.receiptStampPaid,
              semantic.receivable,
            ),
            TransactionType.customerCredit => (
              l10n.receiptStampCredit,
              scheme.primary,
            ),
            TransactionType.supplierPurchase => (
              l10n.receiptStampPurchase,
              scheme.secondary,
            ),
            TransactionType.expense => (
              l10n.receiptStampExpense,
              semantic.warning,
            ),
            TransactionType.openingBalance => (
              l10n.receiptStampOpening,
              semantic.advance,
            ),
            TransactionType.transactionReversal => (
              l10n.receiptStampReversed,
              semantic.payable,
            ),
            _ => (l10n.receiptStampAdjusted, semantic.warning),
          };

    Future<void> copySlip() async {
      AppHaptics.confirm();
      final lines = <String>[
        '${l10n.appTitle} — ${l10n.receiptHeaderSlip}',
        '${l10n.receiptNumberLabel(slipId)} | ${formatDay(detail.effectiveAt)}',
        '------------------------------',
        '${l10n.transactionLabel(detail.type)}: ${MoneyFormatter.format(detail.amount)}',
        if (detail.partyName case final p?) '${l10n.txnParty}: $p',
        for (final m in detail.movements)
          '${l10n.txnAccount}: ${m.accountName} (${l10n.methodLabel(m.method)})',
        if (detail.dueAt case final d?) '${l10n.entryDueDate}: ${formatDay(d)}',
        if (detail.description case final n?) '${l10n.txnNote}: $n',
        if (detail.isReversed) '[${l10n.receiptStampReversed}]',
      ];
      await Clipboard.setData(ClipboardData(text: lines.join('\n')));
      if (!context.mounted) return;
      showSavedMessage(context, l10n.receiptCopied);
    }

    Widget slipRow(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs + 1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ReceiptPrinterReveal(
          child: ReceiptPaperCard(
            topAccentColor: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.receiptHeaderSlip,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            l10n.receiptNumberLabel(slipId),
                            style: AppTheme.amountStyle(
                              theme.textTheme.labelSmall,
                            )?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ReceiptStamp(label: stampLabel, color: stampColor),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    TransactionIconBadge(type: detail.type, size: 40),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.transactionLabel(detail.type),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: MoneyText(
                              detail.amount,
                              style: theme.textTheme.displaySmall,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const ReceiptDashedDivider(
                  verticalPadding: AppSpacing.sm,
                  showNotches: true,
                ),
                if (detail.partyName case final name?)
                  slipRow(l10n.txnParty, name),
                slipRow(l10n.txnEffectiveDate, formatDay(detail.effectiveAt)),
                slipRow(l10n.txnRecordedAt, formatStamp(detail.recordedAt)),
                if (detail.dueAt case final due?)
                  slipRow(l10n.entryDueDate, formatDay(due)),
                for (final m in detail.movements)
                  slipRow(
                    l10n.txnAccount,
                    '${m.accountName} (${l10n.methodLabel(m.method)})',
                  ),
                if (detail.allocations.activeCount > 0)
                  slipRow(
                    l10n.txnAllocations,
                    MoneyFormatter.format(detail.allocations.activeAllocated),
                  ),
                if (detail.description case final note?)
                  slipRow(l10n.txnNote, note),
              ],
            ),
          ),
        ),
        if (detail.isReversed) ...[
          const SizedBox(height: AppSpacing.md),
          _BannerNote(
            icon: AppIcons.reversal,
            color: semantic.warning,
            text: l10n.txnReversedBanner,
          ),
        ] else if (detail.isReversal) ...[
          const SizedBox(height: AppSpacing.md),
          _BannerNote(
            icon: AppIcons.info,
            color: semantic.advance,
            text: l10n.txnReversalNotice,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        AppPrimaryButton(
          label: l10n.actionCopyReceipt,
          icon: AppIcons.copy,
          onPressed: () => unawaited(copySlip()),
        ),
        if (detail.canReverse) ...[
          const SizedBox(height: AppSpacing.sm),
          AppSecondaryButton(
            label: l10n.actionReverseEntry,
            icon: AppIcons.reversal,
            onPressed: () {
              AppHaptics.heavy();
              setState(() => _confirmingReverse = true);
            },
          ),
        ],
      ],
    );
  }

  Widget _buildReverseForm(
    BuildContext context,
    ThemeData theme,
    TransactionDetail detail,
  ) {
    final l10n = context.l10n;
    final scheme = theme.colorScheme;
    final presets = [
      l10n.reversePresetWrongAmount,
      l10n.reversePresetWrongParty,
      l10n.reversePresetDuplicate,
      l10n.reversePresetCancelled,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.reverseTitle, style: theme.textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.reverseSubtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final preset in presets)
              ActionChip(
                label: Text(preset),
                onPressed: () => _pickPreset(preset),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _reasonController,
          label: l10n.reverseReasonLabel,
          helperText: l10n.reverseReasonHint,
          isRequired: true,
          autofocus: true,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          errorText: _reasonError == null
              ? null
              : l10n.validationMessage(_reasonError!),
          onChanged: (_) {
            if (_reasonError != null || _submitFailure != null) {
              setState(() {
                _reasonError = null;
                _submitFailure = null;
              });
            }
          },
        ),
        if (_submitFailure != null) ...[
          const SizedBox(height: AppSpacing.md),
          InlineError(message: l10n.failureMessage(_submitFailure!)),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppPrimaryButton(
          label: l10n.reverseConfirmAction,
          icon: AppIcons.reversal,
          isDestructive: true,
          isLoading: _submitting,
          onPressed: _submitReversal,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppSecondaryButton(
          label: l10n.actionCancel,
          onPressed: _submitting
              ? null
              : () => setState(() => _confirmingReverse = false),
        ),
      ],
    );
  }
}

class _BannerNote extends StatelessWidget {
  const _BannerNote({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: AppRadius.control,
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: AppSizes.iconSm, color: color),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(text, style: Theme.of(context).textTheme.bodySmall),
            ),
          ],
        ),
      ),
    );
  }
}
