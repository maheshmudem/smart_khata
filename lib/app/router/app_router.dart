import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_khata/app/di/injection.dart';
import 'package:smart_khata/app/localization/locale_cubit.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/app/router/app_shell.dart';
import 'package:smart_khata/core/date_time/clock.dart';
import 'package:smart_khata/core/ids/id_generator.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/backup/domain/backup_vault.dart';
import 'package:smart_khata/features/backup/presentation/audit_trail_page.dart';
import 'package:smart_khata/features/backup/presentation/backup_vault_page.dart';
import 'package:smart_khata/features/cash_book/domain/cash_book.dart';
import 'package:smart_khata/features/cash_book/presentation/cash_book_cubit.dart';
import 'package:smart_khata/features/cash_book/presentation/cash_book_page.dart';
import 'package:smart_khata/features/daily_closing/domain/daily_closing.dart';
import 'package:smart_khata/features/daily_closing/presentation/daily_closing_cubit.dart';
import 'package:smart_khata/features/daily_closing/presentation/daily_closing_page.dart';
import 'package:smart_khata/features/dashboard/domain/dashboard.dart';
import 'package:smart_khata/features/dashboard/presentation/home_cubit.dart';
import 'package:smart_khata/features/dashboard/presentation/home_page.dart';
import 'package:smart_khata/features/expenses/domain/expense.dart';
import 'package:smart_khata/features/expenses/presentation/expense_form_bloc.dart';
import 'package:smart_khata/features/expenses/presentation/expense_form_page.dart';
import 'package:smart_khata/features/gallery/widget_gallery_page.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/ledger/presentation/entry_form_bloc.dart';
import 'package:smart_khata/features/ledger/presentation/entry_form_page.dart';
import 'package:smart_khata/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:smart_khata/features/onboarding/presentation/pages/language_selection_page.dart';
import 'package:smart_khata/features/parties/domain/party_repository.dart';
import 'package:smart_khata/features/parties/domain/party_use_cases.dart';
import 'package:smart_khata/features/parties/presentation/bloc/parties_list_cubit.dart';
import 'package:smart_khata/features/parties/presentation/bloc/party_detail_cubit.dart';
import 'package:smart_khata/features/parties/presentation/bloc/party_form_bloc.dart';
import 'package:smart_khata/features/parties/presentation/pages/parties_page.dart';
import 'package:smart_khata/features/parties/presentation/pages/party_detail_page.dart';
import 'package:smart_khata/features/parties/presentation/pages/party_form_page.dart';
import 'package:smart_khata/features/reports/domain/reports.dart';
import 'package:smart_khata/features/reports/presentation/reports_cubit.dart';
import 'package:smart_khata/features/reports/presentation/reports_page.dart';
import 'package:smart_khata/features/settings/domain/data_reset_repository.dart';
import 'package:smart_khata/features/settings/domain/sample_data_seeder.dart';
import 'package:smart_khata/features/settings/presentation/more_cubit.dart';
import 'package:smart_khata/features/settings/presentation/pages/more_page.dart';
import 'package:smart_khata/features/shop/domain/shop_repository.dart';
import 'package:smart_khata/features/shop/domain/shop_use_cases.dart';
import 'package:smart_khata/features/shop/presentation/bloc/shop_form_bloc.dart';
import 'package:smart_khata/features/shop/presentation/pages/setup_complete_page.dart';
import 'package:smart_khata/features/shop/presentation/pages/shop_profile_page.dart';
import 'package:smart_khata/features/shop/presentation/pages/shop_setup_page.dart';

