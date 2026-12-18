# Smart Khata: codebase guide

A single page that explains how the code is put together, how data flows, and where each function lives. Read this first, then go to the detailed docs it links to.

> Snapshot taken on 2026-12-05 at commit `24b4603`. Line numbers may drift as the code changes. Use `trail` (see [Finding code with trail](#14-finding-code-with-trail)) to get current locations. If anything here disagrees with [CLAUDE.md](../CLAUDE.md), CLAUDE.md wins.

---

## 1. What the app is

Smart Khata is an **offline Android app that replaces the paper khata book** in a kirana or general store.

| Item | Value |
|---|---|
| Users | One shop, one owner, one phone. No login, no server, no network. |
| Languages | English and Telugu (`lib/l10n/app_en.arb`, `app_te.arb`) |
| Stack | Flutter 3.44, Dart 3.12, BLoC, Drift (SQLite), go_router, get_it, timezone, uuid |
| Money | Always **integer paise** in the `Money` type. Never `double`. |
| Status | Shop setup, parties, opening balances, credit, purchase, payments, oldest-first allocation, ledger history and the dashboard work. Reversal, expenses, cash book, reports, backup and app lock are still to come. |

Main features today:
- First-run setup: language, then shop profile with opening cash, then a "setup complete" screen
- Parties (customers and suppliers). One person can have both roles, each with its own account
- Opening balance per party account
- Four everyday entries: customer credit, customer payment, supplier purchase, supplier payment
- Live party ledger with running balance
- Home dashboard: totals, today's figures, recent activity
- More tab: shop profile, reset app data, and a widget gallery in debug builds

---

## 2. The rules you must not break

These come from [CLAUDE.md](../CLAUDE.md). They protect the shopkeeper's records.

1. Money is integer paise (`Money`). No `double`, `num` or `toDouble` for amounts.
2. Posted financial rows are **append-only**. SQLite triggers block UPDATE and DELETE. To correct something, post a reversal.
3. Balances are **derived**: `SUM(amount_paise)` of ledger entries. A balance is never stored.
4. A party's customer account and supplier account are **never netted**.
5. One business operation = **one DB transaction** with a unique `operation_id`.
6. Show success only after the commit returns.
7. A cash count never posts to the cash book.
8. No SQL outside `lib/core/database/`. Widgets and BLoCs never import Drift.
9. Domain code is plain Dart. No Flutter, Drift or BLoC imports.
10. No hard-coded user-facing text. Store enum codes, not translated labels.
11. Logs never contain names, phones, amounts or balances.
12. No secrets in SQLite, preferences, logs or source.
13. Make no claim the app can't keep: no "Profit", no "GST-compliant", no "delivered", no cloud.
14. No network. The release build has no `INTERNET` permission.

`test/architecture/dependency_rules_test.dart` enforces rules 1, 8, 9 and the layering. The database triggers enforce rule 2.

---

## 3. Folder structure

```
smart_khata/
├── lib/
│   ├── main.dart                 calls bootstrap()
│   ├── bootstrap.dart            error handlers, DI, first read, runApp
│   ├── app/
│   │   ├── app.dart              SmartKhataApp, StartupFailureApp
│   │   ├── app_bloc_observer.dart
│   │   ├── di/injection.dart     every get_it registration
│   │   ├── localization/         LocaleCubit, AppLocales
│   │   └── router/               AppRoutes, createAppRouter, AppShell, Quick Add sheet
│   ├── core/                     shared code; never imports features/ or app/
│   │   ├── money/                Money, MoneyFormatter
│   │   ├── date_time/            Clock, BusinessDate, ShopTimeZone
│   │   ├── ids/                  IdGenerator (UUID v7)
│   │   ├── domain/               stored enums, BalanceKind, ContactText
│   │   ├── errors/               Failure, Result, LoadState, guard()
│   │   ├── logging/              AppLogger (redacts data)
│   │   ├── database/             AppDatabase, schema/*.drift, daos/, converters
│   │   ├── theme/                colours, tokens, ThemeData
│   │   └── widgets/              design-system widgets
│   ├── features/
│   │   ├── onboarding/           language page, OnboardingCubit
│   │   ├── shop/                 shop setup and profile
│   │   ├── parties/              party list, form, detail, opening balance
│   │   ├── ledger/               entry form, posting, allocation, party ledger
│   │   ├── dashboard/            Home tab
│   │   ├── settings/             More tab, settings, reset app data
│   │   └── gallery/              debug-only widget gallery
│   └── l10n/                     ARB files and generated classes
├── test/                         mirrors lib/, plus helpers/ and architecture/
├── drift_schemas/                exported schema JSON per version (migration tests)
├── docs/
│   ├── product/                  approved baseline: PRD, wireframes, schema (do not edit)
│   ├── engineering/              architecture, standards, testing, design system
│   └── adr/                      decision records ADR-015 … ADR-023
├── tool/check_coverage.dart      coverage gate used by CI
└── graft/                        trail's code-map cache
```

Each feature has up to three layers:

```
features/<name>/
  domain/        entities, repository contract, use cases, validation   (plain Dart)
  data/          Drift repository implementation                         (uses core/database)
  presentation/  BLoC/Cubit, pages, widgets                              (Flutter)
```

---

## 4. Architecture and layers

```mermaid
flowchart LR
    UI["Presentation: pages, widgets, BLoC"] -->|calls| D["Domain: use cases, entities, repository contracts"]
    DATA["Data: Drift repositories"] -->|implements| D
    DATA --> DB["core/database: AppDatabase, DAOs, .drift schema"]
    APP["app/: DI, router, root widget"] --> UI
    APP --> DATA
    CORE["core/: Money, Result, Failure, Clock, widgets"] -.used by.-> UI
    CORE -.used by.-> D
    CORE -.used by.-> DATA
```

- Presentation depends on domain only.
- Data implements the domain contracts and turns every exception into a `Failure`.
- Only `app/` knows the concrete classes. It wires them with get_it.

---

## 5. App startup flow

```mermaid
sequenceDiagram
    participant M as main.dart
    participant B as bootstrap()
    participant DI as configureDependencies
    participant S as _start()
    participant A as SmartKhataApp
    participant R as GoRouter

    M->>B: bootstrap()
    B->>B: runZonedGuarded, install error handlers, Bloc.observer
    B->>B: ShopTimeZone.ensureInitialized()
    B->>DI: register logger, clock, ids, AppDatabase, repositories, use cases
    B->>S: _start(logger)
    S->>S: read locale, onboarding flag, shop (this opens the DB)
    alt all reads OK
        S->>A: runApp(SmartKhataApp(initialLocale, onboardingComplete))
        A->>R: createAppRouter(onboarding cubit)
        R->>R: redirect: setup not finished goes to /onboarding/language
    else DB could not open
        S->>S: runApp(StartupFailureApp(onRetry: _start))
    end
```

| Function | File | What it does |
|---|---|---|
| `bootstrap()` | [bootstrap.dart#L21-L39](../lib/bootstrap.dart#L21-L39) | Guarded zone, error handlers, time zone, DI, then `_start` |
| `_start()` | [bootstrap.dart#L57-L84](../lib/bootstrap.dart#L57-L84) | First DB read. Setup counts as finished only if the flag is set **and** a shop row exists |
| `_restartAfterReset()` | [bootstrap.dart#L48-L52](../lib/bootstrap.dart#L48-L52) | After "Reset app data": `getIt.reset`, register again, start fresh |
| `_installErrorHandlers()` | [bootstrap.dart#L86-L110](../lib/bootstrap.dart#L86-L110) | `FlutterError.onError`, `PlatformDispatcher.onError`, release-mode `ErrorWidget` |
| `configureDependencies()` | [injection.dart#L34-L116](../lib/app/di/injection.dart#L34-L116) | The only place dependencies are registered |
| `SmartKhataApp` | [app.dart#L16-L80](../lib/app/app.dart#L16-L80) | Owns `LocaleCubit` and `OnboardingCubit`, builds `MaterialApp.router` |
| `StartupFailureApp` | [app.dart#L85-L111](../lib/app/app.dart#L85-L111) | Shown when the DB can't open. Retry button, warns the owner not to uninstall |

### Dependency injection (get_it)

| Registration | Type | Built from |
|---|---|---|
| `AppLogger`, `Clock` (`SystemClock`), `IdGenerator` (`UuidIdGenerator`) | singleton | — |
| `AppDatabase` | singleton, closed on dispose | `AppDatabase.onDevice()` |
| `SettingsRepository` | lazy | `DriftSettingsRepository(settingsDao)` |
| `DataResetRepository` | lazy | `FileDataResetRepository` |
| `ShopRepository` | lazy | `DriftShopRepository` |
| `PartyRepository` | lazy | `DriftPartyRepository` |
| `LedgerRepository` | lazy | `DriftLedgerRepository` |
| `DashboardRepository` | lazy | `DriftDashboardRepository` |
| `SetUpShop`, `UpdateShopProfile`, `SaveParty`, `PostOpeningBalance`, `PostEntry` | factory | use cases |

BLoCs are **not** registered. Each route builder creates its BLoC with `BlocProvider`, and the BLoC closes when the route is popped.

---

## 6. Navigation (go_router)

Built in [app_router.dart#L45-L221](../lib/app/router/app_router.dart#L45-L221). Paths live in [app_routes.dart](../lib/app/router/app_routes.dart).

```mermaid
flowchart TD
    L["/onboarding/language"] --> SH["/onboarding/shop"] --> DONE["/onboarding/done"]
    DONE -->|"OnboardingCubit.complete()"| HOME

    subgraph Shell["Bottom bar shell"]
        HOME["/home"]
        PARTIES["/parties?role="]
        QA(("Quick Add sheet"))
        REPORTS["/reports (not ready)"]
        MORE["/more"]
    end

    PARTIES --> PD["/party/:id"]
    PD --> PE["/party/:id/edit"]
    PARTIES --> PN["/new-party?role=&pick=1"]
    QA --> ENTRY["/entry/:type?party="]
    PD --> ENTRY
    HOME --> ENTRY
    MORE --> SP["/shop-profile"]
    MORE --> G["/gallery (debug only)"]
```

| Route | BLoC created | Page |
|---|---|---|
| `/onboarding/language` | — (uses app-wide `LocaleCubit`) | `LanguageSelectionPage` |
| `/onboarding/shop` | `ShopFormBloc.setup` | `ShopSetupPage` |
| `/onboarding/done` | — (uses `OnboardingCubit`) | `SetupCompletePage` |
| `/home` | `HomeCubit` | `HomePage` |
| `/parties` | `PartiesListCubit` (keyed by role) | `PartiesPage` |
| `/reports` | — | `FeatureNotReadyPage` |
| `/more` | `MoreCubit` | `MorePage` |
| `/new-party` | `PartyFormBloc` | `PartyFormPage` (`pick=1` returns the new party to the caller) |
| `/entry/:type` | `EntryFormBloc` (gets a new `operationId` when it opens) | `EntryFormPage` |
| `/party/:id` | `PartyDetailCubit` | `PartyDetailPage` (also hosts `PartyLedgerCubit` and the opening balance sheet) |
| `/party/:id/edit` | `PartyFormBloc` with `partyId` | `PartyFormPage` |
| `/shop-profile` | `ShopFormBloc.edit` | `ShopProfilePage` |

**Redirect rule** ([AppRoutes.redirect](../lib/app/router/app_routes.dart#L67-L74)): until setup is finished, every route goes to `/onboarding/language`. After that, onboarding routes go to `/home`. The router listens to `OnboardingCubit.stream`, so the redirect runs again as soon as setup completes.

Data-entry forms sit **above** the shell, so the bottom bar never competes with the Save button.

---

## 7. How a write works (the core pattern)

Every write follows the same path:

```mermaid
sequenceDiagram
    participant W as Widget
    participant B as BLoC
    participant U as Use case
    participant R as Drift repository
    participant DB as SQLite

    W->>B: Submitted event (droppable, extra taps ignored)
    B->>B: emit submitting
    B->>U: call(command with operationId)
    U->>U: validate, Err(ValidationFailure) if bad
    U->>R: post(...)
    R->>R: guard(() => db.transaction(...))
    R->>DB: check operation_id, insert header, entry, allocations, movement, audit
    alt commit OK
        DB-->>R: committed
        R-->>B: Ok(result)
        B->>W: emit success (shown only now)
    else any step throws
        DB-->>R: rollback, nothing saved
        R-->>B: Err(Failure)
        B->>W: emit failure, values kept
    end
```

Three separate guards stop a double post:
1. The button shows `isLoading`.
2. The submit handler uses the `droppable()` transformer.
3. The `operation_id` is created when the form opens. A repeat returns `DuplicateOperationFailure`, which the BLoC treats as "already saved".

### Errors

| Piece | File | Role |
|---|---|---|
| `Result<T>` = `Ok` / `Err` | [result.dart](../lib/core/errors/result.dart) | Every repository and use case returns this |
| `Failure` (sealed) | [failure.dart](../lib/core/errors/failure.dart) | `ValidationFailure`, `DuplicateOperationFailure`, `NotFoundFailure`, `ConstraintFailure`, `BusinessRuleFailure`, `StorageFullFailure`, `DatabaseFailure`, `UnexpectedFailure` |
| `guard()` / `guardStream()` | [failure_mapper.dart#L12-L49](../lib/core/errors/failure_mapper.dart#L12-L49) | Wrap DB calls; convert any throw into `Err(Failure)` and log the code only |
| `mapErrorToFailure()` | [failure_mapper.dart#L53-L80](../lib/core/errors/failure_mapper.dart#L53-L80) | Classifies SQLite errors by extended result code. A unique-constraint error on `operation_id` becomes `DuplicateOperationFailure` |
| `FailureException` | [failure_mapper.dart#L93-L100](../lib/core/errors/failure_mapper.dart#L93-L100) | Throw inside a transaction to abort and roll back with a chosen failure |
| `LoadState<T>` | [load_state.dart](../lib/core/errors/load_state.dart) | `Loading` / `Loaded` / `LoadFailed`, for screens that load data |
| `context.l10n.failureMessage()` | [l10n_extensions.dart#L19-L37](../lib/core/widgets/l10n_extensions.dart#L19-L37) | Turns a `Failure` into translated text |

### Live reads

Ledger, party list, party detail and dashboard return a `Stream<Result<...>>`. Each DAO has a `changes()` stream that emits once at the start and again whenever the relevant tables change. The repository runs `asyncMap` to re-query. The BLoC subscribes and cancels in `close()`.

---

## 8. Accounting model

### Sign convention (ADR-016)

A **positive** balance is the account's normal direction. A **negative** balance is an advance.

| Account | Positive balance | Negative balance |
|---|---|---|
| Customer | Customer owes the shop (`customerOwes`) | Shop holds the customer's advance (`customerAdvance`) |
| Supplier | Shop owes the supplier (`youOweSupplier`) | Supplier holds the shop's advance (`supplierAdvance`) |
| Zero | `settled` | `settled` |

`BalanceKind.of(role, balance)` in [balance_kind.dart](../lib/core/domain/balance_kind.dart) does this classification. Screens always show the direction in words, not by colour or sign alone.

### The four everyday entries ([entry_type.dart](../lib/features/ledger/domain/entry_type.dart))

| `EntryType` | Role | Ledger sign | Money moves? |
|---|---|---|---|
| `customerCredit` | customer | + charge | no |
| `customerPayment` | customer | − payment | yes, inflow |
| `supplierPurchase` | supplier | + charge | no |
| `supplierPayment` | supplier | − payment | yes, outflow |

Plus `openingBalance` (posted from the party detail screen). It can be + or −, and it **never** moves money (invariant 13).

Payment methods offered: cash, UPI, bank transfer. Cheque is deferred. Cash goes to the **Cash** money account, created at shop setup. UPI and bank go to the **Bank & UPI** account, created the first time it's used (ADR-023).

### Oldest-first allocation ([allocation.dart](../lib/features/ledger/domain/allocation.dart))

`allocateOldestFirst(amount, openItems)` spreads an amount over open items:
- Order: due date (or effective date if there's no due date), then effective date, then entry ID.
- No share is larger than an item's open amount. The shares never add up to more than `amount`.
- Anything left over stays on the ledger as an **advance**. Nothing is lost.

A payment settles open charges. A new charge uses up any advance the account already holds. Allocations are stored as events (`allocate` / `release`) in `ledger_allocation_events`. A DB trigger rejects wrong signs, cross-account links and over-allocation.

---

## 9. Feature-by-feature reference

### 9.1 Onboarding
| Symbol | File | Notes |
|---|---|---|
| `LanguageSelectionPage` | [language_selection_page.dart](../lib/features/onboarding/presentation/pages/language_selection_page.dart) | Step 1. `LocaleCubit.setLocale` saves the choice right away. Continue goes to `/onboarding/shop` |
| `OnboardingCubit` (`Cubit<bool>`) | [onboarding_cubit.dart](../lib/features/onboarding/presentation/cubit/onboarding_cubit.dart) | `complete()` saves the flag and emits `true`. The router then goes home |
| `LocaleCubit`, `AppLocales` | [locale_cubit.dart](../lib/app/localization/locale_cubit.dart) | `resolveInitial(savedCode, deviceLocale)`; supports `en` and `te` |

### 9.2 Shop
| Symbol | File | Notes |
|---|---|---|
| `Shop`, `ShopProfile` | [shop.dart](../lib/features/shop/domain/shop.dart) | Entities |
| `validateShopProfile`, `SetUpShop`, `UpdateShopProfile` | [shop_use_cases.dart](../lib/features/shop/domain/shop_use_cases.dart) | Name is required; phone must be valid if given |
| `DriftShopRepository.createShop` | [drift_shop_repository.dart#L51-L100](../lib/features/shop/data/drift_shop_repository.dart#L51-L100) | One transaction: shop row + Cash account (with opening cash) + 2 audit rows. If a shop already exists it returns that shop, so the app stays single-shop |
| `updateProfile`, `getShop`, `watchShop` | same file | |
| `ShopFormBloc` (`.setup` / `.edit`) | [shop_form_bloc.dart](../lib/features/shop/presentation/bloc/shop_form_bloc.dart) | Shared by setup and profile edit; `ShopFormView` is the shared form widget |
| `SetupCompletePage` | [setup_complete_page.dart](../lib/features/shop/presentation/pages/setup_complete_page.dart) | Step 3. Calls `OnboardingCubit.complete()` |

### 9.3 Parties
| Symbol | File | Notes |
|---|---|---|
| `PartyListItem`, `PartyDetails`, `PartyAccountSummary`, `PartyListQuery` | [party.dart](../lib/features/parties/domain/party.dart) | Read models |
| `PartyDraft`, `PhoneMatch`, `OpeningBalancePosting`, `PartyRepository` | [party_repository.dart](../lib/features/parties/domain/party_repository.dart) | Contract |
| `validateParty()` | [party_use_cases.dart#L79-L118](../lib/features/parties/domain/party_use_cases.dart#L79-L118) | Name and at least one role required; phones are 10 digits; credit limit only for customers |
| `SaveParty` | [party_use_cases.dart#L166-L201](../lib/features/parties/domain/party_use_cases.dart#L166-L201) | Validates, then checks for a duplicate phone. Returns `DuplicatePhoneFound` (nothing saved) unless `allowDuplicatePhone`. Parties are never merged automatically |
| `PostOpeningBalance` | [party_use_cases.dart#L237-L263](../lib/features/parties/domain/party_use_cases.dart#L237-L263) | `owed` gives +amount, `advance` gives −amount |
| `DriftPartyRepository.create` / `update` | [drift_party_repository.dart#L142-L209](../lib/features/parties/data/drift_party_repository.dart#L142-L209) | Party row + one `party_accounts` row per role + audit. Update only **adds** roles; an existing account is never removed |
| `setArchived` | [drift_party_repository.dart#L212-L243](../lib/features/parties/data/drift_party_repository.dart#L212-L243) | Changes status only; the ledger stays as it is |
| `postOpeningBalance` | [drift_party_repository.dart#L246-L316](../lib/features/parties/data/drift_party_repository.dart#L246-L316) | Checks idempotency, then that the account exists, isn't archived and has no opening yet. Writes header + `opening` ledger entry + audit. No money movement |
| `PartiesListCubit` | [parties_list_cubit.dart](../lib/features/parties/presentation/bloc/parties_list_cubit.dart) | Role tab, search, live list |
| `PartyDetailCubit` | [party_detail_cubit.dart](../lib/features/parties/presentation/bloc/party_detail_cubit.dart) | Live details, role toggle, archive / reactivate |
| `PartyFormBloc` | [party_form_bloc.dart](../lib/features/parties/presentation/bloc/party_form_bloc.dart) | Add or edit; handles the duplicate-phone dialog |
| `OpeningBalanceBloc` + `opening_balance_sheet.dart` | [opening_balance_bloc.dart](../lib/features/parties/presentation/bloc/opening_balance_bloc.dart) | Bottom sheet on party detail |

### 9.4 Ledger (entries)
| Symbol | File | Notes |
|---|---|---|
| `EntryType`, `offeredPaymentMethods` | [entry_type.dart](../lib/features/ledger/domain/entry_type.dart) | See §8 |
| `LedgerLine`, `EntryPosting`, `PostedEntry`, `LedgerRepository`, `PostEntryCommand` | [ledger.dart](../lib/features/ledger/domain/ledger.dart) | |
| `PostEntry` use case | [ledger.dart#L157-L189](../lib/features/ledger/domain/ledger.dart#L157-L189) | A party is required, amount > 0, and a payment needs a method. A due date is kept only for charges |
| `allocateOldestFirst` | [allocation.dart#L43-L65](../lib/features/ledger/domain/allocation.dart#L43-L65) | Pure function, see §8 |
| `DriftLedgerRepository.post` | [drift_ledger_repository.dart#L67-L173](../lib/features/ledger/data/drift_ledger_repository.dart#L67-L173) | The main posting transaction, see below |
| `_allocate`, `_moneyAccountFor` | [drift_ledger_repository.dart#L175-L251](../lib/features/ledger/data/drift_ledger_repository.dart#L175-L251) | Allocation rows; finds or creates the money account |
| `watchLedger` | [drift_ledger_repository.dart#L44-L64](../lib/features/ledger/data/drift_ledger_repository.dart#L44-L64) | Newest N lines with running balance |
| `EntryFormBloc` | [entry_form_bloc.dart#L233-L405](../lib/features/ledger/presentation/entry_form_bloc.dart#L233-L405) | Party search (30 candidates, live), pick or create party, amount, method, due date, note, submit |
| `PartyLedgerCubit`, `PartyLedgerSection` | [party_ledger.dart](../lib/features/ledger/presentation/party_ledger.dart) | Pages of 20 lines; `loadMore()` |

**`DriftLedgerRepository.post`, step by step (one transaction):**
1. If `operation_id` already exists, fail with `DuplicateOperationFailure`.
2. Load the shop. The account must belong to it, have the entry's role and an active party; otherwise `NotFound` or `BusinessRule(partyArchived)`.
3. Work out the business date in the shop's time zone (`Asia/Kolkata`).
4. Insert the `financial_transactions` header. The amount is always positive.
5. Insert the signed `party_ledger_entries` row.
6. Allocate oldest first against open charges (for a payment) or open advances (for a charge).
7. For a payment only: insert a `money_movements` row into Cash or Bank & UPI.
8. Insert an `audit_logs` row (`<type>_posted`).
9. Return `PostedEntry(balanceAfter)`, computed with `balanceOf`.

### 9.5 Dashboard
| Symbol | File | Notes |
|---|---|---|
| `DashboardSummary`, `RoleTotals`, `ActivityItem` | [dashboard.dart](../lib/features/dashboard/domain/dashboard.dart) | |
| `DriftDashboardRepository._load` | [drift_dashboard_repository.dart#L37-L86](../lib/features/dashboard/data/drift_dashboard_repository.dart#L37-L86) | Totals per role, today's credit / collections / expenses (by shop business date), 6 recent activities |
| `HomeCubit` | [home_cubit.dart](../lib/features/dashboard/presentation/home_cubit.dart) | `LoadState<DashboardSummary>`, `retry()` |
| `HomePage` | [home_page.dart](../lib/features/dashboard/presentation/home_page.dart) | Hero header, quick actions, today row, first-run card, backup warning, recent activity |

### 9.6 Settings / More
| Symbol | File | Notes |
|---|---|---|
| `DriftSettingsRepository` | [drift_settings_repository.dart](../lib/features/settings/data/drift_settings_repository.dart) | Keys in `app_settings`: `locale_code`, `onboarding_complete` |
| `FileDataResetRepository.eraseAllData` | [file_data_reset_repository.dart](../lib/features/settings/data/file_data_reset_repository.dart) | Closes the DB and deletes its files (`DatabaseFiles.closeAndDelete`), ADR-022 |
| `MoreCubit` | [more_cubit.dart](../lib/features/settings/presentation/more_cubit.dart) | Watches the shop; `eraseAllData()` cancels its stream first, then resets. On success the page calls `onAppReset`, which runs `_restartAfterReset` |

---

## 10. Database

Schema files in `lib/core/database/schema/` mirror `docs/product/schema_v1.sql`, which is canonical (ADR-015). `schemaVersion = 1`. Every connection runs `PRAGMA foreign_keys = ON`, `journal_mode = WAL` and `synchronous = FULL` ([app_database.dart](../lib/core/database/app_database.dart)).

| File | Tables | Append-only triggers |
|---|---|---|
| `parties.drift` | `shops`, `parties`, `party_accounts` | — |
| `ledger.drift` | `financial_transactions`, `party_ledger_entries`, `ledger_allocation_events` | no update / no delete on all three, plus `allocation_event_validate_insert` |
| `money.drift` | `money_accounts`, `money_movements`, `expense_categories`, `expenses`, `transaction_items`, `attachments` | `money_movements` |
| `operations.drift` | `reminders`, `daily_closings`, `audit_logs`, `backup_history`, `app_settings` | `daily_closings`, `audit_logs` |

```mermaid
erDiagram
    shops ||--o{ parties : has
    parties ||--|{ party_accounts : "one per role"
    party_accounts ||--o{ financial_transactions : header
    financial_transactions ||--|{ party_ledger_entries : "signed entry"
    party_ledger_entries ||--o{ ledger_allocation_events : "source or target"
    financial_transactions ||--o{ money_movements : "payments only"
    money_accounts ||--o{ money_movements : holds
    shops ||--o{ money_accounts : "Cash, Bank and UPI"
    shops ||--o{ audit_logs : records
```

**DAOs** (the only place SQL lives):

| DAO | Main methods |
|---|---|
| `SettingsDao` | `read(key)`, `write(key, value)` |
| `ShopDao` | `currentShop`, `watchCurrentShop`, `insertShop`, `updateShop`, `insertMoneyAccount`, `insertAudit` |
| `PartiesDao` | `changes`, `listAccounts` (with balances), `partyById`, `accountsOf`, `partiesWithPhone`, `accountContext`, `operationExists`, `insertTransaction`, `insertLedgerEntry`, `insertAudit` |
| `LedgerDao` | `changes`, `openCharges`, `openSettlements`, `balanceOf`, `ledgerLines` (running balance), `moneyAccountOf`, `insertAllocation`, `insertMovement`, `insertMoneyAccount` |
| `DashboardDao` | `changes`, `roleTotals`, `dayTotals`, `recentActivity` |

Converters ([converters.dart](../lib/core/database/converters.dart)): `CodedEnumConverter` stores enum `code` strings. `EpochMsConverter` stores `DateTime` as UTC epoch milliseconds.

**Schema change checklist:** bump `schemaVersion`, add a migration step, export to `drift_schemas/`, add a migration test, write an ADR. Never use a destructive migration.

---

## 11. Core building blocks

| Type | File | Key API |
|---|---|---|
| `Money` | [money.dart](../lib/core/money/money.dart) | `fromPaise`, `tryParse("12.50")`, `+ - <`, `abs`, `sum`, `isPositive`, `isZero`. Max 99,999,999,999 paise |
| `MoneyFormatter` | [money_formatter.dart](../lib/core/money/money_formatter.dart) | Indian grouping for display |
| `Clock` / `SystemClock` | [clock.dart](../lib/core/date_time/clock.dart) | `nowUtc()`. Never call `DateTime.now()` directly (the architecture test checks this) |
| `BusinessDate` | [business_date.dart](../lib/core/date_time/business_date.dart) | `fromInstant(utc, location)`, `toIso`, `startUtc`, `endUtcExclusive`, `addDays` |
| `ShopTimeZone` | [shop_time_zone.dart](../lib/core/date_time/shop_time_zone.dart) | `defaultName = 'Asia/Kolkata'`, `resolve(name)` |
| `IdGenerator` | [id_generator.dart](../lib/core/ids/id_generator.dart) | `newId()` returns a UUID v7 (sortable by time) |
| `ContactText` | [contact_text.dart](../lib/core/domain/contact_text.dart) | `tidy`, `searchKey`, `normalizePhone` (10 digits), `displayPhone` |
| Stored enums | [ledger_enums.dart](../lib/core/domain/ledger_enums.dart) | `PartyRole`, `PartyStatus`, `TransactionType`, `LedgerEntryKind`, `AllocationEventType`, `MoneyAccountType`, `PaymentMethod`, `MovementDirection`, `ReminderType`, `ReminderStatus`, `BackupStatus` |
| `AppLogger` | [app_logger.dart](../lib/core/logging/app_logger.dart) | `debug/info/warning/error`. Redacts error details in release |
| Widgets | [core/widgets/](../lib/core/widgets) | `AppCard`, `GradientSurface`, buttons, text fields, `MoneyText` + `balanceColor`, `showConfirmDialog`, `ErrorView`, `LoadingView`, `InlineError`, `FeatureNotReadyPage` |
| Theme | [core/theme/](../lib/core/theme) | `AppColors`, `AppTokens` (`AppSpacing` …), `AppTheme`, `context.semanticColors` |

---

## 12. Tests

| Folder | What it covers |
|---|---|
| `test/architecture/` | Forbidden imports, `double` in money code, `print` / `DateTime.now()` |
| `test/core/` | Money, dates, failure mapping, logger, theme contrast, widgets, **schema and triggers** |
| `test/features/` | Repositories against an in-memory DB, ledger posting and allocation, BLoCs, screens, domain values |
| `test/app/` | Full app flow, cubits and routes |
| `test/l10n/arb_parity_test.dart` | English and Telugu ARB files have the same keys |
| `test/helpers/` | `createTestDatabase`, fake repositories, `pumpApp`, fakes (clock, ids) |
| `test_screenshots/` | Screenshot test pass |

The 14 accounting invariants and their status are in [testing.md](engineering/testing.md). Every composite write needs three tests: success, rollback and idempotency.

---

## 13. Commands

```powershell
flutter pub get
dart run build_runner build      # after changing a .drift file or a DAO
flutter gen-l10n                 # after changing an .arb file
dart format .
flutter analyze                  # must be clean
flutter test                     # must pass
flutter test --coverage; dart run tool/check_coverage.dart
flutter build apk --debug
```

---

## 14. Finding code with trail

This repo is indexed by **trail** (codebase memory). Its code map lives in `graft/` (`graft/INDEX.md`). Ask trail before you grep or open whole files.

> [!NOTE]
> On this machine PowerShell blocks `trail.ps1` (execution policy). Call **`trail.cmd`** instead.

| You want to… | Command |
|---|---|
| Get a tour of the repo | `trail.cmd map` |
| Learn how something works | `trail.cmd ask "how is a customer payment posted" --source` |
| List a file's functions | `trail.cmd skeleton lib/features/ledger/data/drift_ledger_repository.dart` |
| Find every use of a symbol | `trail.cmd grep "operationExists"` |
| See who calls something | `trail.cmd callers guard --depth 2` |
| Check the blast radius before a refactor | `trail.cmd callers PartyRepository --depth all` |

Hotspots (most-called symbols): `guard` (15 callers), `createTestDatabase`, `DriftPartyRepository._shop`, `showConfirmDialog`, `balanceColor`, `guardStream`, `configureDependencies`.

When you work something out that the code can't tell the next person (a bug's real cause, an approach you dropped, a choice and why), save it with `trail note --title "..."`. It's stored in `.trail/learnings/`.

---

## 15. What's next (roadmap)

| Phase | Scope | Status |
|---|---|---|
| 0 | Foundation | Done |
| 1 | Onboarding, shop, parties | Mostly done; app lock (SK-0204) pending |
| 2 | Ledger engine | Credit, purchase, payments, allocation, history done; **reversal pending** |
| 3 | Payments, allocations, returns | — |
| 4 | Expenses, cash book, daily closing | — (tables already exist) |
| 5 | Reports, statements, PDF/CSV | — (Reports tab is a placeholder) |
| 6 | Reminders, backup and restore, app lock | — (ADR-019 encryption still proposed) |
| 7 | Localization pass, QA, release | — |

Out of scope for V1: billing/POS, inventory, GST invoices, profit, online payments, automatic WhatsApp/SMS, cloud, sync, staff accounts, iOS and web.

---

## 16. Where to read more

| Topic | Doc |
|---|---|
| Rules for people and AI agents | [CLAUDE.md](../CLAUDE.md), `.claude/rules/*.md` |
| Product requirements (`FR-*`) | [01_PRD.md](product/01_PRD.md) |
| Screens (`WF-*`) | [05_Screen_Wireframes.md](product/05_Screen_Wireframes.md) |
| Backlog tasks (`SK-*`) and Definition of Done | [07_Implementation_Backlog.md](product/07_Implementation_Backlog.md) |
| Schema and write contracts | [06_Drift_Database_Schema.md](product/06_Drift_Database_Schema.md), [schema_v1.sql](product/schema_v1.sql) |
| Architecture as built | [architecture.md](engineering/architecture.md) |
| Coding standards, design system, glossary | [engineering/](engineering) |
| Decisions | [adr/README.md](adr/README.md) |
| Open questions | [open-decisions.md](engineering/open-decisions.md) |
