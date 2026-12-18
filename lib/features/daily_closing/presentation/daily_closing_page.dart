import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/app_buttons.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/app_text_fields.dart';
import 'package:smart_khata/core/widgets/dialogs.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/money_text.dart';
import 'package:smart_khata/core/widgets/receipt_paper.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/features/cash_book/domain/cash_book.dart';
import 'package:smart_khata/features/cash_book/presentation/cash_adjustment_sheet.dart';
import 'package:smart_khata/features/daily_closing/domain/daily_closing.dart';
import 'package:smart_khata/features/daily_closing/presentation/daily_closing_cubit.dart';

/// WF-050: Daily Cash Closing with Indian currency denomination counter,
/// expected-vs-counted variance check, immutable revision history, and
/// separate reasoned cash adjustment hand-off (Invariant 12).
class DailyClosingPage extends StatefulWidget {
  const DailyClosingPage({
    required this.postAdjustment,
    required this.newOperationId,
    super.key,
  });

  final PostCashAdjustment postAdjustment;
  final String Function() newOperationId;

  @override
  State<DailyClosingPage> createState() => _DailyClosingPageState();
}

class _DailyClosingPageState extends State<DailyClosingPage> {
  final _noteController = TextEditingController();
  bool _syncedNote = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _openAdjustment(
    BuildContext context,
    DailyClosingOverview overview,
    Money variance,
  ) async {
    final saved = await showCashAdjustmentSheet(
      context,
      moneyAccountId: overview.cashAccountId,
      accountName: overview.cashAccountName,
      postAdjustment: widget.postAdjustment,
      operationId: widget.newOperationId(),
      initialDirection: variance.isPositive
          ? MovementDirection.inflow
          : MovementDirection.outflow,
      initialAmount: variance.isZero ? null : variance.abs(),
    );
    if (saved && context.mounted) {
      showSavedMessage(context, context.l10n.cashAdjustmentSaved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<DailyClosingCubit>();

    return BlocConsumer<DailyClosingCubit, DailyClosingState>(
      listenWhen: (a, b) =>
          a.saveStatus != b.saveStatus ||
          a.seededFromLatest != b.seededFromLatest,
      listener: (context, state) {
        if (!_syncedNote && state.seededFromLatest && state.note.isNotEmpty) {
          _syncedNote = true;
          _noteController.text = state.note;
        }
        if (state.saveStatus == SubmitStatus.success) {
          AppHaptics.confirm();
          showSavedMessage(context, l10n.dailyCloseSaved);
        }
      },
      builder: (context, state) {
        return AppScaffold(
          appBar: AppBar(title: Text(l10n.dailyCloseTitle)),
          body: switch (state.overview) {
            Loading() => const LoadingView(),
            LoadFailed(:final failure) => ErrorView(
              message: l10n.failureMessage(failure),
              onRetry: cubit.retry,
            ),
            Loaded(value: final overview) => _LoadedBody(
              overview: overview,
              state: state,
              noteController: _noteController,
              onOpenAdjustment: (variance) =>
                  _openAdjustment(context, overview, variance),
            ),
          },
          bottomNavigationBar: state.overview is Loaded<DailyClosingOverview>
              ? FormActionBar(
                  children: [
                    AppPrimaryButton(
                      label: l10n.dailyCloseSaveAction,
                      isLoading: state.saveStatus == SubmitStatus.submitting,
                      onPressed: cubit.save,
                    ),
                  ],
                )
              : null,
        );
      },
    );
  }
}

class _LoadedBody extends StatelessWidget {
  const _LoadedBody({
    required this.overview,
    required this.state,
    required this.noteController,
    required this.onOpenAdjustment,
  });

  final DailyClosingOverview overview;
  final DailyClosingState state;
  final TextEditingController noteController;
  final ValueChanged<Money> onOpenAdjustment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cubit = context.read<DailyClosingCubit>();
    final latest = overview.latestToday;
    final showAdjustCta =
        (state.lastSaved != null && !state.lastSaved!.variance.isZero) ||
        (latest != null && !latest.variance.isZero);
    final adjustmentVariance =
        state.lastSaved?.variance ?? latest?.variance ?? state.variance;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        if (state.failure case final failure?) ...[
          InlineError(message: l10n.failureMessage(failure)),
          const SizedBox(height: AppSpacing.md),
        ],
        _SummaryHero(
          overview: overview,
          countedCash: state.countedCash,
          variance: state.variance,
        ),
        const SizedBox(height: AppSpacing.sm),
        _DisclaimerBox(message: l10n.dailyCloseDisclaimer),
        if (showAdjustCta) ...[
          const SizedBox(height: AppSpacing.sm),
          AppSecondaryButton(
            label: l10n.dailyCloseRecordAdjustment,
            icon: AppIcons.cashBook,
            onPressed: () {
              AppHaptics.selection();
              onOpenAdjustment(adjustmentVariance);
            },
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.dailyCloseDenominationsHeading,
                style: theme.textTheme.titleMedium,
              ),
            ),
            if (!state.countedCash.isZero)
              TextButton(
                onPressed: () {
                  AppHaptics.selection();
                  cubit.clearCounts();
                },
                child: Text(l10n.dailyCloseClear),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (index, rupee)
                  in indianDenominationsRupees.indexed) ...[
                if (index > 0) const Divider(height: 1),
                _DenominationRow(
                  rupee: rupee,
                  count: state.denominations.countOf(rupee),
                  lineTotal: state.denominations.lineTotal(rupee),
                  onIncrement: () => cubit.increment(rupee),
                  onDecrement: () => cubit.decrement(rupee),
                  onSetCount: (value) => cubit.setCount(rupee, value),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          controller: noteController,
          label: l10n.dailyCloseNoteLabel,
          helperText: l10n.dailyCloseNoteHint,
          maxLines: 2,
          onChanged: cubit.setNote,
        ),
        SectionHeader(
          title: l10n.dailyCloseHistoryTitle,
          padding: const EdgeInsets.only(
            top: AppSpacing.xl,
          ),
        ),
        if (overview.history.isEmpty)
          AppCard(
            child: Text(
              l10n.dailyCloseHistoryEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          )
        else
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (index, item) in overview.history.indexed) ...[
                  if (index > 0) const Divider(height: 1),
                  _HistoryRow(record: item),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _SummaryHero extends StatelessWidget {
  const _SummaryHero({
    required this.overview,
    required this.countedCash,
    required this.variance,
  });

  final DailyClosingOverview overview;
  final Money countedCash;
  final Money variance;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final text = theme.textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final todayLabel = DateFormat.yMMMd(locale).format(
      DateTime.utc(
        overview.today.year,
        overview.today.month,
        overview.today.day,
      ),
    );
    final latest = overview.latestToday;

    final String varianceLabel;
    final String stampLabel;
    final Color statusColor;
    if (variance.isZero) {
      varianceLabel = l10n.dailyCloseVarianceMatched;
      stampLabel = l10n.receiptStampTallied;
      statusColor = semantic.receivable;
    } else if (variance.isPositive) {
      varianceLabel =
          '${l10n.dailyCloseVarianceExcess}  +${MoneyFormatter.format(variance)}';
      stampLabel = l10n.receiptStampExcess;
      statusColor = semantic.warning;
    } else {
      varianceLabel =
          '${l10n.dailyCloseVarianceShort}  −${MoneyFormatter.format(variance.abs())}';
      stampLabel = l10n.receiptStampShort;
      statusColor = semantic.payable;
    }

    return ReceiptPaperCard(
      topAccentColor: statusColor,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + 6,
      ),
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
                      l10n.zReportTitle,
                      style: text.labelLarge?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                    Wrap(
                      spacing: AppSpacing.sm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          todayLabel,
                          style: text.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (latest != null)
                          StatusPill(
                            label: l10n.dailyCloseRevision(
                              latest.revisionNumber,
                            ),
                            backgroundColor: scheme.surfaceContainerHigh,
                            foregroundColor: scheme.onSurfaceVariant,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ReceiptStamp(
                label: stampLabel,
                color: statusColor,
                animate: false,
              ),
            ],
          ),
          const ReceiptDashedDivider(
            verticalPadding: AppSpacing.sm,
            showNotches: true,
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.dailyCloseExpected,
                      style: text.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: MoneyText(
                        overview.expectedCash,
                        style: text.titleLarge,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      l10n.dailyCloseCounted,
                      style: text.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: MoneyText(
                        countedCash,
                        style: text.titleLarge,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs + 3,
            ),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.08),
              borderRadius: AppRadius.badge,
              border: Border.all(color: statusColor.withValues(alpha: 0.22)),
            ),
            child: Row(
              children: [
                Icon(
                  variance.isZero ? AppIcons.checkCircle : AppIcons.warning,
                  size: AppSizes.iconXs + 1,
                  color: statusColor,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    varianceLabel,
                    style: AppTheme.amountStyle(
                      text.labelMedium,
                    )?.copyWith(color: statusColor),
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

class _DisclaimerBox extends StatelessWidget {
  const _DisclaimerBox({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: AppRadius.control,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            AppIcons.info,
            size: AppSizes.iconSm,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DenominationRow extends StatefulWidget {
  const _DenominationRow({
    required this.rupee,
    required this.count,
    required this.lineTotal,
    required this.onIncrement,
    required this.onDecrement,
    required this.onSetCount,
  });

  final int rupee;
  final int count;
  final Money lineTotal;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final ValueChanged<int> onSetCount;

  @override
  State<_DenominationRow> createState() => _DenominationRowState();
}

class _DenominationRowState extends State<_DenominationRow> {
  late final TextEditingController _controller;
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.count == 0 ? '' : '${widget.count}',
    );
  }

  @override
  void didUpdateWidget(covariant _DenominationRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count && !_focusNode.hasFocus) {
      final expected = widget.count == 0 ? '' : '${widget.count}';
      if (_controller.text != expected) _controller.text = expected;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final isCoin = widget.rupee <= 5;
    final badgeTint = isCoin ? semantic.warning : scheme.primary;
    final highScale = MediaQuery.textScalerOf(context).scale(1) > 1.35;

    final badge = Container(
      constraints: const BoxConstraints(minWidth: 50),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: badgeTint.withValues(alpha: 0.10),
        borderRadius: AppRadius.badge,
      ),
      child: Text(
        '₹${widget.rupee}',
        style: AppTheme.amountStyle(
          theme.textTheme.labelMedium,
        )?.copyWith(color: badgeTint),
      ),
    );

    final stepper = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepButton(
          icon: AppIcons.minus,
          enabled: widget.count > 0,
          onTap: () {
            AppHaptics.selection();
            widget.onDecrement();
          },
        ),
        const SizedBox(width: AppSpacing.xs),
        SizedBox(
          width: 46,
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            style: AppTheme.amountStyle(theme.textTheme.labelLarge),
            decoration: InputDecoration(
              hintText: '0',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xs + 2,
              ),
              filled: true,
              fillColor: scheme.surfaceContainerLow,
            ),
            onChanged: (raw) {
              final parsed = int.tryParse(raw) ?? 0;
              widget.onSetCount(parsed);
            },
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        _StepButton(
          icon: AppIcons.add,
          enabled: true,
          onTap: () {
            AppHaptics.selection();
            widget.onIncrement();
          },
        ),
      ],
    );

    final totalWidget = widget.lineTotal.isZero
        ? Text(
            '—',
            textAlign: TextAlign.right,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          )
        : FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: MoneyText(
              widget.lineTotal,
              style: theme.textTheme.titleSmall,
              color: scheme.onSurface,
            ),
          );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 2,
      ),
      child: highScale
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    badge,
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: totalWidget,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Align(alignment: Alignment.centerRight, child: stepper),
              ],
            )
          : Row(
              children: [
                badge,
                const SizedBox(width: AppSpacing.sm),
                stepper,
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: totalWidget,
                  ),
                ),
              ],
            ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: enabled ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
      borderRadius: AppRadius.badge,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: AppRadius.badge,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(
            icon,
            size: AppSizes.iconXs,
            color: enabled
                ? scheme.onSurface
                : scheme.onSurfaceVariant.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.record});

  final DailyClosingRecord record;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;

    final Color varColor;
    final String varText;
    if (record.variance.isZero) {
      varColor = semantic.receivable;
      varText = l10n.dailyCloseVarianceMatched;
    } else if (record.variance.isPositive) {
      varColor = semantic.warning;
      varText =
          '${l10n.dailyCloseVarianceExcess} +${MoneyFormatter.format(record.variance)}';
    } else {
      varColor = semantic.payable;
      varText =
          '${l10n.dailyCloseVarianceShort} -${MoneyFormatter.format(record.variance.abs())}';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                children: [
                  Text(
                    record.businessDate,
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    l10n.dailyCloseRevision(record.revisionNumber),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              StatusPill(
                label: varText,
                foregroundColor: varColor,
                backgroundColor: varColor.withValues(alpha: 0.10),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                '${l10n.dailyCloseExpected}: ${MoneyFormatter.format(record.expectedCash)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                '${l10n.dailyCloseCounted}: ${MoneyFormatter.format(record.countedCash)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (record.note case final note?) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              note,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
