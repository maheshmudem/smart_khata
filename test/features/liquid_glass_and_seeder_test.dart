import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_khata/app/di/injection.dart';
import 'package:smart_khata/app/localization/locale_cubit.dart';
import 'package:smart_khata/app/router/app_shell.dart';
import 'package:smart_khata/app/theme/bg_theme_cubit.dart';
import 'package:smart_khata/app/theme/theme_cubit.dart';
import 'package:smart_khata/app/theme/ui_style_cubit.dart';
import 'package:smart_khata/core/database/app_database.dart' show AppDatabase;
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/theme/app_bg_theme.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/app_text_fields.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/features/cash_book/domain/cash_book.dart';
import 'package:smart_khata/features/daily_closing/domain/daily_closing.dart';
import 'package:smart_khata/features/daily_closing/presentation/daily_closing_cubit.dart';
import 'package:smart_khata/features/daily_closing/presentation/daily_closing_page.dart';
import 'package:smart_khata/features/dashboard/domain/dashboard.dart';
import 'package:smart_khata/features/dashboard/presentation/widgets/party_spotlight_sheet.dart';
import 'package:smart_khata/features/expenses/domain/expense.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/ledger/presentation/entry_form_bloc.dart';
import 'package:smart_khata/features/ledger/presentation/entry_form_page.dart';
import 'package:smart_khata/features/parties/domain/party.dart';
import 'package:smart_khata/features/reports/domain/reports.dart';
import 'package:smart_khata/features/reports/presentation/reports_cubit.dart';
import 'package:smart_khata/features/reports/presentation/reports_page.dart';
import 'package:smart_khata/features/settings/data/drift_settings_repository.dart';
import 'package:smart_khata/features/settings/domain/sample_data_seeder.dart';
import 'package:smart_khata/features/settings/presentation/more_cubit.dart';
import 'package:smart_khata/features/settings/presentation/pages/more_page.dart';
import 'package:smart_khata/features/shop/domain/shop.dart';
import 'package:smart_khata/features/shop/domain/shop_repository.dart';
import 'package:smart_khata/features/shop/domain/shop_use_cases.dart';
import 'package:smart_khata/features/shop/presentation/bloc/shop_form_bloc.dart';
import 'package:smart_khata/features/shop/presentation/pages/shop_setup_page.dart';
import 'package:smart_khata/l10n/generated/app_localizations.dart';

import '../helpers/fake_repositories.dart';
import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

