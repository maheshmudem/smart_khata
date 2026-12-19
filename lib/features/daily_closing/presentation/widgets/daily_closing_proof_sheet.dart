import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/receipt_paper.dart';
import 'package:smart_khata/features/daily_closing/domain/daily_closing.dart';
import 'package:smart_khata/features/ledger/presentation/widgets/bill_share_sheet.dart';

/// Opens a visual 3× HD perforated Daily Cash Closing Proof Slip PNG sheet
/// with denomination breakdown, tilted `TALLIED` / `CASH SHORT` / `CASH OVER`
/// stamp, and 1-tap WhatsApp / Save PNG / Copy text handoff.
Future<void> showDailyClosingProofSheet(
  BuildContext context, {
  required String shopName,
  required String dateLabel,
  required Money expectedCash,
  required Money countedCash,
  required Money variance,
  required DenominationBreakdown denominations,
  int? revisionNumber,
  String? note,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => GlassSheetFrame(
      child: _DailyClosingProofSheet(
        shopName: shopName,
        dateLabel: dateLabel,
        expectedCash: expectedCash,
        countedCash: countedCash,
        variance: variance,
        denominations: denominations,
        revisionNumber: revisionNumber,
        note: note,
      ),
    ),
  );
}

class _DailyClosingProofSheet extends StatefulWidget {
  const _DailyClosingProofSheet({
    required this.shopName,
    required this.dateLabel,
    required this.expectedCash,
    required this.countedCash,
    required this.variance,
    required this.denominations,
    this.revisionNumber,
    this.note,
  });

  final String shopName;
  final String dateLabel;
  final Money expectedCash;
  final Money countedCash;
  final Money variance;
  final DenominationBreakdown denominations;
  final int? revisionNumber;
  final String? note;

  @override
  State<_DailyClosingProofSheet> createState() =>
      _DailyClosingProofSheetState();
}

class _DailyClosingProofSheetState extends State<_DailyClosingProofSheet> {
  final GlobalKey _slipKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    const ink = Color(0xFF1A2233);
    const muted = Color(0xFF636E82);

    final Color stampColor;
    final String stampLabel;
    final String varianceLine;
    if (widget.variance.isZero) {
      stampColor = const Color(0xFF0D9668);
      stampLabel = l10n.closingStampTallied;
      varianceLine = l10n.dailyCloseVarianceMatched;
    } else if (widget.variance.isPositive) {
      stampColor = const Color(0xFFC96A10);
      stampLabel = l10n.closingStampOver;
      varianceLine =
          '${l10n.dailyCloseVarianceExcess} +${MoneyFormatter.format(widget.variance)}';
    } else {
      stampColor = const Color(0xFFC62839);
      stampLabel = l10n.closingStampShort;
      varianceLine =
          '${l10n.dailyCloseVarianceShort} −${MoneyFormatter.format(widget.variance.abs())}';
    }

    final activeDenoms = [
      for (final d in indianDenominationsRupees)
        if (widget.denominations.countOf(d) > 0) d,
    ];

    final captionBuf = StringBuffer()
      ..writeln('${widget.shopName} — ${l10n.closingProofTitle}')
      ..writeln(widget.dateLabel)
      ..writeln('------------------------------')
      ..writeln(
        '${l10n.dailyCloseExpected}: ${MoneyFormatter.format(widget.expectedCash)}',
      )
      ..writeln(
        '${l10n.dailyCloseCounted}: ${MoneyFormatter.format(widget.countedCash)}',
      )
      ..writeln(varianceLine);
    if (activeDenoms.isNotEmpty) {
      captionBuf
        ..writeln()
        ..writeln(l10n.closingDenominationsHeading);
      for (final d in activeDenoms) {
        captionBuf.writeln(
          '• ₹$d × ${widget.denominations.countOf(d)} = '
          '${MoneyFormatter.format(widget.denominations.lineTotal(d))}',
        );
      }
    }
    if (widget.note case final n? when n.trim().isNotEmpty) {
      captionBuf
        ..writeln()
        ..writeln('${l10n.txnNote}: ${n.trim()}');
    }

    final safeDate = widget.dateLabel
        .replaceAll(RegExp('[^A-Za-z0-9]'), '_')
        .toLowerCase();

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.closingProofTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.actionDone),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              RepaintBoundary(
                key: _slipKey,
                child: ReceiptPaperCard(
                  topAccentColor: stampColor,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Column(
                          children: [
                            Text(
                              widget.shopName,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: ink,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.revisionNumber != null
                                  ? '${widget.dateLabel} · '
                                        '${l10n.dailyCloseRevision(widget.revisionNumber!)}'
                                  : widget.dateLabel,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const ReceiptDashedDivider(verticalPadding: 11),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.dailyCloseCounted,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: muted,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  MoneyFormatter.format(widget.countedCash),
                                  style:
                                      AppTheme.amountStyle(
                                        theme.textTheme.headlineSmall,
                                      )?.copyWith(
                                        color: ink,
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                              ),
                            ],
                          ),
                          Transform.rotate(
                            angle: -4 * math.pi / 180,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: stampColor,
                                  width: 1.6,
                                ),
                                color: stampColor.withValues(alpha: 0.08),
                              ),
                              child: Text(
                                stampLabel,
                                style: TextStyle(
                                  color: stampColor,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6F1E5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE5DCCB)),
                        ),
                        child: Column(
                          children: [
                            _SlipRow(
                              label: l10n.dailyCloseExpected,
                              value: MoneyFormatter.format(widget.expectedCash),
                              ink: ink,
                              muted: muted,
                            ),
                            _SlipRow(
                              label: l10n.dailyCloseCounted,
                              value: MoneyFormatter.format(widget.countedCash),
                              ink: ink,
                              muted: muted,
                              boldValue: true,
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 4),
                              child: Divider(
                                height: 1,
                                color: Color(0xFFE5DCCB),
                              ),
                            ),
                            _SlipRow(
                              label: l10n.closingProofTitle,
                              value: varianceLine,
                              ink: stampColor,
                              muted: ink,
                              boldValue: true,
                            ),
                          ],
                        ),
                      ),
                      if (activeDenoms.isNotEmpty) ...[
                        const ReceiptDashedDivider(verticalPadding: 11),
                        Text(
                          l10n.closingDenominationsHeading,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: muted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        for (final d in activeDenoms)
                          _SlipRow(
                            label: '₹$d × ${widget.denominations.countOf(d)}',
                            value: MoneyFormatter.format(
                              widget.denominations.lineTotal(d),
                            ),
                            ink: ink,
                            muted: muted,
                          ),
                      ],
                      if (widget.note case final n?
                          when n.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          '${l10n.txnNote}: ${n.trim()}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: muted,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                      const ReceiptDashedDivider(verticalPadding: 11),
                      Text(
                        l10n.billFooterVerified,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              BillShareActionDeck(
                boundaryKey: _slipKey,
                fileName: 'SmartKhata_Closing_$safeDate.png',
                captionText: captionBuf.toString().trimRight(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlipRow extends StatelessWidget {
  const _SlipRow({
    required this.label,
    required this.value,
    required this.ink,
    required this.muted,
    this.boldValue = false,
  });

  final String label;
  final String value;
  final Color ink;
  final Color muted;
  final bool boldValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.amountStyle(theme.textTheme.bodySmall)?.copyWith(
                color: ink,
                fontWeight: boldValue ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
