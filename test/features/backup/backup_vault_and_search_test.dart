import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:smart_khata/core/crypto/digest_sha256.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/database/database_files.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/backup/data/drift_backup_vault_repository.dart';
import 'package:smart_khata/features/backup/domain/backup_vault.dart';
import 'package:smart_khata/features/backup/domain/ledger_csv_formatter.dart';
import 'package:smart_khata/features/ledger/data/drift_ledger_repository.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/parties/data/drift_party_repository.dart';
import 'package:smart_khata/features/parties/domain/party_repository.dart';
import 'package:smart_khata/features/shop/data/drift_shop_repository.dart';
import 'package:smart_khata/features/shop/domain/shop.dart';

import '../../helpers/fakes.dart';
import '../../helpers/test_database.dart';

void main() {
  group('LedgerCsvFormatter (pure Dart)', () {
    test(
      'formats UTF-8 BOM, integer-paise rupees, quotes & neutralizes formulas',
      () {
        final rows = [
          CsvExportRow(
            transactionId: 'txn-9a8b',
            businessDate: '2026-12-18',
            effectiveAt: DateTime.utc(2026, 12, 18, 9, 30),
            type: TransactionType.customerPayment,
            amount: Money.fromPaise(243050),
            isReversed: false,
            partyName: '=MALICIOUS, Store "A"',
            partyRole: PartyRole.customer,
            paymentMethod: PaymentMethod.upi,
            direction: MovementDirection.inflow,
            referenceNumber: 'UPI-778201',
            description: 'Oil, atta & sugar',
          ),
        ];

        final bytes = LedgerCsvFormatter.buildUtf8BomBytes(rows);
        expect(bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);

        final text = utf8.decode(bytes.sublist(3));
        final lines = const LineSplitter().convert(text);
        expect(lines.length, 2);
        expect(lines.first, contains('Voucher No,Entry Type,Party / Category'));
        expect(lines[1], contains('SK-261218-9A8B'));
        expect(lines[1], contains('UPI-778201'));
        expect(lines[1], contains('2430.50'));
        // Formula prefix neutralized with leading apostrophe and CSV-quoted.
        expect(lines[1], contains('"\'=MALICIOUS, Store ""A"""'));
      },
    );

    test('formats BackupRecordCounts & BackupHistoryItem props & checksum', () {
      const counts = BackupRecordCounts(
        parties: 4,
        transactions: 12,
        expenses: 3,
        dailyClosings: 1,
      );
      expect(BackupRecordCounts.fromJson(counts.toJson()), counts);

      final item = BackupHistoryItem(
        id: 'b-1',
        backupId: 'bk-1',
        schemaVersion: 1,
        appVersion: '1.0.0',
        createdAt: DateTime.utc(2026, 12, 19),
        counts: counts,
        checksumSha256: 'a1b2c3d4e5f60000',
        status: BackupStatus.verified,
        destinationLabel: 'Downloads/SmartKhata',
      );
      expect(item.shortChecksum, 'A1B2C3D4');
      expect(item.props.length, 10);

      final overview = BackupVaultOverview(
        shopName: 'Sri Lakshmi Kirana',
        currentCounts: counts,
        history: [item],
      );
      expect(overview.latestVerified, item);
    });
  });

  group(
    'DriftBackupVaultRepository (SQLite snapshot, restore, CSV, audit & search)',
    () {
      late Directory tempRoot;
      late Directory dbDir;
      late Directory scratchDir;
      late AppDatabase db;
      late FakeClock clock;
      late SequenceIdGenerator ids;
      late RecordingLogger logger;
      late DriftBackupVaultRepository vault;
      late DriftShopRepository shops;
      late DriftPartyRepository parties;
      late DriftLedgerRepository ledger;

      setUp(() async {
        tempRoot = await Directory.systemTemp.createTemp('sk_vault_test_');
        dbDir = await Directory(p.join(tempRoot.path, 'db')).create();
        scratchDir = await Directory(p.join(tempRoot.path, 'tmp')).create();
        db = createTestDatabase();
        clock = FakeClock(DateTime.utc(2026, 12, 19, 10));
        ids = SequenceIdGenerator();
        logger = RecordingLogger();
        shops = DriftShopRepository(
          database: db,
          dao: db.shopDao,
          clock: clock,
          ids: ids,
          logger: logger,
        );
        parties = DriftPartyRepository(
          database: db,
          parties: db.partiesDao,
          shops: db.shopDao,
          clock: clock,
          ids: ids,
          logger: logger,
        );
        ledger = DriftLedgerRepository(
          database: db,
          ledger: db.ledgerDao,
          parties: db.partiesDao,
          shops: db.shopDao,
          clock: clock,
          ids: ids,
          logger: logger,
        );
        vault = DriftBackupVaultRepository(
          database: db,
          vault: db.vaultDao,
          shops: db.shopDao,
          databaseDirectory: () async => dbDir,
          tempDirectory: () async => scratchDir,
          clock: clock,
          ids: ids,
          logger: logger,
        );

        await shops.createShop(
          profile: const ShopProfile(
            name: 'Sri Lakshmi Kirana',
            ownerName: 'Ramesh Rao',
            phone: '9876543210',
          ),
          localeCode: 'en',
          openingCash: Money.fromPaise(500000),
        );
        final partyRes = await parties.create(
          const PartyDraft(
            name: 'Meena Kirana',
            roles: {PartyRole.customer},
            phone: '9600000023',
          ),
        );
        final details =
            (await parties.watchDetails(partyRes.valueOrNull!).first)
                .valueOrNull!;
        final accountId = details.account(PartyRole.customer)!.accountId;

        await ledger.post(
          EntryPosting(
            accountId: accountId,
            type: EntryType.customerCredit,
            amount: Money.fromPaise(120000),
            operationId: ids.newId(),
            description: 'Cooking oil & rice bag',
            referenceNumber: 'BILL-104',
          ),
        );
        await ledger.post(
          EntryPosting(
            accountId: accountId,
            type: EntryType.customerPayment,
            amount: Money.fromPaise(45000),
            method: PaymentMethod.upi,
            operationId: ids.newId(),
            description: 'PhonePe part settlement',
            referenceNumber: 'UPI-778201',
          ),
        );
      });

      tearDown(() async {
        await db.close();
        if (tempRoot.existsSync()) {
          await tempRoot.delete(recursive: true);
        }
      });

      test(
        'creates atomic verified snapshot, records backup_history & inspects cleanly',
        () async {
          final createdRes = await vault.createBackup();
          expect(createdRes, isA<Ok<CreatedBackup>>());
          final created = createdRes.valueOrNull!;
          expect(created.fileName, startsWith('SmartKhata_Backup_'));
          expect(created.fileName, endsWith('.skbak'));
          expect(created.bytes, isNotEmpty);
          expect(
            created.record.checksumSha256,
            DigestSha256.hex(created.bytes),
          );
          expect(created.record.counts.parties, 1);
          expect(created.record.counts.transactions, 2);

          final overview = (await vault.watchOverview().first).valueOrNull!;
          expect(overview.shopName, 'Sri Lakshmi Kirana');
          expect(overview.history, hasLength(1));
          expect(
            overview.latestVerified?.checksumSha256,
            created.record.checksumSha256,
          );

          // Write snapshot bytes to a staged file and verify inspectBackupFile.
          final staged = File(p.join(scratchDir.path, 'picked.skbak'));
          await staged.writeAsBytes(created.bytes);
          final previewRes = await vault.inspectBackupFile(staged.path);
          expect(previewRes, isA<Ok<RestorePreview>>());
          final preview = previewRes.valueOrNull!;
          expect(preview.shopName, 'Sri Lakshmi Kirana');
          expect(preview.counts.parties, 1);
          expect(preview.counts.transactions, 2);

          // Corrupt / non-SQLite file is rejected safely.
          final badFile = File(p.join(scratchDir.path, 'not_a_db.txt'));
          await badFile.writeAsString('definitely not sqlite');
          final badRes = await vault.inspectBackupFile(badFile.path);
          expect(badRes, isA<Err<RestorePreview>>());
          expect(badRes.failureOrNull, isA<ConstraintFailure>());
        },
      );

      test(
        'exports accountant CSV, streams audit trail & searches by UTR/ref/note/amount',
        () async {
          final csvRes = await vault.buildAccountantCsv();
          expect(csvRes, isA<Ok<CsvExportFile>>());
          final csv = csvRes.valueOrNull!;
          expect(csv.rowCount, 2);
          final decoded = utf8.decode(csv.bytes.sublist(3));
          expect(decoded, contains('UPI-778201'));
          expect(decoded, contains('BILL-104'));
          expect(decoded, contains('450.00'));
          expect(decoded, contains('1200.00'));

          final auditEntries =
              (await vault.watchAuditTrail().first).valueOrNull!;
          expect(auditEntries, isNotEmpty);

          // Search by UTR number.
          final byUtr = (await vault.searchTransactions(
            'UPI-778201',
          )).valueOrNull!;
          expect(byUtr, hasLength(1));
          expect(byUtr.first.amount, Money.fromPaise(45000));

          // Search by bill reference.
          final byBill = (await vault.searchTransactions(
            'BILL-104',
          )).valueOrNull!;
          expect(byBill, hasLength(1));
          expect(byBill.first.description, contains('Cooking oil'));

          // Search by exact rupee amount.
          final byAmount = (await vault.searchTransactions('450')).valueOrNull!;
          expect(byAmount, hasLength(1));
          expect(byAmount.first.referenceNumber, 'UPI-778201');
        },
      );

      test(
        'restores a verified on-disk database via DatabaseFiles.closeAndReplace',
        () async {
          final created = (await vault.createBackup()).valueOrNull!;
          final staged = File(p.join(scratchDir.path, 'restore_src.skbak'));
          await staged.writeAsBytes(created.bytes);

          // Create an on-disk database first, then swap it with the backup.
          final onDiskFile = DatabaseFiles.mainFile(dbDir);
          final liveDb = AppDatabase(NativeDatabase(onDiskFile));
          final liveVault = DriftBackupVaultRepository(
            database: liveDb,
            vault: liveDb.vaultDao,
            shops: liveDb.shopDao,
            databaseDirectory: () async => dbDir,
            tempDirectory: () async => scratchDir,
            clock: clock,
            ids: ids,
            logger: logger,
          );
          await liveDb.shopDao.currentShop(); // initialize empty schema on disk

          final restoreRes = await liveVault.restoreFromStagedFile(staged.path);
          expect(restoreRes, isA<Ok<void>>());

          // Reopen on-disk database and confirm restored shop & bills are intact.
          final reopened = AppDatabase(NativeDatabase(onDiskFile));
          try {
            final shop = await reopened.shopDao.currentShop();
            expect(shop?.name, 'Sri Lakshmi Kirana');
            final counts = await reopened.vaultDao.readCounts(shop!.id);
            expect(counts.parties, 1);
            expect(counts.transactions, 2);
          } finally {
            await reopened.close();
          }
        },
      );
    },
  );
}
