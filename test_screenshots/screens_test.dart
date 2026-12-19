// Renders the real app, with real fonts and icons, to PNG files so the
// design can be reviewed without a phone. Not part of `flutter test`.
//
//   flutter test test_screenshots --update-goldens
//
// Output: test_screenshots/out/*.png (git-ignored). Fixture data only.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_khata/app/app.dart';
import 'package:smart_khata/app/di/injection.dart';
import 'package:smart_khata/app/localization/locale_cubit.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/theme/app_bg_theme.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/settings/domain/sample_data_seeder.dart';

import '../test/helpers/fakes.dart';
import '../test/helpers/test_database.dart';

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      loader.addFont(
        File(path).readAsBytes().then((b) => ByteData.view(b.buffer)),
      );
    }
    await loader.load();
  }

  const fonts = 'assets/fonts';
  await load('PlusJakartaSans', [
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'])
      '$fonts/PlusJakartaSans-$w.ttf',
  ]);
  await load('NotoSans', [
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold'])
      '$fonts/NotoSans-$w.ttf',
  ]);
  await load('NotoSansTelugu', [
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold'])
      '$fonts/NotoSansTelugu-$w.ttf',
  ]);
  final lucide = FontLoader('packages/lucide_icons_flutter/Lucide')
    ..addFont(
      rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
    );
  await lucide.load();
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? 'D:/flutter';
  await load('MaterialIcons', [
    '$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
  ]);
}

