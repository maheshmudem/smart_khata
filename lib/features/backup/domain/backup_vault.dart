import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';

/// Snapshot counts recorded in `backup_history.record_counts_json` and
/// previewed before restoring a backup file.
final class BackupRecordCounts extends Equatable {
  const BackupRecordCounts({
    required this.parties,
    required this.transactions,
    required this.expenses,
    required this.dailyClosings,
  });

  factory BackupRecordCounts.fromJson(Map<String, Object?> json) =>
      BackupRecordCounts(
        parties: (json['parties'] as num?)?.toInt() ?? 0,
        transactions: (json['transactions'] as num?)?.toInt() ?? 0,
        expenses: (json['expenses'] as num?)?.toInt() ?? 0,
        dailyClosings: (json['dailyClosings'] as num?)?.toInt() ?? 0,
      );

  static const BackupRecordCounts zero = BackupRecordCounts(
    parties: 0,
    transactions: 0,
    expenses: 0,
    dailyClosings: 0,
  );

  final int parties;
  final int transactions;
  final int expenses;
  final int dailyClosings;

  Map<String, int> toJson() => {
    'parties': parties,
    'transactions': transactions,
    'expenses': expenses,
    'dailyClosings': dailyClosings,
  };

  @override
  List<Object?> get props => [parties, transactions, expenses, dailyClosings];
}

/// One row from the append-only `backup_history` table.
final class BackupHistoryItem extends Equatable {
  const BackupHistoryItem({
    required this.id,
    required this.backupId,
    required this.schemaVersion,
    required this.appVersion,
    required this.createdAt,
    required this.counts,
    required this.checksumSha256,
    required this.status,
    this.destinationLabel,
    this.failureCode,
  });

  final String id;
  final String backupId;
  final int schemaVersion;
  final String appVersion;
  final DateTime createdAt;
  final BackupRecordCounts counts;
  final String checksumSha256;
  final BackupStatus status;
  final String? destinationLabel;
  final String? failureCode;

  /// Compact 8-character uppercase verification code shown calmly in UI.
  String get shortChecksum => checksumSha256.length >= 8
      ? checksumSha256.substring(0, 8).toUpperCase()
      : checksumSha256.toUpperCase();

  @override
  List<Object?> get props => [
    id,
    backupId,
    schemaVersion,
    appVersion,
    createdAt,
    counts,
    checksumSha256,
    status,
    destinationLabel,
    failureCode,
  ];
}

/// Live summary shown at the top of the Offline Backup Vault screen.
final class BackupVaultOverview extends Equatable {
  const BackupVaultOverview({
    required this.shopName,
    required this.currentCounts,
    required this.history,
  });

  final String shopName;
  final BackupRecordCounts currentCounts;
  final List<BackupHistoryItem> history;

