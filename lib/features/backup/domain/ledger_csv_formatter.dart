import 'dart:convert';
import 'dart:typed_data';

import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/backup/domain/backup_vault.dart';

/// Pure-Dart RFC-4180 UTF-8 BOM CSV generator for CA / Accountant exports.
///
/// Formats all currency values strictly from integer [Money.paise] (never
/// `double`), and neutralizes spreadsheet formula injection (`=`, `+`, `-`, `@`
/// prefixes in user-entered notes or names).
abstract final class LedgerCsvFormatter {
  static const List<String> headers = [
    'Date',
    'Voucher No',
    'Entry Type',
    'Party / Category',
    'Account Role',
    'Payment Mode',
    'Cash Direction',
    'Ref / UTR',
    'Amount (INR)',
    'Status',
    'Notes',
  ];

  /// Formats integer paise to exact two-decimal INR CSV string (`1200.00`).
  static String formatDecimalRupees(Money amount) {
    final abs = amount.paise.abs();
    final rupees = abs ~/ 100;
    final paise = abs % 100;
    final sign = amount.paise < 0 ? '-' : '';
    return '$sign$rupees.${paise.toString().padLeft(2, '0')}';
  }

  /// Renders [rows] into an Excel/Tally-ready CSV string (without BOM).
  static String buildCsvText(List<CsvExportRow> rows) {
    final buffer = StringBuffer()..writeln(headers.map(_escape).join(','));
    for (final row in rows) {
      final partyOrCat = row.partyName ?? row.expenseCategory ?? '';
      final role = switch (row.partyRole) {
        PartyRole.customer => 'Customer',
        PartyRole.supplier => 'Supplier',
        null => row.type == TransactionType.expense ? 'Shop Expense' : 'Shop',
      };
      final mode = switch (row.paymentMethod) {
        PaymentMethod.cash => 'Cash',
        PaymentMethod.upi => 'UPI',
        PaymentMethod.bankTransfer => 'Bank Transfer',
        PaymentMethod.cheque => 'Cheque',
        PaymentMethod.other => 'Other',
        null => 'Credit / Non-cash',
      };
      final direction = switch (row.direction) {
        MovementDirection.inflow => 'Inflow',
        MovementDirection.outflow => 'Outflow',
        null => 'Non-cash',
      };
      final status = row.isReversed
          ? 'Reversed'
          : (row.type == TransactionType.transactionReversal
                ? 'Reversal'
                : 'Active');

      final fields = <String>[
        row.businessDate,
        row.voucherCode,
        _typeLabel(row.type),
        partyOrCat,
        role,
        mode,
        direction,
        row.referenceNumber ?? '',
        formatDecimalRupees(row.amount),
        status,
        row.description ?? '',
      ];
      buffer.writeln(fields.map(_escape).join(','));
    }
    return buffer.toString();
  }

  /// Renders [rows] as UTF-8 bytes prefixed with a BOM (`EF BB BF`) so
  /// Microsoft Excel on Windows/Android opens Telugu and ₹ text cleanly.
  static Uint8List buildUtf8BomBytes(List<CsvExportRow> rows) {
    final body = utf8.encode(buildCsvText(rows));
    final out = Uint8List(3 + body.length);
    out[0] = 0xEF;
    out[1] = 0xBB;
    out[2] = 0xBF;
    out.setRange(3, out.length, body);
    return out;
  }

  static String _escape(String raw) {
    var value = raw.replaceAll('\r\n', ' ').replaceAll('\n', ' ');
    if (value.isNotEmpty) {
      final first = value[0];
      if (first == '=' || first == '+' || first == '@' || first == '\t') {
        value = "'$value";
      }
    }
    final needsQuotes =
        value.contains(',') || value.contains('"') || value.contains('\r');
    if (!needsQuotes) return value;
    return '"${value.replaceAll('"', '""')}"';
  }

  static String _typeLabel(TransactionType type) => switch (type) {
    TransactionType.openingBalance => 'Opening Balance',
    TransactionType.customerCredit => 'Credit Given',
    TransactionType.customerPayment => 'Payment Received',
    TransactionType.customerSalesReturn => 'Sales Return',
    TransactionType.supplierPurchase => 'Supplier Purchase',
    TransactionType.supplierPayment => 'Supplier Payment',
    TransactionType.supplierPurchaseReturn => 'Purchase Return',
    TransactionType.customerRefund => 'Customer Refund',
    TransactionType.supplierRefund => 'Supplier Refund',
    TransactionType.expense => 'Shop Expense',
    TransactionType.cashAdjustment => 'Cash Adjustment',
    TransactionType.bankAdjustment => 'Bank Adjustment',
    TransactionType.partyAdjustment => 'Party Adjustment',
    TransactionType.transactionReversal => 'Reversal Entry',
  };
}
