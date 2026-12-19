import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:smart_khata/core/crypto/digest_sha256.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/database/backup_file_inspector.dart';
import 'package:smart_khata/core/database/daos/shop_dao.dart';
import 'package:smart_khata/core/database/daos/vault_dao.dart';
import 'package:smart_khata/core/database/database_files.dart';
import 'package:smart_khata/core/date_time/clock.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/failure_mapper.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/ids/id_generator.dart';
import 'package:smart_khata/core/logging/app_logger.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/backup/domain/backup_vault.dart';
import 'package:smart_khata/features/backup/domain/ledger_csv_formatter.dart';

/// Drift + local filesystem implementation of [BackupVaultRepository].
final class DriftBackupVaultRepository implements BackupVaultRepository {
  const DriftBackupVaultRepository({
    required this._database,
    required this._vault,
    required this._shops,
    required this._databaseDirectory,
    required this._tempDirectory,
    required this._clock,
    required this._ids,
    required this._logger,
  });

  static const String _appVersion = '1.0.0';

  final AppDatabase _database;
  final VaultDao _vault;
  final ShopDao _shops;
  final Future<Directory> Function() _databaseDirectory;
  final Future<Directory> Function() _tempDirectory;
  final Clock _clock;
  final IdGenerator _ids;
  final AppLogger _logger;

  Future<Shop> _requireShop() async {
    final shop = await _shops.currentShop();
    if (shop == null) throw const _MissingShopException();
    return shop;
  }

  @override
  Stream<Result<BackupVaultOverview>> watchOverview() {
    return guardStream<BackupVaultOverview>(
      _shops.watchCurrentShop().asyncExpand((shop) {
        if (shop == null) {
          return Stream.value(
            const BackupVaultOverview(
              shopName: '',
              currentCounts: BackupRecordCounts.zero,
              history: [],
            ),
          );
        }
        return _combineOverview(shop);
      }),
      logger: _logger,
      operation: 'backup.watchOverview',
    );
  }

  Stream<BackupVaultOverview> _combineOverview(Shop shop) {
    final controller = StreamController<BackupVaultOverview>();
    ShopRecordCountRow? latestCounts;
    List<BackupHistoryData>? latestHistory;

    void emitIfReady() {
      if (latestCounts == null || latestHistory == null) return;
      if (controller.isClosed) return;
      controller.add(
        BackupVaultOverview(
          shopName: shop.name,
          currentCounts: BackupRecordCounts(
            parties: latestCounts!.parties,
            transactions: latestCounts!.transactions,
            expenses: latestCounts!.expenses,
            dailyClosings: latestCounts!.dailyClosings,
          ),
          history: [
            for (final row in latestHistory!) _toHistoryItem(row),
          ],
        ),
      );
    }

    final countsSub = _vault.watchCounts(shop.id).listen(
      (c) {
        latestCounts = c;
        emitIfReady();
      },
      onError: controller.addError,
    );
    final historySub = _vault.watchBackupHistory(shop.id).listen(
      (h) {
        latestHistory = h;
        emitIfReady();
      },
      onError: controller.addError,
    );

    controller.onCancel = () async {
      await countsSub.cancel();
      await historySub.cancel();
    };
    return controller.stream;
  }

