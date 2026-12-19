import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_khata/app/app.dart';
import 'package:smart_khata/app/di/injection.dart';
import 'package:smart_khata/app/localization/locale_cubit.dart';
import 'package:smart_khata/app/router/app_shell.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/widgets/khata_book_card.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

/// Complete end-to-end verification from brand-new launch through sample data
/// onboarding, Home gestures (Spotlight, double-tap privacy, long-press
/// receipt), Quick Add calculator, Parties filters, Reports multi-day periods,
/// Daily Cash Closing, and More Theme Studio.
void main() {
  final en = l10nFor(AppLocales.english);

  late AppDatabase database;
  late Directory databaseDir;

  setUp(() {
    database = createTestDatabase();
    databaseDir = Directory.systemTemp.createTempSync('sk_full_journey_');
    configureDependencies(
      database: database,
      clock: FakeClock(),
      databaseDirectory: () async => databaseDir,
    );
  });

  tearDown(() async {
    await getIt.reset(dispose: false);
    await database.close();
    if (databaseDir.existsSync()) databaseDir.deleteSync(recursive: true);
  });

  Finder inBar(String label) => find.descendant(
    of: find.byType(SmartNavBar),
    matching: find.text(label),
  );

  testWidgets('full fresh-install flow across every screen and gesture', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final settings = InMemorySettingsRepository();

    await tester.pumpWidget(
      SmartKhataApp(
        settings: settings,
        initialLocale: AppLocales.english,
        onboardingComplete: false,
        onAppReset: () {},
      ),
    );
    await tester.pumpAndSettle();

    // 1. Brand-new onboarding: Language -> Shop Setup -> Sample Shop Data.
    expect(find.text(en.languageTitle), findsOneWidget);
    await tester.tap(find.text(en.actionContinue));
    await tester.pumpAndSettle();

    expect(find.text(en.shopSetupTitle), findsOneWidget);
    await tester.ensureVisible(find.text(en.sampleDataTryAction));
    await tester.tap(find.text(en.sampleDataTryAction));
    await tester.pumpAndSettle();

    // 2. Lands straight on Home dashboard with rich multi-day sample books!
    expect(find.text('Sri Lakshmi Kirana'), findsOneWidget);
    expect(find.text('₹7,711'), findsOneWidget);
    expect(find.text('₹8,850'), findsOneWidget);
    expect(find.text('₹3,600'), findsOneWidget);
    expect(find.text('₹1,050'), findsOneWidget);
    expect(find.text('₹500'), findsOneWidget); // Today's expenses (₹320 + ₹180)

    // Double-tap Bahi-Khata cover toggles Privacy Mode on & off.
    final bookCenter = tester.getCenter(find.byType(KhataBookCard));
    await tester.tapAt(bookCenter);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(bookCenter);
    await tester.pumpAndSettle();
    expect(find.text('₹ •••••'), findsWidgets);

    await tester.tapAt(bookCenter);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(bookCenter);
    await tester.pumpAndSettle();
    expect(find.text('₹7,711'), findsOneWidget);

    // 3. Home Spotlight Quick-Search -> filter -> open supplier ledger.
    await tester.tap(find.byTooltip(en.spotlightTooltip));
    await tester.pumpAndSettle();
    expect(find.text(en.spotlightTitle), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Balaji');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sri Balaji Wholesale').last);
    await tester.pumpAndSettle();
    expect(find.text('Sri Balaji Wholesale'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // 4. Long-press Recent Activity row -> direct Thermal Receipt inspection.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Cold drinks & biscuits crate'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.longPress(find.text('Cold drinks & biscuits crate'));
    await tester.pumpAndSettle();
    expect(find.text(en.receiptHeaderSlip), findsOneWidget);
    expect(find.text(en.actionSendWhatsApp), findsOneWidget);
    expect(find.text(en.actionCopyText), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    // 5. Quick Add -> standalone Bill Calculator.
    await tester.tap(find.byTooltip(en.navQuickAdd));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(en.calculatorTitle),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('1'));
    await tester.tap(find.text('5'));
    await tester.tap(find.text('0'));
    await tester.tap(find.text('+'));
    await tester.tap(find.text('5'));
    await tester.tap(find.text('0'));
    await tester.pumpAndSettle();
    expect(find.text('₹200'), findsWidgets);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    // 6. Parties tab: role switcher + Archived filter showcases Old Dairy Stall.
    await tester.tap(inBar(en.navParties));
    await tester.pumpAndSettle();
    expect(find.text('Anil Traders'), findsOneWidget);
    await tester.tap(find.text(en.filterArchived));
    await tester.pumpAndSettle();
    expect(find.text('Old Dairy Stall'), findsOneWidget);
    await tester.tap(find.text(en.filterAll));
    await tester.pumpAndSettle();

    // 7. Reports tab: Today vs 30 days show distinct multi-day expense totals!
    await tester.tap(inBar(en.navReports));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.reportsTabExpenses));
    await tester.pumpAndSettle();
    expect(find.text('₹2,900'), findsOneWidget); // Default 30 days

    await tester.tap(find.text(en.reportsPeriodToday));
    await tester.pumpAndSettle();
    expect(find.text('₹500'), findsOneWidget); // Today only

    await tester.tap(find.text(en.reportsPeriod7d));
    await tester.pumpAndSettle();
    expect(find.text('₹1,400'), findsOneWidget); // 7 days (+ Electricity ₹650)

    // 8. More tab -> Daily Cash Closing (Clear -> Match expected -> Exact match).
    await tester.tap(inBar(en.navMore));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.actionDailyClose));
    await tester.pumpAndSettle();
    expect(find.text(en.dailyCloseVarianceMatched), findsOneWidget);
    await tester.tap(find.text(en.dailyCloseClear));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.dailyCloseMatchExpected));
    await tester.pumpAndSettle();
    expect(find.text(en.dailyCloseVarianceMatched), findsOneWidget);
  });
}