void main() {
  setUpAll(_loadFonts);

  late AppDatabase database;

  setUp(() {
    database = createTestDatabase();
    configureDependencies(database: database, clock: FakeClock());
  });

  tearDown(() async {
    await getIt.reset(dispose: false);
    await database.close();
  });

  Future<void> seed() async {
    await getIt<SeedSampleShopData>()();
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    required bool onboarded,
    Locale locale = AppLocales.english,
    Brightness brightness = Brightness.light,
    UiStyle uiStyle = UiStyle.glass,
    AppBgTheme bgTheme = AppBgTheme.studio,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    if (onboarded) await tester.runAsync(seed);
    await tester.pumpWidget(
      SmartKhataApp(
        settings: InMemorySettingsRepository(
          onboardingComplete: onboarded,
          uiStyleCode: AppUiStyles.codeOf(uiStyle),
          bgThemeCode: AppBgThemes.codeOf(bgTheme),
        ),
        initialLocale: locale,
        onboardingComplete: onboarded,
        initialUiStyle: uiStyle,
        initialBgTheme: bgTheme,
        onAppReset: () {},
      ),
    );
    await settle(tester);
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await settle(tester);
    await expectLater(
      find.byType(MaterialApp).first,
      matchesGoldenFile('out/$name.png'),
    );
  }

  /// A screenshot test with real soft shadows, as on a phone. Tests draw
  /// shadows solid by default and require that default back at the end.
  void shotTest(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        debugDisableShadows = false;
        try {
          await body(tester);
        } finally {
          debugDisableShadows = true;
        }
      });

  GoRouter router(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(Navigator).first));

  shotTest('onboarding', (tester) async {
    await pumpApp(tester, onboarded: false);
    await shot(tester, '01_language');
    await tester.tap(find.byType(FilledButton));
    await shot(tester, '02_shop_setup');
  });

  shotTest('home and tabs (Liquid Glass)', (tester) async {
    await pumpApp(tester, onboarded: true);
    await shot(tester, '03_home');
    await tester.tap(find.byTooltip('Search parties'));
    await shot(tester, '28_spotlight_search');
    router(tester).pop();
    await settle(tester);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
    await shot(tester, '04_home_scrolled');

    await tester.tap(find.text('Parties'));
    await shot(tester, '05_parties');
    await tester.tap(find.text('Suppliers'));
    await shot(tester, '06_parties_suppliers');

    await tester.tap(find.text('More'));
    await shot(tester, '07_more');

    // Shop Profile live preview screen from More hero card.
    await tester.tap(find.text('Edit'));
    await shot(tester, '26_shop_profile');
    router(tester).pop();
    await settle(tester);

    await tester.tap(find.byTooltip('Add'));
    await shot(tester, '08_quick_add');
  });

  shotTest('home (Normal style comparison)', (tester) async {
    await pumpApp(tester, onboarded: true, uiStyle: UiStyle.normal);
    await shot(tester, '23_home_normal');
  });

  shotTest('home (Sunset Silk Liquid Glass preset)', (tester) async {
    await pumpApp(
      tester,
      onboarded: true,
      bgTheme: AppBgTheme.sunset,
    );
    await shot(tester, '25_home_sunset_glass');
  });

  shotTest('home (Plain Liquid Glass preset)', (tester) async {
    await pumpApp(
      tester,
      onboarded: true,
      bgTheme: AppBgTheme.plain,
    );
    await shot(tester, '27_home_plain_glass');
  });

  shotTest('party pages', (tester) async {
    await pumpApp(tester, onboarded: true);
    final id = (await tester.runAsync(
      () async => database
          .customSelect(
            "SELECT id FROM parties WHERE display_name = 'Anil Traders'",
          )
          .getSingle(),
    ))!.read<String>('id');
    unawaited(router(tester).push('/party/$id'));
    await shot(tester, '09_party_detail');
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -900));
    await shot(tester, '09b_party_ledger');
    unawaited(router(tester).push('/new-party?role=customer'));
    await shot(tester, '10_party_form');
  });

  shotTest('entry forms', (tester) async {
    await pumpApp(tester, onboarded: true);
    unawaited(router(tester).push(AppRoutes.entry(EntryType.customerCredit)));
    await shot(tester, '13_credit_pick_party');
    await tester.tap(find.text('Lakshmi Devi'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, '1500');
    await shot(tester, '14_payment_like_review');

    final id = (await tester.runAsync(
      () async => database
          .customSelect(
            "SELECT id FROM parties WHERE display_name = 'Ravi Kumar'",
          )
          .getSingle(),
    ))!.read<String>('id');
    unawaited(
      router(
        tester,
      ).push(AppRoutes.entry(EntryType.customerPayment, partyId: id)),
    );
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, '2000');
    await shot(tester, '15_payment_advance');
  });

  shotTest('home dark (Liquid Glass)', (tester) async {
    await pumpApp(tester, onboarded: true, brightness: Brightness.dark);
    await shot(tester, '11_home_dark');
  });

  shotTest('home Telugu (Liquid Glass)', (tester) async {
    await pumpApp(tester, onboarded: true, locale: AppLocales.telugu);
    await shot(tester, '12_home_telugu');
  });

  shotTest('enterprise books, closing, reports, and detail sheet', (
    tester,
  ) async {
    await pumpApp(tester, onboarded: true);

    // Reports tab: Overview, Aging & Expenses.
    await tester.tap(find.text('Reports'));
    await shot(tester, '19_reports_overview');
    await tester.tap(find.text('Aging'));
    await shot(tester, '20_reports_aging');
    await tester.tap(find.text('Expenses').first);
    await shot(tester, '24_reports_expenses');

    // Cash Book.
    unawaited(router(tester).push(AppRoutes.cashBook));
    await shot(tester, '16_cash_book');
    router(tester).pop();
    await settle(tester);

    // Expense Form + Counter Bill Calculator sheet.
    unawaited(router(tester).push(AppRoutes.expenseNew));
    await shot(tester, '17_expense_form');
    await tester.tap(find.byTooltip('Open bill calculator'));
    await settle(tester);
    for (final key in ['1', '2', '0', '+', '4', '5', '×', '2']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }
    await shot(tester, '22_bill_calculator');
    router(tester).pop();
    await settle(tester);
    router(tester).pop();
    await settle(tester);

    // Daily Cash Closing.
    unawaited(router(tester).push(AppRoutes.dailyClose));
    await shot(tester, '18_daily_closing');
    router(tester).pop();
    await settle(tester);

    // Transaction Detail & Reversal sheet from Anil Traders' ledger.
    final id = (await tester.runAsync(
      () async => database
          .customSelect(
            "SELECT id FROM parties WHERE display_name = 'Anil Traders'",
          )
          .getSingle(),
    ))!.read<String>('id');
    unawaited(router(tester).push('/party/$id'));
    await settle(tester);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -600));
    await settle(tester);
    await tester.tap(find.text('Sunflower oil & spices'));
    await shot(tester, '21_txn_detail_sheet');
  });
}

/// Lets real database futures finish, then settles animations.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
  await tester.pumpAndSettle();
}