  @override
  Future<Result<CreatedBackup>> createBackup({
    String destinationLabel = 'Downloads/SmartKhata',
  }) => guard(
    () async {
      final shop = await _requireShop();
      final now = _clock.nowUtc();
      final tempDir = await _tempDirectory();
      if (!tempDir.existsSync()) {
        await tempDir.create(recursive: true);
      }
      final backupId = _ids.newId();
      final tempFile = File(p.join(tempDir.path, 'sk_snap_$backupId.skbak'));
      if (tempFile.existsSync()) await tempFile.delete();

      try {
        await _vault.vacuumInto(tempFile.path);
        final bytes = await tempFile.readAsBytes();
        final checksum = await _sha256OffThread(bytes);
        final countsRow = await _vault.readCounts(shop.id);
        final counts = BackupRecordCounts(
          parties: countsRow.parties,
          transactions: countsRow.transactions,
          expenses: countsRow.expenses,
          dailyClosings: countsRow.dailyClosings,
        );
        final rowId = _ids.newId();
        await _vault.insertBackupHistory(
          BackupHistoryCompanion.insert(
            id: rowId,
            shopId: shop.id,
            backupId: backupId,
            schemaVersion: _database.schemaVersion,
            appVersion: _appVersion,
            createdAt: now,
            recordCountsJson: jsonEncode(counts.toJson()),
            checksumSha256: checksum,
            destinationLabel: Value(destinationLabel),
            status: BackupStatus.verified,
          ),
        );
        final stamp = _fileStamp(now);
        final fileName = 'SmartKhata_Backup_$stamp.skbak';
        _logger.info('backup.create completed');
        return CreatedBackup(
          fileName: fileName,
          bytes: bytes,
          record: BackupHistoryItem(
            id: rowId,
            backupId: backupId,
            schemaVersion: _database.schemaVersion,
            appVersion: _appVersion,
            createdAt: now,
            counts: counts,
            checksumSha256: checksum,
            status: BackupStatus.verified,
            destinationLabel: destinationLabel,
          ),
        );
      } finally {
        if (tempFile.existsSync()) {
          await tempFile.delete();
        }
      }
    },
    logger: _logger,
    operation: 'backup.create',
  );

  @override
  Future<Result<RestorePreview>> inspectBackupFile(
    String stagedFilePath,
  ) async {
    try {
      final file = File(stagedFilePath);
      final inspected = await BackupFileInspector.inspect(file);
      final bytes = await file.readAsBytes();
      final checksum = await _sha256OffThread(bytes);
      return Ok(
        RestorePreview(
          stagedFilePath: stagedFilePath,
          shopName: inspected.shopName,
          schemaVersion: inspected.schemaVersion,
          counts: BackupRecordCounts(
            parties: inspected.parties,
            transactions: inspected.transactions,
            expenses: inspected.expenses,
            dailyClosings: inspected.dailyClosings,
          ),
          checksumSha256: checksum,
          sizeBytes: bytes.length,
        ),
      );
    } on FormatException {
      return const Err(ConstraintFailure(ConstraintKind.check));
    } on Object catch (e, stack) {
      _logger.warning('backup.inspect failed', error: e, stackTrace: stack);
      return const Err(ConstraintFailure(ConstraintKind.check));
    }
  }

  @override
  Future<Result<void>> restoreFromStagedFile(String stagedFilePath) async {
    final check = await inspectBackupFile(stagedFilePath);
    if (check case Err(:final failure)) return Err(failure);
    return guard(
      () async {
        final staged = File(stagedFilePath);
        final dir = await _databaseDirectory();
        await DatabaseFiles.closeAndReplace(_database, dir, staged);
        if (staged.existsSync()) {
          await staged.delete();
        }
        _logger.warning('backup.restore completed');
      },
      logger: _logger,
      operation: 'backup.restore',
    );
  }

  @override
  Future<Result<CsvExportFile>> buildAccountantCsv({
    DateTime? fromInclusive,
    DateTime? toExclusive,
  }) => guard(
    () async {
      final shop = await _requireShop();
      final rows = await _vault.readCsvRows(
        shop.id,
        fromInclusive: fromInclusive,
        toExclusive: toExclusive,
      );
      final domainRows = [
        for (final r in rows)
          CsvExportRow(
            transactionId: r.transactionId,
            businessDate: r.businessDate,
            effectiveAt: r.effectiveAt,
            type: r.type,
            amount: Money.fromPaise(r.amountPaise),
            isReversed: r.isReversed,
            partyName: r.partyName,
            partyRole: r.partyRole,
            expenseCategory: r.expenseCategory,
            paymentMethod: r.paymentMethod,
            direction: r.direction,
            referenceNumber: r.referenceNumber,
            description: r.description,
          ),
      ];
      final bytes = await _encodeCsvOffThread(domainRows);
      final stamp = _fileStamp(_clock.nowUtc());
      return CsvExportFile(
        fileName: 'SmartKhata_Ledger_$stamp.csv',
        bytes: bytes,
        rowCount: domainRows.length,
      );
    },
    logger: _logger,
    operation: 'backup.buildCsv',
  );