/// Builds the app's router. All routes are declared here, and each route
/// creates the BLoC its screen needs (closed when the route is popped).
GoRouter createAppRouter({
  required OnboardingCubit onboarding,
  required VoidCallback onAppReset,
}) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: _StreamListenable(onboarding.stream),
    redirect: (context, state) => AppRoutes.redirect(
      onboardingComplete: onboarding.state,
      location: state.matchedLocation,
    ),
    routes: [
      GoRoute(
        path: AppRoutes.onboardingLanguage,
        builder: (context, state) => const LanguageSelectionPage(),
      ),
      GoRoute(
        path: AppRoutes.onboardingShop,
        builder: (context, state) => BlocProvider(
          create: (context) => ShopFormBloc.setup(
            shops: getIt<ShopRepository>(),
            setUpShop: getIt<SetUpShop>(),
            localeCode: context.read<LocaleCubit>().state.languageCode,
          )..add(const ShopFormStarted()),
          child: ShopSetupPage(seedSampleData: getIt<SeedSampleShopData>()),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboardingDone,
        builder: (context, state) => const SetupCompletePage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => BlocProvider(
                  create: (_) => HomeCubit(getIt<DashboardRepository>()),
                  child: HomePage(
                    parties: getIt<PartyRepository>(),
                    ledger: getIt<LedgerRepository>(),
                    vault: getIt<BackupVaultRepository>(),
                    newOperationId: getIt<IdGenerator>().newId,
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.parties,
                builder: (context, state) {
                  final role = AppRoutes.roleFrom(state.uri.queryParameters);
                  return BlocProvider(
                    // A link to a specific tab starts a fresh list.
                    key: ValueKey(role),
                    create: (_) => role == null
                        ? PartiesListCubit(getIt<PartyRepository>())
                        : PartiesListCubit(
                            getIt<PartyRepository>(),
                            role: role,
                          ),
                    child: const PartiesPage(),
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.reports,
                builder: (context, state) {
                  final tabCode = state.uri.queryParameters['tab'];
                  final tab = reportsTabFromCode(tabCode);
                  return BlocProvider(
                    key: ValueKey(tabCode),
                    create: (_) => ReportsCubit(
                      getIt<ReportsRepository>(),
                      initialTab: tab,
                    ),
                    child: ReportsPage(vault: getIt<BackupVaultRepository>()),
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.more,
                builder: (context, state) => BlocProvider(
                  create: (_) => MoreCubit(
                    shops: getIt<ShopRepository>(),
                    reset: getIt<DataResetRepository>(),
                    seedSampleData: getIt<SeedSampleShopData>(),
                  ),
                  child: MorePage(onAppReset: onAppReset),
                ),
              ),
            ],
          ),
        ],
      ),
      // Full-screen pages above the shell.
      GoRoute(
        path: AppRoutes.partyNew,
        builder: (context, state) => BlocProvider(
          create: (_) => PartyFormBloc(
            parties: getIt<PartyRepository>(),
            saveParty: getIt<SaveParty>(),
            initialRole: AppRoutes.roleFrom(state.uri.queryParameters),
          ),
          child: PartyFormPage(
            returnPickedParty:
                state.uri.queryParameters[AppRoutes.pickParam] == '1',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.entryPattern,
        builder: (context, state) {
          final type =
              EntryType.fromCode(state.pathParameters['type']) ??
              EntryType.customerCredit;
          final partyId = state.uri.queryParameters['party'];
          final amountPaise = AppRoutes.amountPaiseFrom(
            state.uri.queryParameters,
          );
          final initialNote = AppRoutes.noteFrom(state.uri.queryParameters);
          final initialMethod = AppRoutes.methodFrom(state.uri.queryParameters);
          return BlocProvider(
            create: (_) => EntryFormBloc(
              type: type,
              parties: getIt<PartyRepository>(),
              postEntry: getIt<PostEntry>(),
              clock: getIt<Clock>(),
              // Created once, when the form opens (FR-PAY-006).
              operationId: getIt<IdGenerator>().newId(),
              partyId: partyId,
              initialAmount: amountPaise == null
                  ? null
                  : Money.fromPaise(
                      amountPaise > Money.maxPaise
                          ? Money.maxPaise
                          : amountPaise,
                    ),
              initialNote: initialNote,
              initialMethod: initialMethod,
            )..add(const EntryFormStarted()),
            child: EntryFormPage(ledger: getIt<LedgerRepository>()),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.partyDetailPattern,
        builder: (context, state) => BlocProvider(
          create: (_) => PartyDetailCubit(
            getIt<PartyRepository>(),
            state.pathParameters['id']!,
          ),
          child: PartyDetailPage(
            postOpeningBalance: getIt<PostOpeningBalance>(),
            newOperationId: getIt<IdGenerator>().newId,
            ledger: getIt<LedgerRepository>(),
            shops: getIt<ShopRepository>(),
          ),
        ),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (context, state) => BlocProvider(
              create: (_) => PartyFormBloc(
                parties: getIt<PartyRepository>(),
                saveParty: getIt<SaveParty>(),
                partyId: state.pathParameters['id'],
              )..add(const PartyFormStarted()),
              child: const PartyFormPage(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.shopProfile,
        builder: (context, state) => BlocProvider(
          create: (_) => ShopFormBloc.edit(
            shops: getIt<ShopRepository>(),
            updateShopProfile: getIt<UpdateShopProfile>(),
          )..add(const ShopFormStarted()),
          child: const ShopProfilePage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.expenseNew,
        builder: (context, state) {
          final amountPaise = AppRoutes.amountPaiseFrom(
            state.uri.queryParameters,
          );
          final initialNote = AppRoutes.noteFrom(state.uri.queryParameters);
          return BlocProvider(
            create: (_) => ExpenseFormBloc(
              expenses: getIt<ExpenseRepository>(),
              recordExpense: getIt<RecordExpense>(),
              createCategory: getIt<CreateExpenseCategory>(),
              operationId: getIt<IdGenerator>().newId(),
              initialAmount: amountPaise == null
                  ? null
                  : Money.fromPaise(
                      amountPaise > Money.maxPaise
                          ? Money.maxPaise
                          : amountPaise,
                    ),
              initialNote: initialNote,
            )..add(const ExpenseFormStarted()),
            child: ExpenseFormPage(ledger: getIt<LedgerRepository>()),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.cashBook,
        builder: (context, state) => BlocProvider(
          create: (_) => CashBookCubit(getIt<CashBookRepository>()),
          child: CashBookPage(
            ledger: getIt<LedgerRepository>(),
            reverseTransaction: getIt<ReverseTransaction>(),
            postAdjustment: getIt<PostCashAdjustment>(),
            newOperationId: getIt<IdGenerator>().newId,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.dailyClose,
        builder: (context, state) => BlocProvider(
          create: (_) => DailyClosingCubit(
            repository: getIt<DailyClosingRepository>(),
            saveClosing: getIt<SaveDailyClosing>(),
          ),
          child: DailyClosingPage(
            postAdjustment: getIt<PostCashAdjustment>(),
            newOperationId: getIt<IdGenerator>().newId,
            shops: getIt<ShopRepository>(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.backupVault,
        builder: (context, state) => BackupVaultPage(
          vault: getIt<BackupVaultRepository>(),
          onAppRestored: onAppReset,
        ),
      ),
      GoRoute(
        path: AppRoutes.auditTrail,
        builder: (context, state) => AuditTrailPage(
          vault: getIt<BackupVaultRepository>(),
        ),
      ),
      if (kDebugMode)
        GoRoute(
          path: AppRoutes.gallery,
          builder: (context, state) => const WidgetGalleryPage(),
        ),
    ],
  );
}

/// Lets the router re-run its redirect whenever a cubit emits.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