void main() {
  group('UiStyleCubit & DriftSettingsRepository persistence', () {
    test('defaults to Liquid Glass and persists switching to Normal', () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repo = DriftSettingsRepository(
        dao: db.settingsDao,
        clock: FakeClock(),
        logger: RecordingLogger(),
      );

      expect(
        AppUiStyles.resolve((await repo.readUiStyleCode()).valueOrNull),
        UiStyle.glass,
      );

      final cubit = UiStyleCubit(settings: repo);
      addTearDown(cubit.close);
      expect(cubit.state, UiStyle.glass);

      await cubit.setUiStyle(UiStyle.normal);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state, UiStyle.normal);
      expect((await repo.readUiStyleCode()).valueOrNull, AppUiStyles.normal);

      await cubit.setUiStyle(UiStyle.glass);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state, UiStyle.glass);
      expect((await repo.readUiStyleCode()).valueOrNull, AppUiStyles.glass);
    });

    test('BgThemeCubit defaults to Studio Silk and persists presets', () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repo = DriftSettingsRepository(
        dao: db.settingsDao,
        clock: FakeClock(),
        logger: RecordingLogger(),
      );

      expect(
        AppBgThemes.resolve((await repo.readBgThemeCode()).valueOrNull),
        AppBgTheme.studio,
      );

      final cubit = BgThemeCubit(settings: repo);
      addTearDown(cubit.close);
      expect(cubit.state, AppBgTheme.studio);

      for (final preset in [
        AppBgTheme.plain,
        AppBgTheme.ocean,
        AppBgTheme.emerald,
        AppBgTheme.sunset,
        AppBgTheme.iris,
        AppBgTheme.titanium,
        AppBgTheme.studio,
      ]) {
        await cubit.setBgTheme(preset);
        await Future<void>.delayed(Duration.zero);
        expect(cubit.state, preset);
        expect(
          (await repo.readBgThemeCode()).valueOrNull,
          AppBgThemes.codeOf(preset),
        );
      }
    });
  });

  group('SeedSampleShopData integration', () {
    late AppDatabase db;

    setUp(() {
      db = createTestDatabase();
      configureDependencies(database: db, clock: FakeClock());
    });

    tearDown(() async {
      await getIt.reset(dispose: false);
      await db.close();
    });

    test(
      'populates rich Kirana shop data while respecting every V1 invariant',
      () async {
        final seeder = getIt<SeedSampleShopData>();
        final result = await seeder();
        expect(result, isA<Ok<void>>());

        final shop = (await getIt<ShopRepository>().getShop()).valueOrNull;
        expect(shop, isNotNull);
        expect(shop!.name, 'Sri Lakshmi Kirana');

        // Dashboard shows separate customer & supplier totals, positive cash
        // & bank balances, and live overdue bills.
        final summary =
            (await getIt<DashboardRepository>().watchSummary().first)
                .valueOrNull!;
        expect(summary.customers.owed.isPositive, isTrue);
        expect(summary.customers.advance, Money.fromPaise(20000));
        expect(summary.suppliers.owed.isPositive, isTrue);
        expect(summary.cashBalance, Money.fromPaise(360000));
        expect(summary.bankBalance, Money.fromPaise(105000));
        expect(summary.overdueCount, greaterThanOrEqualTo(4));
        expect(summary.overdueTotal.isPositive, isTrue);
        expect(summary.supplierOverdueCount, 1);
        expect(summary.alerts.length, greaterThanOrEqualTo(4));
        expect(summary.weeklyPulse, hasLength(7));
        expect(summary.todayClosing.state, TodayClosingState.tallied);
        // Today's staggered expenses: Transport ₹320 + Tea & snacks ₹180 = ₹500.
        expect(summary.todayExpenses, Money.fromPaise(50000));
        expect(summary.todayCredit, Money.fromPaise(120000));
        expect(summary.todayCollections, Money.fromPaise(60000));
        expect(summary.recent.first.transactionId, isNotEmpty);

        // Reports show distinct totals across Today, 7 days, 30 days, and All!
        final reportsToday =
            (await getIt<ReportsRepository>()
                    .watchReports(ReportPeriod.today)
                    .first)
                .valueOrNull!;
        final reports7d =
            (await getIt<ReportsRepository>()
                    .watchReports(ReportPeriod.last7Days)
                    .first)
                .valueOrNull!;
        final reports30d =
            (await getIt<ReportsRepository>()
                    .watchReports(ReportPeriod.last30Days)
                    .first)
                .valueOrNull!;
        final reports =
            (await getIt<ReportsRepository>()
                    .watchReports(ReportPeriod.all)
                    .first)
                .valueOrNull!;
        expect(reportsToday.totalExpenses, Money.fromPaise(50000));
        expect(reports7d.totalExpenses, Money.fromPaise(140000));
        expect(reports30d.totalExpenses, Money.fromPaise(290000));
        expect(reports.creditGiven > reports30d.creditGiven, isTrue);
        expect(reports30d.creditGiven > reports7d.creditGiven, isTrue);
        expect(reports7d.creditGiven > reportsToday.creditGiven, isTrue);
        expect(
          reports.customerAging.every((bucket) => bucket.chargeCount > 0),
          isTrue,
        );
        expect(reports.customerDues, isNotEmpty);
        expect(reports.customerAdvances, isNotEmpty);
        expect(reports.supplierDues, isNotEmpty);
        expect(reports.supplierAdvances, isNotEmpty);
        expect(reports.expenseCategories.length, 5);

        // Cash Book matches derived Cash & Bank balances.
        final cashSnap =
            (await getIt<CashBookRepository>()
                    .watchCashBook(period: CashBookPeriod.all)
                    .first)
                .valueOrNull!;
        final cashAcct = cashSnap.accounts.firstWhere(
          (a) => a.accountType == MoneyAccountType.cash,
        );
        expect(cashAcct.balance, Money.fromPaise(360000));

        // Daily closing tallied cleanly (variance ₹0) & Invariant 12 holds.
        final closing =
            (await getIt<DailyClosingRepository>().watchOverview().first)
                .valueOrNull!;
        expect(closing.latestToday, isNotNull);
        expect(closing.latestToday!.variance, Money.zero);
        expect(closing.expectedCash, Money.fromPaise(360000));

        // Re-running into an existing shop succeeds safely using new op IDs.
        final second = await seeder();
        expect(second, isA<Ok<void>>());
      },
    );
  });

  group('Liquid Glass widgets, category icons & More switcher', () {
    test('every default expense category maps to a distinct icon', () {
      final icons = {
        for (final name in defaultExpenseCategories)
          AppIcons.forExpenseCategory(name),
      };
      expect(icons.length, defaultExpenseCategories.length);
    });

    testWidgets(
      'MorePage switches visual style, appearance mode, and background live',
      (tester) async {
        final settings = InMemorySettingsRepository();
        final uiStyleCubit = UiStyleCubit(settings: settings);
        final themeCubit = ThemeCubit(settings: settings);
        final bgThemeCubit = BgThemeCubit(settings: settings);
        addTearDown(uiStyleCubit.close);
        addTearDown(themeCubit.close);
        addTearDown(bgThemeCubit.close);

        const shop = Shop(
          id: 's-1',
          profile: ShopProfile(
            name: 'Test Kirana',
            ownerName: 'Ramesh Rao',
            phone: '9876543210',
            locality: 'Madhapur',
          ),
          timeZone: 'Asia/Kolkata',
        );

        await tester.pumpApp(
          MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => LocaleCubit(
                  settings: settings,
                  initialLocale: AppLocales.english,
                ),
              ),
              BlocProvider.value(value: themeCubit),
              BlocProvider.value(value: uiStyleCubit),
              BlocProvider.value(value: bgThemeCubit),
              BlocProvider(
                create: (_) => MoreCubit(
                  shops: FakeShopRepository(shop: shop),
                  reset: FakeDataResetRepository(),
                ),
              ),
            ],
            child: MorePage(onAppReset: () {}),
          ),
        );

        expect(find.text('Test Kirana'), findsOneWidget);
        expect(find.text('Visual style'), findsOneWidget);
        expect(find.text('Normal'), findsOneWidget);
        expect(find.text('Liquid Glass'), findsOneWidget);
        expect(uiStyleCubit.state, UiStyle.glass);

        await tester.tap(find.text('Normal'));
        await tester.pumpAndSettle();
        expect(uiStyleCubit.state, UiStyle.normal);

        await tester.tap(find.text('Liquid Glass'));
        await tester.pumpAndSettle();
        expect(uiStyleCubit.state, UiStyle.glass);

        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();
        expect(themeCubit.state, ThemeMode.dark);

        await tester.ensureVisible(find.text('Plain'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Plain'));
        await tester.pumpAndSettle();
        expect(bgThemeCubit.state, AppBgTheme.plain);

        await tester.ensureVisible(find.text('Sunset'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sunset'));
        await tester.pumpAndSettle();
        expect(bgThemeCubit.state, AppBgTheme.sunset);
      },
    );

    testWidgets('SmartNavBar switches tabs and triggers detached Quick Add', (
      tester,
    ) async {
      var tab = 0;
      var quickAdds = 0;

      for (final theme in [AppTheme.lightGlass, AppTheme.light]) {
        tab = 0;
        quickAdds = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: StatefulBuilder(
              builder: (context, setState) => Scaffold(
                body: const SizedBox.expand(),
                bottomNavigationBar: SmartNavBar(
                  selectedIndex: tab,
                  onSelectTab: (i) => setState(() => tab = i),
                  onQuickAdd: () => quickAdds++,
                  quickAddLabel: 'Add',
                  items: const [
                    SmartNavItem(icon: AppIcons.home, label: 'Home'),
                    SmartNavItem(icon: AppIcons.parties, label: 'Parties'),
                    SmartNavItem(icon: AppIcons.reports, label: 'Reports'),
                    SmartNavItem(icon: AppIcons.more, label: 'More'),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Reports'));
        await tester.pumpAndSettle();
        expect(tab, 2);

        await tester.tap(find.byTooltip('Add'));
        await tester.pumpAndSettle();
        expect(quickAdds, 1);
      }
    });

    testWidgets('HeroAmountStage & GlassSurface render in Liquid Glass mode', (
      tester,
    ) async {
      Money? entered;
      var calcTapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightGlass,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocales.supported,
          home: AppScaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: HeroAmountStage(
                label: 'Amount',
                onChanged: (m) => entered = m,
                onCalculatorTap: () => calcTapped = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), '450.50');
      await tester.pump();
      expect(entered, Money.fromPaise(45050));

      await tester.tap(find.text('Bill calculator'));
      await tester.pump();
      expect(calcTapped, isTrue);
    });

    testWidgets('ShopSetupPage shows sample shop button when seeder provided', (
      tester,
    ) async {
      final db = createTestDatabase();
      addTearDown(db.close);
      configureDependencies(database: db, clock: FakeClock());
      addTearDown(() => getIt.reset(dispose: false));

      final shops = getIt<ShopRepository>();
      await tester.pumpApp(
        BlocProvider(
          create: (_) => ShopFormBloc.setup(
            shops: shops,
            setUpShop: SetUpShop(shops),
            localeCode: 'en',
          )..add(const ShopFormStarted()),
          child: ShopSetupPage(seedSampleData: getIt<SeedSampleShopData>()),
        ),
      );

      expect(find.text('Try with sample shop data'), findsOneWidget);
    });

    test('reportsTabFromCode maps deep-link query params accurately', () {
      expect(reportsTabFromCode('aging'), ReportsTab.aging);
      expect(reportsTabFromCode('expenses'), ReportsTab.expenses);
      expect(reportsTabFromCode('outstanding'), ReportsTab.outstanding);
      expect(reportsTabFromCode('overview'), ReportsTab.overview);
      expect(reportsTabFromCode(null), ReportsTab.overview);
    });

    testWidgets(
      'Spotlight searches customers & suppliers separately and filters live',
      (tester) async {
        final parties = FakePartyRepository(
          items: [
            PartyListItem(
              partyId: 'p-anil',
              accountId: 'a-anil-c',
              name: 'Anil Traders',
              role: PartyRole.customer,
              balance: Money.fromPaise(223050),
              phone: '9000000007',
              isArchived: false,
            ),
            PartyListItem(
              partyId: 'p-anil',
              accountId: 'a-anil-s',
              name: 'Anil Traders',
              role: PartyRole.supplier,
              balance: Money.fromPaise(560000),
              phone: '9000000007',
              isArchived: false,
            ),
            PartyListItem(
              partyId: 'p-balaji',
              accountId: 'a-balaji-s',
              name: 'Sri Balaji Wholesale',
              role: PartyRole.supplier,
              balance: Money.fromPaise(325000),
              phone: '9123456780',
              isArchived: false,
            ),
          ],
        );

        await tester.pumpApp(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () =>
                      showPartySpotlightSheet(context, parties: parties),
                  child: const Text('Open Spotlight'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Spotlight'));
        await tester.pumpAndSettle();

        expect(find.text('Quick search'), findsOneWidget);
        // Dual-role Anil Traders appears once as Customer and once as Supplier.
        expect(find.text('Anil Traders'), findsNWidgets(2));
        expect(find.text('Sri Balaji Wholesale'), findsOneWidget);

        await tester.enterText(find.byType(TextField).first, 'Balaji');
        await tester.pumpAndSettle();
        expect(find.text('Sri Balaji Wholesale'), findsOneWidget);
        expect(find.text('Anil Traders'), findsNothing);
      },
    );

    testWidgets(
      'DailyClosingPage Match expected & Copy cash slip work cleanly',
      (tester) async {
        String? copied;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
              if (call.method == 'Clipboard.setData') {
                copied = (call.arguments as Map)['text'] as String?;
              }
              return null;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        final repo = FakeDailyClosingRepository(
          DailyClosingOverview(
            today: dailyClosingFixture().today,
            cashAccountId: 'cash-1',
            cashAccountName: 'Cash',
            expectedCash: Money.fromPaise(360000),
            history: const [],
          ),
        );
        await tester.pumpApp(
          BlocProvider(
            create: (_) => DailyClosingCubit(
              repository: repo,
              saveClosing: SaveDailyClosing(repo),
            ),
            child: DailyClosingPage(
              postAdjustment: PostCashAdjustment(FakeCashBookRepository()),
              newOperationId: () => 'op-1',
            ),
          ),
        );

        await tester.tap(find.text('Match expected'));
        await tester.pumpAndSettle();
        expect(find.text('Exact match'), findsOneWidget);

        await tester.tap(find.byTooltip('Copy cash slip'));
        await tester.pumpAndSettle();
        expect(copied, contains('₹3,600'));
        expect(copied, contains('₹500 × 7'));
      },
    );

    testWidgets(
      'ReportsPage Copy report copies clean summary with zero forbidden terms',
      (tester) async {
        String? copied;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
              if (call.method == 'Clipboard.setData') {
                copied = (call.arguments as Map)['text'] as String?;
              }
              return null;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        await tester.pumpApp(
          BlocProvider(
            create: (_) => ReportsCubit(FakeReportsRepository()),
            child: const ReportsPage(),
          ),
        );

        await tester.tap(find.byTooltip('Copy report'));
        await tester.pumpAndSettle();
        expect(copied, isNotNull);
        expect(copied, contains('Credit given'));
        expect(
          RegExp(r'\b(Profit|Net worth|GST-compliant)\b').hasMatch(copied!),
          isFalse,
        );
      },
    );

    testWidgets('EntryFormPage quick-note chips populate note cleanly', (
      tester,
    ) async {
      final parties = FakePartyRepository(details: ravi);
      final ledger = FakeLedgerRepository();

      await tester.pumpApp(
        BlocProvider(
          create: (_) => EntryFormBloc(
            type: EntryType.customerCredit,
            partyId: ravi.id,
            parties: parties,
            postEntry: PostEntry(ledger),
            clock: FakeClock(),
            operationId: 'op-note-1',
          )..add(const EntryFormStarted()),
          child: const EntryFormPage(),
        ),
      );

      await tester.ensureVisible(find.text('Rice & dal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rice & dal'));
      await tester.pumpAndSettle();
      expect(find.text('Rice & dal'), findsNWidgets(2));
    });
  });
}
