import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/widgets/bill_calculator_sheet.dart';
import 'package:smart_khata/features/dashboard/domain/dashboard.dart';
import 'package:smart_khata/features/dashboard/presentation/home_cubit.dart';
import 'package:smart_khata/features/dashboard/presentation/home_page.dart';
import 'package:smart_khata/features/dashboard/presentation/widgets/shop_share_formatter.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/l10n/generated/app_localizations_en.dart';
import 'package:smart_khata/l10n/generated/app_localizations_te.dart';

import '../../helpers/fake_repositories.dart';
import '../../helpers/pump_app.dart';

void main() {
  final en = AppLocalizationsEn();
  final te = AppLocalizationsTe();

  DashboardSummary richSummary() {
    final today = BusinessDate(2026, 12, 19);
    return DashboardSummary(
      shopName: 'Sri Lakshmi Kirana',
      today: today,
      customers: RoleTotals(
        owed: Money.fromPaise(771100),
        advance: Money.fromPaise(20000),
        accountsWithDues: 4,
        accounts: 6,
      ),
      suppliers: RoleTotals(
        owed: Money.fromPaise(885000),
        advance: Money.fromPaise(50000),
        accountsWithDues: 2,
        accounts: 3,
      ),
      todayCredit: Money.fromPaise(120000),
      todayCollections: Money.fromPaise(60000),
      todayExpenses: Money.fromPaise(50000),
      cashBalance: Money.fromPaise(360000),
      bankBalance: Money.fromPaise(105000),
      overdueCount: 5,
      overdueTotal: Money.fromPaise(536100),
      supplierOverdueCount: 1,
      supplierOverdueTotal: Money.fromPaise(185000),
      todayClosing: TodayClosingStatus(
        state: TodayClosingState.tallied,
        variance: Money.zero,
        counted: Money.fromPaise(360000),
        revisionNumber: 1,
      ),
      alerts: [
        ActionableAlert(
          kind: ActionableAlertKind.overdueCustomer,
          partyId: 'p-1',
          partyName: 'Lakshmi Devi',
          role: PartyRole.customer,
          amount: Money.fromPaise(243050),
          daysCount: 20,
          billCount: 2,
        ),
        ActionableAlert(
          kind: ActionableAlertKind.overdueSupplier,
          partyId: 'p-2',
          partyName: 'Sri Balaji Wholesale',
          role: PartyRole.supplier,
          amount: Money.fromPaise(185000),
          daysCount: 12,
        ),
        ActionableAlert(
          kind: ActionableAlertKind.nearCreditLimit,
          partyId: 'p-3',
          partyName: 'Kiran General Store',
          role: PartyRole.customer,
          amount: Money.fromPaise(185000),
          secondaryAmount: Money.fromPaise(200000),
        ),
      ],
      weeklyPulse: [
        for (var i = 6; i >= 0; i--)
          DailyPulsePoint(
            date: today.addDays(-i),
            credit: Money.fromPaise((7 - i) * 20000),
            collected: Money.fromPaise((7 - i) * 10000),
            expenses: Money.fromPaise(i == 0 ? 50000 : 15000),
            purchases: Money.zero,
          ),
      ],
      recent: [
        ActivityItem(
          transactionId: 'tx-1',
          partyId: 'p-3',
          partyName: 'Kiran General Store',
          role: PartyRole.customer,
          type: TransactionType.customerCredit,
          signedAmount: Money.fromPaise(120000),
          effectiveAt: DateTime.utc(2026, 12, 19, 8),
          description: 'Cold drinks & biscuits crate',
        ),
        ActivityItem(
          transactionId: 'tx-2',
          partyId: 'p-1',
          partyName: 'Ravi Kumar',
          role: PartyRole.customer,
          type: TransactionType.customerPayment,
          signedAmount: Money.fromPaise(-60000),
          effectiveAt: DateTime.utc(2026, 12, 19, 7),
          description: 'Counter cash part payment',
          paymentMethod: PaymentMethod.cash,
        ),
        ActivityItem(
          transactionId: 'tx-3',
          partyId: '',
          partyName: 'Tea & snacks',
          role: PartyRole.supplier,
          type: TransactionType.expense,
          signedAmount: Money.fromPaise(-18000),
          effectiveAt: DateTime.utc(2026, 12, 19, 6),
          description: 'Staff tea and snacks',
          paymentMethod: PaymentMethod.cash,
          isExpense: true,
        ),
      ],
    );
  }

  group('AppRoutes pre-fill query helpers', () {
    test('encodes and parses party, positive paise amount, and note', () {
      final path = AppRoutes.entry(
        EntryType.customerPayment,
        partyId: 'p-9',
        amountPaise: 243050,
        note: '  Rice + Oil  ',
      );
      final uri = Uri.parse(path);
      expect(uri.path, '/entry/${EntryType.customerPayment.code}');
      expect(uri.queryParameters['party'], 'p-9');
      expect(AppRoutes.amountPaiseFrom(uri.queryParameters), 243050);
      expect(AppRoutes.noteFrom(uri.queryParameters), 'Rice + Oil');

      final expPath = AppRoutes.expenseNewWith(
        amountPaise: 50000,
        note: '320 + 180',
      );
      final expUri = Uri.parse(expPath);
      expect(expUri.path, AppRoutes.expenseNew);
      expect(AppRoutes.amountPaiseFrom(expUri.queryParameters), 50000);
      expect(AppRoutes.noteFrom(expUri.queryParameters), '320 + 180');
      expect(AppRoutes.amountPaiseFrom(const {'amount': '-5'}), isNull);
      expect(AppRoutes.amountPaiseFrom(const {'amount': 'abc'}), isNull);
    });
  });

  group('ShopShareFormatter', () {
    setUpAll(() async {
      await initializeDateFormatting('en');
      await initializeDateFormatting('te');
    });

    test(
      'formats bilingual reminders and daily brief with zero forbidden terms',
      () {
        final summary = richSummary();
        final enBrief = ShopShareFormatter.dailyBrief(
          l10n: en,
          summary: summary,
          localeTag: 'en',
        );
        final teBrief = ShopShareFormatter.dailyBrief(
          l10n: te,
          summary: summary,
          localeTag: 'te',
        );
        expect(enBrief, contains('Sri Lakshmi Kirana'));
        expect(enBrief, contains('₹7,711'));
        expect(enBrief, contains('₹8,850'));
        expect(enBrief, contains('₹3,600'));
        expect(enBrief, contains('₹1,050'));
        expect(teBrief, contains('Sri Lakshmi Kirana'));

        for (final forbidden in [
          'profit',
          'net worth',
          'gst',
          'delivered',
          'synced',
          'cloud backup',
        ]) {
          expect(enBrief.toLowerCase(), isNot(contains(forbidden)));
        }

        final reminder = ShopShareFormatter.paymentReminder(
          l10n: en,
          partyName: 'Lakshmi Devi',
          shopName: 'Sri Lakshmi Kirana',
          amount: Money.fromPaise(243050),
        );
        expect(reminder, contains('Lakshmi Devi'));
        expect(reminder, contains('Sri Lakshmi Kirana'));
        expect(reminder, contains('₹2,430.50'));
      },
    );
  });

  group('BillCalculatorSheet standalone direct handoff', () {
    testWidgets('returns chosen target and breakdown for Give credit', (
      tester,
    ) async {
      BillCalculatorResult? output;
      await tester.pumpApp(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              output = await showBillCalculatorSheet(
                context,
                showDirectActions: true,
              );
            },
            child: const Text('Open'),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('1'));
      await tester.tap(find.text('0'));
      await tester.tap(find.text('0'));
      await tester.tap(find.text('+'));
      await tester.tap(find.text('5'));
      await tester.tap(find.text('0'));
      await tester.pumpAndSettle();

      await tester.tap(find.text(en.actionGiveCredit));
      await tester.pumpAndSettle();

      expect(output, isNotNull);
      expect(output!.amount, Money.fromPaise(15000));
      expect(output!.target, BillCalculatorTarget.customerCredit);
      expect(output!.breakdown, '100 + 50');
    });
  });

  group('HomePage Command Center interactions & narrow 2x Telugu safety', () {
    testWidgets(
      'renders Needs Attention, 7-day Pulse, filters activity, and copies brief',
      (tester) async {
        String? copiedText;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
              if (call.method == 'Clipboard.setData') {
                copiedText = (call.arguments as Map)['text'] as String?;
              }
              return null;
            });
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null),
        );

        await tester.pumpApp(
          BlocProvider(
            create: (_) =>
                HomeCubit(FakeDashboardRepository(Ok(richSummary()))),
            child: const HomePage(),
          ),
        );
        await tester.pumpAndSettle();

        // Live Drawer status pill + Needs Attention carousel visible.
        expect(find.text(en.homeDrawerTallied), findsOneWidget);
        expect(find.text(en.homeNeedsAttention), findsOneWidget);
        expect(find.text('Lakshmi Devi'), findsOneWidget);
        expect(find.text('Sri Balaji Wholesale'), findsOneWidget);

        // Tap Remind copies WhatsApp reminder.
        await tester.tap(find.text(en.homeActionRemind));
        await tester.pumpAndSettle();
        expect(copiedText, contains('Lakshmi Devi'));
        expect(copiedText, contains('₹2,430.50'));

        // Scroll to Business Pulse & switch mode to Expenses + copy brief.
        await tester.scrollUntilVisible(
          find.text(en.homePulseCopyBrief),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text(en.homePulseCopyBrief));
        await tester.pumpAndSettle();
        expect(copiedText, contains('Sri Lakshmi Kirana'));
        expect(copiedText, contains('₹7,711'));

        await tester.tap(find.text(en.homePulseExpenses).first);
        await tester.pumpAndSettle();

        // Scroll to Recent Activity and filter to Expenses only.
        await tester.scrollUntilVisible(
          find.text(en.homeFilterAll),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text(en.homeFilterExpenses).last);
        await tester.pumpAndSettle();
        expect(find.text('Tea & snacks'), findsOneWidget);
        expect(find.text('Cold drinks & biscuits crate'), findsNothing);
      },
    );

    testWidgets('zero overflow at 2.0x Telugu on 320dp narrow screen', (
      tester,
    ) async {
      await tester.pumpApp(
        BlocProvider(
          create: (_) => HomeCubit(FakeDashboardRepository(Ok(richSummary()))),
          child: const HomePage(),
        ),
        locale: const Locale('te'),
        textScale: 2,
        narrow: true,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