  BackupHistoryItem? get latestVerified {
    for (final item in history) {
      if (item.status == BackupStatus.verified ||
          item.status == BackupStatus.created) {
        return item;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [shopName, currentCounts, history];
}

/// Output of creating an atomic offline SQLite snapshot.
final class CreatedBackup extends Equatable {
  const CreatedBackup({
    required this.fileName,
    required this.bytes,
    required this.record,
  });

  final String fileName;
  final Uint8List bytes;
  final BackupHistoryItem record;

  @override
  List<Object?> get props => [fileName, bytes.length, record];
}

/// Verified metadata extracted from a user-selected `.skbak` file before
/// replacing the on-device database.
final class RestorePreview extends Equatable {
  const RestorePreview({
    required this.stagedFilePath,
    required this.shopName,
    required this.schemaVersion,
    required this.counts,
    required this.checksumSha256,
    required this.sizeBytes,
  });

  final String stagedFilePath;
  final String shopName;
  final int schemaVersion;
  final BackupRecordCounts counts;
  final String checksumSha256;
  final int sizeBytes;

  String get shortChecksum => checksumSha256.length >= 8
      ? checksumSha256.substring(0, 8).toUpperCase()
      : checksumSha256.toUpperCase();

  @override
  List<Object?> get props => [
    stagedFilePath,
    shopName,
    schemaVersion,
    counts,
    checksumSha256,
    sizeBytes,
  ];
}

/// One row for the CA / Accountant CSV register export.
final class CsvExportRow extends Equatable {
  const CsvExportRow({
    required this.transactionId,
    required this.businessDate,
    required this.effectiveAt,
    required this.type,
    required this.amount,
    required this.isReversed,
    this.partyName,
    this.partyRole,
    this.expenseCategory,
    this.paymentMethod,
    this.direction,
    this.referenceNumber,
    this.description,
  });

  final String transactionId;
  final String businessDate;
  final DateTime effectiveAt;
  final TransactionType type;
  final Money amount;
  final bool isReversed;
  final String? partyName;
  final PartyRole? partyRole;
  final String? expenseCategory;
  final PaymentMethod? paymentMethod;
  final MovementDirection? direction;
  final String? referenceNumber;
  final String? description;

  /// Deterministic voucher code (`SK-YYMMDD-XXXX`) matching `TransactionDetail`.
  String get voucherCode {
    final compactDate = businessDate.replaceAll('-', '');
    final yyMmDd = compactDate.length >= 8
        ? compactDate.substring(2, 8)
        : compactDate;
    final cleaned = transactionId
        .replaceAll(RegExp('[^A-Za-z0-9]'), '')
        .toUpperCase();
    final suffix = cleaned.length >= 4
        ? cleaned.substring(cleaned.length - 4)
        : cleaned.padLeft(4, '0');
    return 'SK-$yyMmDd-$suffix';
  }

  @override
  List<Object?> get props => [
    transactionId,
    businessDate,
    effectiveAt,
    type,
    amount,
    isReversed,
    partyName,
    partyRole,
    expenseCategory,
    paymentMethod,
    direction,
    referenceNumber,
    description,
  ];
}

/// Generated UTF-8 BOM CSV register ready to save to Downloads or share.
final class CsvExportFile extends Equatable {
  const CsvExportFile({
    required this.fileName,
    required this.bytes,
    required this.rowCount,
  });

  final String fileName;
  final Uint8List bytes;
  final int rowCount;

  @override
  List<Object?> get props => [fileName, bytes.length, rowCount];
}

/// Read-only view of one immutable `audit_logs` record.
final class AuditTrailEntry extends Equatable {
  const AuditTrailEntry({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.action,
    required this.createdAt,
    this.reason,
  });

  final String id;
  final String entityType;
  final String entityId;
  final String action;
  final DateTime createdAt;
  final String? reason;

  @override
  List<Object?> get props => [
    id,
    entityType,
    entityId,
    action,
    createdAt,
    reason,
  ];
}

/// One matching bill, payment, or expense returned by Universal Counter Search.
final class TransactionSearchHit extends Equatable {
  const TransactionSearchHit({
    required this.transactionId,
    required this.type,
    required this.amount,
    required this.effectiveAt,
    required this.businessDate,
    required this.isReversed,
    this.partyName,
    this.partyRole,
    this.expenseCategory,
    this.paymentMethod,
    this.referenceNumber,
    this.description,
  });

  final String transactionId;
  final TransactionType type;
  final Money amount;
  final DateTime effectiveAt;
  final String businessDate;
  final bool isReversed;
  final String? partyName;
  final PartyRole? partyRole;
  final String? expenseCategory;
  final PaymentMethod? paymentMethod;
  final String? referenceNumber;
  final String? description;

  String get voucherCode {
    final compactDate = businessDate.replaceAll('-', '');
    final yyMmDd = compactDate.length >= 8
        ? compactDate.substring(2, 8)
        : compactDate;
    final cleaned = transactionId
        .replaceAll(RegExp('[^A-Za-z0-9]'), '')
        .toUpperCase();
    final suffix = cleaned.length >= 4
        ? cleaned.substring(cleaned.length - 4)
        : cleaned.padLeft(4, '0');
    return 'SK-$yyMmDd-$suffix';
  }

  @override
  List<Object?> get props => [
    transactionId,
    type,
    amount,
    effectiveAt,
    businessDate,
    isReversed,
    partyName,
    partyRole,
    expenseCategory,
    paymentMethod,
    referenceNumber,
    description,
  ];
}

/// Offline Backup Vault, Accountant CSV Export, Audit Trail, and Universal
/// Transaction Search contract.
abstract interface class BackupVaultRepository {
  /// Watches current record counts and the persisted `backup_history` timeline.
  Stream<Result<BackupVaultOverview>> watchOverview();

  /// Creates an atomic WAL-safe SQLite snapshot (`VACUUM INTO`), computes its
  /// SHA-256 checksum, and logs a verified row in `backup_history`.
  Future<Result<CreatedBackup>> createBackup({
    String destinationLabel = 'Downloads/SmartKhata',
  });

  /// Validates a user-picked backup file at [stagedFilePath] and previews its
  /// shop identity & record counts before any replacement occurs.
  Future<Result<RestorePreview>> inspectBackupFile(String stagedFilePath);

  /// Replaces the on-device database with the verified staged backup file.
  /// After this returns [Ok], the caller must trigger app restart.
  Future<Result<void>> restoreFromStagedFile(String stagedFilePath);

  /// Generates an Excel/Tally-ready UTF-8 BOM CSV register of shop entries.
  Future<Result<CsvExportFile>> buildAccountantCsv({
    DateTime? fromInclusive,
    DateTime? toExclusive,
  });

  /// Watches immutable shop audit records (`audit_logs`) newest-first.
  Stream<Result<List<AuditTrailEntry>>> watchAuditTrail({int limit = 150});

  /// Searches posted transactions by UTR/Ref No., voucher code, description,
  /// party/category name, or exact rupee amount.
  Future<Result<List<TransactionSearchHit>>> searchTransactions(
    String query, {
    int limit = 25,
  });
}
