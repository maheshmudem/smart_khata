import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_khata/app/di/injection.dart';
import 'package:smart_khata/app/localization/locale_cubit.dart';
import 'package:smart_khata/app/theme/theme_cubit.dart';
import 'package:smart_khata/app/theme/ui_style_cubit.dart';
import 'package:smart_khata/core/database/app_database.dart' show AppDatabase;
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/app_text_fields.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/features/cash_book/domain/cash_book.dart';
import 'package:smart_khata/features/daily_closing/domain/daily_closing.dart';
import 'package:smart_khata/features/dashboard/domain/dashboard.dart';
import 'package:smart_khata/features/expenses/domain/expense.dart';
import 'package:smart_khata/features/reports/domain/reports.dart';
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
        expect(summary.bankBalance, Money.fromPaise(85000));
        expect(summary.overdueCount, greaterThanOrEqualTo(4));
        expect(summary.overdueTotal.isPositive, isTrue);
        expect(summary.todayExpenses, Money.fromPaise(265000));

        // Reports show all 4 aging buckets populated & 4 expense categories.
        final reports =
            (await getIt<ReportsRepository>()
                    .watchReports(ReportPeriod.all)
                    .first)
                .valueOrNull!;
        expect(
          reports.customerAging.every((bucket) => bucket.chargeCount > 0),
          isTrue,
        );
        expect(reports.expenseCategories.length, 4);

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

    testWidgets('MorePage switches between Liquid Glass and Normal live', (
      tester,
    ) async {
      final settings = InMemorySettingsRepository();
      final uiStyleCubit = UiStyleCubit(settings: settings);
      final themeCubit = ThemeCubit(settings: settings);
      addTearDown(uiStyleCubit.close);
      addTearDown(themeCubit.close);

      const shop = Shop(
        id: 's-1',
        profile: ShopProfile(name: 'Test Kirana', phone: '9876543210'),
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
  });
}
