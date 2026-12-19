import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_khata/app/theme/shop_upi_cubit.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/theme/app_bill_template.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/widgets/qr_code_box.dart';
import 'package:smart_khata/features/backup/domain/backup_vault.dart';
import 'package:smart_khata/features/backup/presentation/audit_trail_page.dart';
import 'package:smart_khata/features/backup/presentation/backup_vault_page.dart';
import 'package:smart_khata/features/daily_closing/domain/daily_closing.dart';
import 'package:smart_khata/features/daily_closing/presentation/widgets/daily_closing_proof_sheet.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/ledger/presentation/widgets/digital_bill_card.dart';
import 'package:smart_khata/features/shop/presentation/widgets/shop_upi_qr_sheet.dart';
import 'package:smart_khata/l10n/generated/app_localizations.dart';

import '../../helpers/fakes.dart';

TransactionDetail _creditBillDetail({required Money balanceAfter}) =>
    TransactionDetail(
      transactionId: 'txn-7bfb',
      type: TransactionType.customerCredit,
      amount: Money.fromPaise(50000),
      effectiveAt: DateTime.utc(2026, 12, 19, 9, 54),
      recordedAt: DateTime.utc(2026, 12, 19, 9, 54),
      businessDate: '2026-12-19',
      isReversed: false,
      movements: const [],
      partyName: 'Meena Kirana',
      partyRole: PartyRole.customer,
      partyPhone: '9600000023',
      signedLedgerAmount: Money.fromPaise(50000),
      balanceBefore: Money.zero,
      balanceAfter: balanceAfter,
      description: 'Groceries & oil',
      referenceNumber: 'BILL-209',
      shopName: 'Sri Lakshmi Kirana',
      shopOwner: 'Ramesh Rao',
      shopPhone: '9876543210',
      shopLocality: 'Hyderabad',
    );

class _FakeVaultRepository implements BackupVaultRepository {
  @override
  Stream<Result<BackupVaultOverview>> watchOverview() => Stream.value(
    Ok(
      BackupVaultOverview(
        shopName: 'Sri Lakshmi Kirana',
        currentCounts: const BackupRecordCounts(
          parties: 6,
          transactions: 14,
          expenses: 4,
          dailyClosings: 1,
        ),
        history: [
          BackupHistoryItem(
            id: 'h-1',
            backupId: 'bk-1',
            schemaVersion: 1,
            appVersion: '1.0.0',
            createdAt: DateTime.utc(2026, 12, 19, 8, 30),
            counts: const BackupRecordCounts(
              parties: 6,
              transactions: 14,
              expenses: 4,
              dailyClosings: 1,
            ),
            checksumSha256: 'deadbeef01234567',
            status: BackupStatus.verified,
            destinationLabel: 'Downloads/SmartKhata',
          ),
        ],
      ),
    ),
  );

  @override
  Future<Result<CreatedBackup>> createBackup({
    String destinationLabel = 'Downloads/SmartKhata',
  }) async => Ok(
    CreatedBackup(
      fileName: 'SmartKhata_Backup_test.skbak',
      bytes: Uint8List.fromList([1, 2, 3]),
      record: BackupHistoryItem(
        id: 'h-2',
        backupId: 'bk-2',
        schemaVersion: 1,
        appVersion: '1.0.0',
        createdAt: DateTime.utc(2026, 12, 19, 9),
        counts: BackupRecordCounts.zero,
        checksumSha256: '1234567890abcdef',
        status: BackupStatus.verified,
      ),
    ),
  );

  @override
  Future<Result<RestorePreview>> inspectBackupFile(String path) async => Ok(
    RestorePreview(
      stagedFilePath: path,
      shopName: 'Sri Lakshmi Kirana',
      schemaVersion: 1,
      counts: BackupRecordCounts.zero,
      checksumSha256: 'abcdef1234567890',
      sizeBytes: 1024,
    ),
  );

  @override
  Future<Result<void>> restoreFromStagedFile(String path) async =>
      const Ok(null);

  @override
  Future<Result<CsvExportFile>> buildAccountantCsv({
    DateTime? fromInclusive,
    DateTime? toExclusive,
  }) async => Ok(
    CsvExportFile(
      fileName: 'SmartKhata_Ledger_test.csv',
      bytes: Uint8List.fromList([1, 2, 3]),
      rowCount: 1,
    ),
  );

  @override
  Stream<Result<List<AuditTrailEntry>>> watchAuditTrail({int limit = 150}) =>
      Stream.value(
        Ok([
          AuditTrailEntry(
            id: 'a-1',
            entityType: 'financial_transaction',
            entityId: 'txn-1',
            action: 'transaction_reversed',
            createdAt: DateTime.utc(2026, 12, 19, 9, 15),
            reason: 'Wrong amount entered',
          ),
          AuditTrailEntry(
            id: 'a-2',
            entityType: 'daily_closing',
            entityId: 'dc-1',
            action: 'closed',
            createdAt: DateTime.utc(2026, 12, 19, 9, 10),
            reason: 'Evening drawer check',
          ),
          AuditTrailEntry(
            id: 'a-3',
            entityType: 'financial_transaction',
            entityId: 'txn-2',
            action: 'customer_credit_posted',
            createdAt: DateTime.utc(2026, 12, 19, 9, 5),
          ),
        ]),
      );

