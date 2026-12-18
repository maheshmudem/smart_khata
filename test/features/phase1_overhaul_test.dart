import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_khata/app/localization/locale_cubit.dart';
import 'package:smart_khata/app/theme/theme_cubit.dart';
import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/widgets/payment_mode_selector.dart';
import 'package:smart_khata/core/widgets/quick_amount_bar.dart';
import 'package:smart_khata/core/widgets/swipe_action_tile.dart';
import 'package:smart_khata/features/dashboard/domain/dashboard.dart';
import 'package:smart_khata/features/dashboard/presentation/home_cubit.dart';
import 'package:smart_khata/features/dashboard/presentation/home_page.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/parties/domain/party.dart';
import 'package:smart_khata/features/parties/presentation/bloc/parties_list_cubit.dart';

import '../helpers/fake_repositories.dart';
import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  final en = l10nFor(AppLocales.english);

  group('ThemeCubit', () {
    test('resolves persisted codes and saves changes', () async {
      expect(AppThemeModes.resolve(null), ThemeMode.system);
      expect(AppThemeModes.resolve('light'), ThemeMode.light);
      expect(AppThemeModes.resolve('dark'), ThemeMode.dark);

      final settings = InMemorySettingsRepository();
      final cubit = ThemeCubit(settings: settings);
      expect(cubit.state, ThemeMode.system);

      await cubit.setThemeMode(ThemeMode.dark);
      expect(cubit.state, ThemeMode.dark);
      expect(settings.themeModeCode, 'dark');

      await cubit.setThemeMode(ThemeMode.light);
      expect(cubit.state, ThemeMode.light);
      expect(settings.themeModeCode, 'light');
      await cubit.close();
    });
  });

  group('HomePage Recent Activity regression', () {
    testWidgets(
      'customer payment renders as Payment received, never Customer advance',
      (tester) async {
        final summary = DashboardSummary(
          shopName: 'Sri Lakshmi Kirana',
          today: BusinessDate(2026, 11, 15),
          customers: RoleTotals(
            owed: Money.fromPaise(225000),
            advance: Money.zero,
            accountsWithDues: 1,
            accounts: 1,
          ),
          suppliers: RoleTotals.empty,
          todayCredit: Money.zero,
          todayCollections: Money.fromPaise(200000),
          todayExpenses: Money.zero,
          cashBalance: Money.fromPaise(150000),
          recent: [
            ActivityItem(
              partyId: 'p-anil',
              partyName: 'Anil Traders',
              role: PartyRole.customer,
              type: TransactionType.customerPayment,
              signedAmount: Money.fromPaise(-200000),
              effectiveAt: DateTime.utc(2026, 11, 15, 7),
            ),
          ],
        );

        await tester.pumpApp(
          BlocProvider(
            create: (_) => HomeCubit(FakeDashboardRepository(Ok(summary))),
            child: const HomePage(),
          ),
        );

        expect(find.text('₹1,500'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Anil Traders'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(en.txnCustomerPayment), findsOneWidget);
        expect(find.text('−₹2,000'), findsOneWidget);
        expect(find.text(en.balanceCustomerAdvance), findsNothing);
      },
    );
  });

  group('QuickAmountBar', () {
    testWidgets('emits exact full due and incremental Money amounts', (
      tester,
    ) async {
      Money? added;
      Money? exact;
      await tester.pumpApp(
        QuickAmountBar(
          fullDue: Money.fromPaise(180000),
          fullDueLabel: en.quickFullDue,
          onSetExact: (m) => exact = m,
          onAdd: (m) => added = m,
        ),
      );

      await tester.tap(find.text('${en.quickFullDue} ₹1,800'));
      expect(exact, Money.fromPaise(180000));

      await tester.tap(find.text('+₹500'));
      expect(added, Money.fromPaise(50000));
    });
  });

  group('PaymentModeSelector', () {
    testWidgets('selects Cash, UPI, and Bank transfer cleanly', (tester) async {
      var selected = PaymentMethod.cash;
      await tester.pumpApp(
        StatefulBuilder(
          builder: (context, setState) => PaymentModeSelector(
            methods: offeredPaymentMethods,
            selected: selected,
            onSelected: (m) => setState(() => selected = m),
          ),
        ),
      );

      await tester.tap(find.text(en.methodUpi));
      await tester.pumpAndSettle();
      expect(selected, PaymentMethod.upi);

      await tester.tap(find.text(en.methodBankTransfer));
      await tester.pumpAndSettle();
      expect(selected, PaymentMethod.bankTransfer);
    });
  });

  group('SwipeActionTile', () {
    testWidgets('triggers non-destructive swipe callback and stays mounted', (
      tester,
    ) async {
      var rightTriggered = false;
      await tester.pumpApp(
        SwipeActionTile(
          dismissKey: const ValueKey('row-1'),
          startToEnd: SwipeAction(
            label: 'Pay',
            icon: Icons.check,
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            onTriggered: () => rightTriggered = true,
          ),
          child: const SizedBox(
            width: 320,
            height: 60,
            child: Center(child: Text('Anil Traders')),
          ),
        ),
      );

      await tester.drag(find.text('Anil Traders'), const Offset(250, 0));
      await tester.pumpAndSettle();
      expect(rightTriggered, isTrue);
      expect(find.text('Anil Traders'), findsOneWidget);
    });
  });

  group('PartiesListCubit sortBy', () {
    test('updates query sort order and re-queries repository', () async {
      final repo = FakePartyRepository(items: fixtureCustomers);
      final cubit = PartiesListCubit(repo);
      await Future<void>.delayed(Duration.zero);

      cubit.sortBy(PartyListSort.highestDue);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.query.sort, PartyListSort.highestDue);
      expect(repo.queries.last.sort, PartyListSort.highestDue);
      await cubit.close();
    });
  });
}