  @override
  Stream<Result<List<AuditTrailEntry>>> watchAuditTrail({int limit = 150}) {
    return guardStream<List<AuditTrailEntry>>(
      _shops.watchCurrentShop().asyncExpand((shop) {
        if (shop == null) return Stream.value(const <AuditTrailEntry>[]);
        return _vault
            .watchAuditLogs(shop.id, limit: limit)
            .map(
              (rows) => [
                for (final row in rows)
                  AuditTrailEntry(
                    id: row.id,
                    entityType: row.entityType,
                    entityId: row.entityId,
                    action: row.action,
                    createdAt: row.createdAt,
                    reason: row.reason,
                  ),
              ],
            );
      }),
      logger: _logger,
      operation: 'backup.watchAuditTrail',
    );
  }

  @override
  Future<Result<List<TransactionSearchHit>>> searchTransactions(
    String query, {
    int limit = 25,
  }) => guard(
    () async {
      final shop = await _shops.currentShop();
      if (shop == null) return const <TransactionSearchHit>[];
      final trimmed = query.trim();
      if (trimmed.isEmpty) return const <TransactionSearchHit>[];

      final exactPaise = _tryParseRupeeQueryToPaise(trimmed);

      final rows = await _vault.searchTransactions(
        shop.id,
        query: trimmed,
        exactPaise: exactPaise,
        limit: limit,
      );
      return [
        for (final r in rows)
          TransactionSearchHit(
            transactionId: r.transactionId,
            type: r.type,
            amount: Money.fromPaise(r.amountPaise),
            effectiveAt: r.effectiveAt,
            businessDate: r.businessDate,
            isReversed: r.isReversed,
            partyName: r.partyName,
            partyRole: r.partyRole,
            expenseCategory: r.expenseCategory,
            paymentMethod: r.paymentMethod,
            referenceNumber: r.referenceNumber,
            description: r.description,
          ),
      ];
    },
    logger: _logger,
    operation: 'backup.searchTransactions',
  );

  BackupHistoryItem _toHistoryItem(BackupHistoryData row) {
    var counts = BackupRecordCounts.zero;
    try {
      final decoded = jsonDecode(row.recordCountsJson);
      if (decoded is Map<String, Object?>) {
        counts = BackupRecordCounts.fromJson(decoded);
      }
    } on FormatException {
      // Keep zero fallback if malformed.
    }
    return BackupHistoryItem(
      id: row.id,
      backupId: row.backupId,
      schemaVersion: row.schemaVersion,
      appVersion: row.appVersion,
      createdAt: row.createdAt,
      counts: counts,
      checksumSha256: row.checksumSha256,
      status: row.status,
      destinationLabel: row.destinationLabel,
      failureCode: row.failureCode,
    );
  }

  static int? _tryParseRupeeQueryToPaise(String raw) {
    final cleaned = raw.replaceAll('₹', '').replaceAll(',', '').trim();
    if (!RegExp(r'^\d{1,9}(\.\d{1,2})?$').hasMatch(cleaned)) return null;
    final parts = cleaned.split('.');
    final rupees = int.tryParse(parts[0]);
    if (rupees == null) return null;
    final paisePart = parts.length == 2
        ? int.tryParse(parts[1].padRight(2, '0')) ?? 0
        : 0;
    final total = rupees * 100 + paisePart;
    return total > 0 && total <= Money.maxPaise ? total : null;
  }

  static String _fileStamp(DateTime utc) {
    final local = utc.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$y$m${d}_$h$min';
  }
}

final class _MissingShopException implements Exception {
  const _MissingShopException();
}

/// Top-level isolate entry points so closures never implicitly capture `this`.
Future<String> _sha256OffThread(Uint8List bytes) =>
    Isolate.run(() => DigestSha256.hex(bytes));

Future<Uint8List> _encodeCsvOffThread(List<CsvExportRow> rows) =>
    Isolate.run(() => LedgerCsvFormatter.buildUtf8BomBytes(rows));