  @override
  Future<Result<List<TransactionSearchHit>>> searchTransactions(
    String query, {
    int limit = 25,
  }) async => const Ok([]);
}

void main() {
  group(
    'DigitalBillCard UPI QR embedding (all 3 styles + 2.0x Telugu 320dp)',
    () {
      for (final style in BillTemplateStyle.values) {
        testWidgets(
          '${style.name} embeds UPI QR on unpaid credit bill without 2.0x Telugu overflow',
          (tester) async {
            await tester.binding.setSurfaceSize(const Size(320, 960));
            addTearDown(() => tester.binding.setSurfaceSize(null));

            await tester.pumpWidget(
              MaterialApp(
                locale: const Locale('te'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: AppTheme.light,
                home: MediaQuery(
                  data: const MediaQueryData(
                    size: Size(320, 960),
                    textScaler: TextScaler.linear(2),
                  ),
                  child: Scaffold(
                    body: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: DigitalBillCard(
                        detail: _creditBillDetail(
                          balanceAfter: Money.fromPaise(50000),
                        ),
                        style: style,
                        shopUpiId: 'srilakshmikiran@upi',
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.byType(QrCodeBox), findsOneWidget);
            expect(find.text('srilakshmikiran@upi'), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }

      testWidgets('omits UPI QR when closing balance is zero (settled)', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                child: DigitalBillCard(
                  detail: _creditBillDetail(balanceAfter: Money.zero),
                  style: BillTemplateStyle.executive,
                  shopUpiId: 'srilakshmikiran@upi',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(QrCodeBox), findsNothing);
      });
    },
  );

  group('ShopUpiQrSheet & DailyClosingProofSheet (2.0x Telugu safety)', () {
    testWidgets(
      'ShopUpiQrSheet updates QR on +₹500 chip & handles inline setup',
      (
        tester,
      ) async {
        final settings = InMemorySettingsRepository(
          shopUpiId: 'srilakshmikiran@upi',
        );
        final cubit = ShopUpiCubit(
          settings: settings,
          initialUpiId: 'srilakshmikiran@upi',
        );
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider.value(
            value: cubit,
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: AppTheme.light,
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () => showShopUpiQrSheet(
                        context,
                        shopName: 'Sri Lakshmi Kirana',
                      ),
                      child: const Text('Open QR'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open QR'));
        await tester.pumpAndSettle();

        expect(find.byType(QrCodeBox), findsOneWidget);
        expect(find.text('srilakshmikiran@upi'), findsOneWidget);

        await tester.tap(find.text('+₹100'));
        await tester.pumpAndSettle();
        final qr100 = tester.widget<QrCodeBox>(find.byType(QrCodeBox)).data;
        expect(qr100, contains('am=100'));

        await tester.tap(find.text('+₹500'));
        await tester.pumpAndSettle();
        final qr600 = tester.widget<QrCodeBox>(find.byType(QrCodeBox)).data;
        expect(qr600, contains('am=600'));
        expect(qr600, isNot(qr100));
        expect(find.textContaining('₹600'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'DailyClosingProofSheet renders cleanly at 2.0x Telugu on 320dp',
      (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(320, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('te'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.light,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 900),
                textScaler: TextScaler.linear(2),
              ),
              child: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () => showDailyClosingProofSheet(
                        context,
                        shopName: 'Sri Lakshmi Kirana',
                        dateLabel: '2026-12-19',
                        expectedCash: Money.fromPaise(360000),
                        countedCash: Money.fromPaise(360000),
                        variance: Money.zero,
                        denominations: const DenominationBreakdown({
                          500: 7,
                          100: 1,
                        }),
                        revisionNumber: 1,
                        note: 'Drawer tallied cleanly',
                      ),
                      child: const Text('Open Slip'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open Slip'));
        await tester.pumpAndSettle();

        expect(find.text('Sri Lakshmi Kirana'), findsOneWidget);
        expect(find.text('₹500 × 7'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('BackupVaultPage & AuditTrailPage', () {
    testWidgets('renders BackupVaultPage overview and AuditTrailPage entries', (
      tester,
    ) async {
      final vault = _FakeVaultRepository();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light,
          home: BackupVaultPage(vault: vault, onAppRestored: () {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Backup & export vault'), findsOneWidget);
      expect(find.text('Back up shop now'), findsOneWidget);
      expect(find.text('Check DEADBEEF'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light,
          home: AuditTrailPage(vault: vault),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Shop audit trail'), findsOneWidget);
      expect(find.text('Entry reversed'), findsOneWidget);
      expect(find.text('Wrong amount entered'), findsOneWidget);
      expect(find.text('Daily cash close'), findsOneWidget);
      expect(find.text('Evening drawer check'), findsOneWidget);
      expect(find.text('Credit given'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
