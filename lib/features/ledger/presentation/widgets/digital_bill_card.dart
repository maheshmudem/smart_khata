import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:smart_khata/app/theme/shop_upi_cubit.dart';
import 'package:smart_khata/core/domain/balance_kind.dart';
import 'package:smart_khata/core/domain/contact_text.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/qr/upi_uri.dart';
import 'package:smart_khata/core/theme/app_bill_template.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/qr_code_box.dart';
import 'package:smart_khata/core/widgets/receipt_paper.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/l10n/generated/app_localizations.dart';

/// Captures a crisp 3x HD PNG from a mounted [RepaintBoundary] key.
Future<Uint8List?> captureBoundaryPng(
  GlobalKey boundaryKey, {
  double pixelRatio = 3,
}) async {
  try {
    final boundary =
        boundaryKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  } on Exception {
    return null;
  }
}

/// Parses calculator expressions (`120 + 45 × 2`) or comma-separated counter
/// notes into tidy bill detail lines when multi-item.
List<String> parseBillDetailLines(String? raw) {
  final text = raw?.trim();
  if (text == null || text.isEmpty) return const [];
  if (text.contains('\n')) {
    return [
      for (final line in text.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
  }
  if (text.contains(',')) {
    final parts = [
      for (final p in text.split(','))
        if (p.trim().isNotEmpty) p.trim(),
    ];
    if (parts.length > 1) return parts;
  }
  if (RegExp(r'\s[+]\s').hasMatch(text)) {
    final parts = [
      for (final p in text.split(RegExp(r'\s\+\s')))
        if (p.trim().isNotEmpty) p.trim(),
    ];
    if (parts.length > 1) return parts;
  }
  return [text];
}

/// Formats a structured WhatsApp/SMS-ready plain-text bill caption that pairs
/// with the rendered PNG bill image or clipboard copy.
abstract final class BillTextFormatter {
  static String billDocumentTitle(
    AppLocalizations l10n,
    TransactionType type,
  ) => switch (type) {
    TransactionType.customerCredit => l10n.billTypeCredit,
    TransactionType.customerPayment => l10n.billTypePaymentReceipt,
    TransactionType.supplierPurchase => l10n.billTypePurchase,
    TransactionType.supplierPayment => l10n.billTypeSupplierPayment,
    TransactionType.expense => l10n.billTypeExpense,
    TransactionType.openingBalance => l10n.billTypeOpening,
    TransactionType.transactionReversal => l10n.billTypeReversal,
    _ => l10n.transactionLabel(type),
  };

  static String paymentModeEvidence(
    AppLocalizations l10n,
    TransactionDetail detail,
  ) {
    final method = detail.primaryMethod;
    if (method == null) return l10n.billModeCredit;
    return switch (method) {
      PaymentMethod.cash => l10n.billModeCash,
      PaymentMethod.upi => l10n.billModeUpi,
      PaymentMethod.bankTransfer => l10n.billModeBank,
      PaymentMethod.cheque || PaymentMethod.other => l10n.methodLabel(method),
    };
  }

  static String buildCaption({
    required AppLocalizations l10n,
    required TransactionDetail detail,
    required String localeTag,
  }) {
    final shopTitle = detail.shopName.trim().isEmpty
        ? l10n.appTitle
        : detail.shopName.trim();
    final docTitle = billDocumentTitle(l10n, detail.type);
    final dateStr = DateFormat.yMMMd(
      localeTag,
    ).add_jm().format(detail.effectiveAt.toLocal());

    final buf = StringBuffer()
      ..writeln('$shopTitle — $docTitle')
      ..writeln('${l10n.billVoucherLabel}: ${detail.voucherCode} | $dateStr');

    if (detail.partyName case final name? when name.isNotEmpty) {
      final roleTag = detail.partyRole == PartyRole.supplier
          ? l10n.roleSupplier
          : l10n.roleCustomer;
      buf.writeln('$roleTag: $name');
    } else if (detail.expenseCategoryName case final cat? when cat.isNotEmpty) {
      buf.writeln('${l10n.expenseCategoryLabel}: $cat');
      if (detail.expensePayee case final payee? when payee.isNotEmpty) {
        buf.writeln('${l10n.expensePayeeLabel}: $payee');
      }
    }

    buf.writeln(
      '${l10n.amountLabel}: ${MoneyFormatter.format(detail.amount)} (${paymentModeEvidence(l10n, detail)})',
    );
    if (detail.referenceNumber case final ref? when ref.trim().isNotEmpty) {
      buf.writeln('${l10n.billRefLabel}: ${ref.trim()}');
    }
    if (detail.dueAt case final due?) {
      buf.writeln(
        '${l10n.entryDueDate}: ${DateFormat.yMMMd(localeTag).format(due.toLocal())}',
      );
    }
    if (detail.description case final note? when note.trim().isNotEmpty) {
      buf.writeln('${l10n.txnNote}: ${note.trim()}');
    }
    if (detail.balanceBefore case final before?) {
      if (detail.balanceAfter case final after?) {
        final role = detail.partyRole ?? PartyRole.customer;
        final kind = BalanceKind.of(role, after);
        buf
          ..writeln(
            '${l10n.billPreviousBalance}: ${MoneyFormatter.format(before.abs())}',
          )
          ..writeln(
            '${l10n.billClosingBalance}: ${MoneyFormatter.format(after.abs())} (${l10n.balanceLabel(kind)})',
          );
      }
    }
    if (detail.allocations.activeCount > 0) {
      buf.writeln(
        l10n.billSettledBills(
          detail.allocations.activeCount,
          MoneyFormatter.format(detail.allocations.activeAllocated),
        ),
      );
    }
    buf.writeln(l10n.billFooterThanks);
    return buf.toString().trimRight();
  }
}

/// High-definition evidence-grade digital bill supporting 3 designer templates:
/// - [BillTemplateStyle.executive] — Modern Ocean Sapphire invoice card
/// - [BillTemplateStyle.thermal] — Classic warm Kirana thermal slip with stamp
/// - [BillTemplateStyle.heritage] — Stitched Navy & Gold Bahi-Khata proof card
///
/// Always renders in a crisp light-paper proof palette so exported WhatsApp
/// PNG images stay razor-sharp regardless of the phone's light/dark theme.
class DigitalBillCard extends StatelessWidget {
  const DigitalBillCard({
    required this.detail,
    required this.style,
    this.captureKey,
    this.shopUpiId,
    super.key,
  });

  final TransactionDetail detail;
  final BillTemplateStyle style;
  final GlobalKey? captureKey;

  /// Optional explicit Shop UPI VPA. When omitted, reads [ShopUpiCubit] from
  /// context if present so unpaid customer credit bills auto-embed a scan QR.
  final String? shopUpiId;

  static String? _resolveUpiId(BuildContext context, String? explicit) {
    if (explicit != null) return explicit;
    try {
      return context.watch<ShopUpiCubit>().state;
    } on ProviderNotFoundException {
      return null;
    }
  }

  /// Resolves the NPCI UPI payment URI when this bill leaves a positive
  /// customer due and the shop has a valid UPI VPA configured.
  static String? payableUpiUri(TransactionDetail detail, String? upiId) {
    if (!UpiUriBuilder.isValidVpa(upiId)) return null;
    if (detail.isReversed || detail.isReversal) return null;
    if (detail.partyRole != PartyRole.customer) return null;
    final due = detail.balanceAfter;
    if (due == null || due.paise <= 0) return null;
    return UpiUriBuilder.build(
      vpa: upiId,
      payeeName: detail.shopName,
      amount: due,
      transactionRef: detail.voucherCode,
      note: detail.partyName,
    );
  }

  static String _shopInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'SK';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final upiId = _resolveUpiId(context, shopUpiId);
    final upiUri = payableUpiUri(detail, upiId);
    final card = switch (style) {
      BillTemplateStyle.executive => _ExecutiveInvoiceView(
        detail: detail,
        upiId: upiId,
        upiUri: upiUri,
      ),
      BillTemplateStyle.thermal => _ThermalSlipView(
        detail: detail,
        upiId: upiId,
        upiUri: upiUri,
      ),
      BillTemplateStyle.heritage => _HeritageKhataView(
        detail: detail,
        upiId: upiId,
        upiUri: upiUri,
      ),
    };
    if (captureKey == null) return card;
    return RepaintBoundary(key: captureKey, child: card);
  }
}

class _BillStatusBadge {
  const _BillStatusBadge({required this.label, required this.color});

  factory _BillStatusBadge.resolve(
    AppLocalizations l10n,
    TransactionDetail detail,
  ) {
    if (detail.isReversed || detail.isReversal) {
      return _BillStatusBadge(
        label: l10n.billStampReversed,
        color: const Color(0xFFC62839),
      );
    }
    if (detail.balanceAfter != null && detail.balanceAfter!.isZero) {
      return _BillStatusBadge(
        label: l10n.billStampSettled,
        color: const Color(0xFF0D9668),
      );
    }
    final method = detail.primaryMethod;
    if (method == PaymentMethod.cash) {
      return _BillStatusBadge(
        label: l10n.billStampPaidCash,
        color: const Color(0xFF0D9668),
      );
    }
    if (method != null) {
      return _BillStatusBadge(
        label: l10n.billStampPaidOnline,
        color: const Color(0xFF0066EE),
      );
    }
    return _BillStatusBadge(
      label: l10n.billStampCreditDue,
      color: const Color(0xFFC96A10),
    );
  }

  final String label;
  final Color color;
}

/// Template 1: Modern Ocean Sapphire Business Invoice Card.
class _ExecutiveInvoiceView extends StatelessWidget {
  const _ExecutiveInvoiceView({
    required this.detail,
    this.upiId,
    this.upiUri,
  });

  final TransactionDetail detail;
  final String? upiId;
  final String? upiUri;

  static const Color _ink = Color(0xFF14213D);
  static const Color _muted = Color(0xFF5B6B82);
  static const Color _border = Color(0xFFE1E9F4);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tag = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final shopName = detail.shopName.trim().isEmpty
        ? l10n.appTitle
        : detail.shopName.trim();
    final docTitle = BillTextFormatter.billDocumentTitle(l10n, detail.type);
    final modeText = BillTextFormatter.paymentModeEvidence(l10n, detail);
    final badge = _BillStatusBadge.resolve(l10n, detail);
    final dateStr = DateFormat.yMMMd(
      tag,
    ).add_jm().format(detail.effectiveAt.toLocal());
    final lines = parseBillDetailLines(detail.description);
    final metaLine = [
      if (detail.shopPhone case final p? when p.trim().isNotEmpty)
        ContactText.displayPhone(p.trim()),
      if (detail.shopLocality case final loc? when loc.trim().isNotEmpty)
        loc.trim(),
    ].join('  |  ');

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.card,
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x160D2B5E),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: AppRadius.card,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Ocean Sapphire executive header band.
            Container(
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0A5FE0), Color(0xFF0D2B5E)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.36),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          DigitalBillCard._shopInitials(shopName),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shopName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                height: 1.15,
                              ),
                            ),
                            if (metaLine.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                metaLine,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.84),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          detail.voucherCode,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Document type & status stamp.
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Text(
                        docTitle,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: _ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: badge.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(
                            color: badge.color.withValues(alpha: 0.36),
                          ),
                        ),
                        child: Text(
                          badge.label,
                          style: TextStyle(
                            color: badge.color,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Hero Amount & Payment Evidence Strip.
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F8FD),
                      borderRadius: AppRadius.control,
                      border: Border.all(color: _border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            MoneyFormatter.format(detail.amount),
                            style:
                                AppTheme.amountStyle(
                                  theme.textTheme.headlineMedium,
                                )?.copyWith(
                                  color: _ink,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            _ModeEvidencePill(
                              method: detail.primaryMethod,
                              label: modeText,
                              color: badge.color,
                            ),
                            if (detail.referenceNumber case final ref?
                                when ref.trim().isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                  border: Border.all(color: _border),
                                ),
                                child: Text(
                                  '${l10n.billRefLabel}: ${ref.trim()}',
                                  style: const TextStyle(
                                    color: _ink,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Party / Expense & Timestamp metadata.
                  _BillMetaLines(
                    detail: detail,
                    dateStr: dateStr,
                    ink: _ink,
                    muted: _muted,
                  ),
                  if (lines.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _BillDetailsBlock(
                      lines: lines,
                      ink: _ink,
                      muted: _muted,
                      border: _border,
                    ),
                  ],
                  if (detail.balanceBefore != null &&
                      detail.balanceAfter != null) ...[
                    const SizedBox(height: 12),
                    _BalanceProofTable(
                      detail: detail,
                      ink: _ink,
                      muted: _muted,
                      fill: const Color(0xFFF4F8FF),
                      border: _border,
                    ),
                  ],
                  if (upiUri != null && upiId != null) ...[
                    const SizedBox(height: 10),
                    _BillUpiQrStrip(
                      upiUri: upiUri!,
                      upiId: upiId!,
                      dueAmount: detail.balanceAfter!,
                      ink: _ink,
                      muted: _muted,
                      border: _border,
                      fill: const Color(0xFFF7FAFF),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: _border),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.billFooterThanks,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: _ink,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              (detail.shopOwner?.trim().isNotEmpty ?? false)
                                  ? l10n.billAuthorizedBy(
                                      detail.shopOwner!.trim(),
                                    )
                                  : l10n.billFooterVerified,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: _muted,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        AppIcons.shieldOk,
                        size: 16,
                        color: Color(0xFF0D9668),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Template 2: Authentic Warm-Ivory Kirana Thermal Slip with Rubber Stamp.
class _ThermalSlipView extends StatelessWidget {
  const _ThermalSlipView({
    required this.detail,
    this.upiId,
    this.upiUri,
  });

  final TransactionDetail detail;
  final String? upiId;
  final String? upiUri;

  static const Color _ink = Color(0xFF1A2233);
  static const Color _muted = Color(0xFF636E82);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tag = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final shopName = detail.shopName.trim().isEmpty
        ? l10n.appTitle
        : detail.shopName.trim();
    final docTitle = BillTextFormatter.billDocumentTitle(l10n, detail.type);
    final modeText = BillTextFormatter.paymentModeEvidence(l10n, detail);
    final badge = _BillStatusBadge.resolve(l10n, detail);
    final dateStr = DateFormat.yMMMd(
      tag,
    ).add_jm().format(detail.effectiveAt.toLocal());
    final lines = parseBillDetailLines(detail.description);

    return ReceiptPaperCard(
      topAccentColor: badge.color,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Centered Kirana shop header.
          Center(
            child: Column(
              children: [
                Text(
                  shopName,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: _ink,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                if ((detail.shopPhone?.trim().isNotEmpty ?? false) ||
                    (detail.shopLocality?.trim().isNotEmpty ?? false)) ...[
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (detail.shopPhone case final p?
                          when p.trim().isNotEmpty)
                        ContactText.displayPhone(p.trim()),
                      if (detail.shopLocality case final l?
                          when l.trim().isNotEmpty)
                        l.trim(),
                    ].join(' · '),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(color: _muted),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  '${detail.voucherCode}  ·  $dateStr',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: _muted,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
          const ReceiptDashedDivider(verticalPadding: 11),
          // Amount + authentic tilted rubber stamp.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    docTitle,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: _muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      MoneyFormatter.format(detail.amount),
                      style: AppTheme.amountStyle(
                        theme.textTheme.headlineMedium,
                      )?.copyWith(color: _ink, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              Transform.rotate(
                angle: -0.07,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: badge.color, width: 1.6),
                    color: badge.color.withValues(alpha: 0.08),
                  ),
                  child: Text(
                    badge.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: badge.color,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              _ModeEvidencePill(
                method: detail.primaryMethod,
                label: modeText,
                color: badge.color,
              ),
              if (detail.referenceNumber case final ref?
                  when ref.trim().isNotEmpty)
                Text(
                  '${l10n.billRefLabel}: ${ref.trim()}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: _ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const ReceiptDashedDivider(verticalPadding: 11),
          _BillMetaLines(
            detail: detail,
            dateStr: dateStr,
            ink: _ink,
            muted: _muted,
            showDate: false,
          ),
          if (lines.isNotEmpty) ...[
            const SizedBox(height: 8),
            _BillDetailsBlock(
              lines: lines,
              ink: _ink,
              muted: _muted,
              border: const Color(0xFFE3DACB),
            ),
          ],
          if (detail.balanceBefore != null && detail.balanceAfter != null) ...[
            const ReceiptDashedDivider(verticalPadding: 11),
            _BalanceProofTable(
              detail: detail,
              ink: _ink,
              muted: _muted,
              fill: const Color(0xFFF6F1E5),
              border: const Color(0xFFE5DCCB),
            ),
          ],
          if (upiUri != null && upiId != null) ...[
            const SizedBox(height: 10),
            _BillUpiQrStrip(
              upiUri: upiUri!,
              upiId: upiId!,
              dueAmount: detail.balanceAfter!,
              ink: _ink,
              muted: _muted,
              border: const Color(0xFFE5DCCB),
              fill: const Color(0xFFFAF6EC),
            ),
          ],
          const ReceiptDashedDivider(verticalPadding: 11),
          Text(
            l10n.billFooterThanks,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium?.copyWith(
              color: _ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.billFooterVerified,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: _muted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

/// Template 3: Royal Ledger Navy & Gold-Stitched Bahi-Khata Proof Card.
class _HeritageKhataView extends StatelessWidget {
  const _HeritageKhataView({
    required this.detail,
    this.upiId,
    this.upiUri,
  });

  final TransactionDetail detail;
  final String? upiId;
  final String? upiUri;

  static const Color _navy = Color(0xFF0D2B5E);
  static const Color _gold = Color(0xFFE6B84C);
  static const Color _ink = Color(0xFF14213D);
  static const Color _muted = Color(0xFF5D6B80);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tag = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final shopName = detail.shopName.trim().isEmpty
        ? l10n.appTitle
        : detail.shopName.trim();
    final docTitle = BillTextFormatter.billDocumentTitle(l10n, detail.type);
    final modeText = BillTextFormatter.paymentModeEvidence(l10n, detail);
    final badge = _BillStatusBadge.resolve(l10n, detail);
    final dateStr = DateFormat.yMMMd(
      tag,
    ).add_jm().format(detail.effectiveAt.toLocal());
    final lines = parseBillDetailLines(detail.description);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF153E82), _navy],
        ),
        borderRadius: AppRadius.card,
        border: Border.all(color: _gold.withValues(alpha: 0.55), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x280D2B5E),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: AppRadius.card,
        child: CustomPaint(
          painter: const _GoldStitchSpinePainter(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 14, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Gold-accented Khata header.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          shopName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${detail.voucherCode}  ·  $docTitle',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: _gold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badge.color,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        badge.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                // Crisp ivory inset ledger page.
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCFBF7),
                    borderRadius: AppRadius.control,
                    border: Border.all(color: _gold.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              MoneyFormatter.format(detail.amount),
                              style:
                                  AppTheme.amountStyle(
                                    theme.textTheme.headlineMedium,
                                  )?.copyWith(
                                    color: _ink,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ),
                          _ModeEvidencePill(
                            method: detail.primaryMethod,
                            label: modeText,
                            color: badge.color,
                          ),
                        ],
                      ),
                      if (detail.referenceNumber case final ref?
                          when ref.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          '${l10n.billRefLabel}: ${ref.trim()}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: _ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      _BillMetaLines(
                        detail: detail,
                        dateStr: dateStr,
                        ink: _ink,
                        muted: _muted,
                      ),
                      if (lines.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _BillDetailsBlock(
                          lines: lines,
                          ink: _ink,
                          muted: _muted,
                          border: const Color(0xFFE5DFCE),
                        ),
                      ],
                      if (detail.balanceBefore != null &&
                          detail.balanceAfter != null) ...[
                        const SizedBox(height: 10),
                        _BalanceProofTable(
                          detail: detail,
                          ink: _ink,
                          muted: _muted,
                          fill: const Color(0xFFF3EFE3),
                          border: const Color(0xFFE3DAC4),
                        ),
                      ],
                      if (upiUri != null && upiId != null) ...[
                        const SizedBox(height: 10),
                        _BillUpiQrStrip(
                          upiUri: upiUri!,
                          upiId: upiId!,
                          dueAmount: detail.balanceAfter!,
                          ink: _ink,
                          muted: _muted,
                          border: const Color(0xFFE3DAC4),
                          fill: const Color(0xFFF9F6ED),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      l10n.billFooterThanks,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      l10n.appTitle,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: _gold,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GoldStitchSpinePainter extends CustomPainter {
  const _GoldStitchSpinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stitchPaint = Paint()
      ..color = const Color(0xAAE6B84C)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final groovePaint = Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = 1;
    canvas.drawLine(
      const Offset(13, 8),
      Offset(13, size.height - 8),
      groovePaint,
    );
    var y = 14.0;
    while (y < size.height - 14) {
      canvas.drawLine(
        Offset(7, y),
        Offset(7, math.min(y + 7, size.height - 14)),
        stitchPaint,
      );
      y += 14;
    }
  }

  @override
  bool shouldRepaint(covariant _GoldStitchSpinePainter oldDelegate) => false;
}

class _ModeEvidencePill extends StatelessWidget {
  const _ModeEvidencePill({
    required this.method,
    required this.label,
    required this.color,
  });

  final PaymentMethod? method;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final icon = switch (method) {
      PaymentMethod.cash => AppIcons.cash,
      PaymentMethod.upi => AppIcons.upi,
      PaymentMethod.bankTransfer => AppIcons.bank,
      _ => AppIcons.creditGiven,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BillMetaLines extends StatelessWidget {
  const _BillMetaLines({
    required this.detail,
    required this.dateStr,
    required this.ink,
    required this.muted,
    this.showDate = true,
  });

  final TransactionDetail detail;
  final String dateStr;
  final Color ink;
  final Color muted;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tag = Localizations.localeOf(context).toLanguageTag();

    return Column(
      children: [
        if (detail.partyName case final name? when name.isNotEmpty)
          _KeyValLine(
            label: detail.partyRole == PartyRole.supplier
                ? l10n.billSupplierAccount
                : l10n.billCustomerAccount,
            value: name,
            ink: ink,
            muted: muted,
            boldValue: true,
          )
        else if (detail.expenseCategoryName case final cat?
            when cat.isNotEmpty) ...[
          _KeyValLine(
            label: l10n.expenseCategoryLabel,
            value: cat,
            ink: ink,
            muted: muted,
            boldValue: true,
          ),
          if (detail.expensePayee case final payee? when payee.isNotEmpty)
            _KeyValLine(
              label: l10n.expensePayeeLabel,
              value: payee,
              ink: ink,
              muted: muted,
            ),
        ],
        if (showDate)
          _KeyValLine(
            label: l10n.txnEffectiveDate,
            value: dateStr,
            ink: ink,
            muted: muted,
          ),
        if (detail.dueAt case final due?)
          _KeyValLine(
            label: l10n.entryDueDate,
            value: DateFormat.yMMMd(tag).format(due.toLocal()),
            ink: const Color(0xFFC96A10),
            muted: muted,
            boldValue: true,
          ),
      ],
    );
  }
}

class _BillDetailsBlock extends StatelessWidget {
  const _BillDetailsBlock({
    required this.lines,
    required this.ink,
    required this.muted,
    required this.border,
  });

  final List<String> lines;
  final Color ink;
  final Color muted;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.billItemsHeading,
            style: theme.textTheme.labelSmall?.copyWith(
              color: muted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0) const SizedBox(height: 2),
            Text(
              lines.length > 1 ? '• ${lines[i]}' : lines[i],
              style: theme.textTheme.bodySmall?.copyWith(
                color: ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BalanceProofTable extends StatelessWidget {
  const _BalanceProofTable({
    required this.detail,
    required this.ink,
    required this.muted,
    required this.fill,
    required this.border,
  });

  final TransactionDetail detail;
  final Color ink;
  final Color muted;
  final Color fill;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final before = detail.balanceBefore!;
    final after = detail.balanceAfter!;
    final signed = detail.signedLedgerAmount ?? Money.zero;
    final role = detail.partyRole ?? PartyRole.customer;
    final beforeKind = BalanceKind.of(role, before);
    final afterKind = BalanceKind.of(role, after);
    final entryPrefix = signed.isNegative ? '−' : '+';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _KeyValLine(
            label: l10n.billPreviousBalance,
            value: before.isZero
                ? MoneyFormatter.format(Money.zero)
                : '${MoneyFormatter.format(before.abs())} (${l10n.balanceLabel(beforeKind)})',
            ink: muted,
            muted: muted,
          ),
          _KeyValLine(
            label: l10n.billThisEntry,
            value: '$entryPrefix${MoneyFormatter.format(signed.abs())}',
            ink: signed.isNegative
                ? const Color(0xFF0D9668)
                : const Color(0xFFC96A10),
            muted: muted,
            boldValue: true,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Divider(height: 1, color: border),
          ),
          _KeyValLine(
            label: l10n.billClosingBalance,
            value: MoneyFormatter.format(after.abs()),
            ink: ink,
            muted: ink,
            boldLabel: true,
            boldValue: true,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              l10n.balanceLabel(afterKind),
              style: theme.textTheme.labelSmall?.copyWith(
                color: after.isZero
                    ? const Color(0xFF0D9668)
                    : const Color(0xFF0A5FE0),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (detail.allocations.activeCount > 0) ...[
            const SizedBox(height: 5),
            Text(
              l10n.billSettledBills(
                detail.allocations.activeCount,
                MoneyFormatter.format(detail.allocations.activeAllocated),
              ),
              style: theme.textTheme.labelSmall?.copyWith(
                color: const Color(0xFF0D9668),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _KeyValLine extends StatelessWidget {
  const _KeyValLine({
    required this.label,
    required this.value,
    required this.ink,
    required this.muted,
    this.boldLabel = false,
    this.boldValue = false,
  });

  final String label;
  final String value;
  final Color ink;
  final Color muted;
  final bool boldLabel;
  final bool boldValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: muted,
                fontWeight: boldLabel ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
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

/// Compact high-contrast UPI scan-to-pay block embedded on unpaid customer
/// credit bills. Uses a pure solid `#FFFFFF` QR card so scanners lock on fast.
class _BillUpiQrStrip extends StatelessWidget {
  const _BillUpiQrStrip({
    required this.upiUri,
    required this.upiId,
    required this.dueAmount,
    required this.ink,
    required this.muted,
    required this.border,
    required this.fill,
  });

  final String upiUri;
  final String upiId;
  final Money dueAmount;
  final Color ink;
  final Color muted;
  final Color border;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final amountText = MoneyFormatter.format(dueAmount);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          QrCodeBox(
            data: upiUri,
            size: 80,
            padding: 5,
            borderRadius: 8,
            borderColor: border,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.upiQrScanToPayAmount(amountText),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  upiId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: const Color(0xFF0A5FE0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.reportsChannelUpi,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: muted,
                    fontSize: 10,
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
