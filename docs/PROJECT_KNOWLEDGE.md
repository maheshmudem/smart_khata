# Smart Khata: Project Knowledge

A one-file guide to how this codebase is built and how data moves through it. Read this first, then go to the linked source.

> Last mapped: 2026-12-05, at commit `24b4603`. Built from the code itself, read through the `trail` code map.
> The rules in [CLAUDE.md](../CLAUDE.md) still win if anything here disagrees.

---

## 1. What the app is

- An **offline Android "Khata" (credit book)** for small Indian shops (Kirana stores).
- It tracks **customer credit**, **supplier dues**, **payments**, and soon the cash book, expenses, daily closing, reports and encrypted backup.
- **One shop, one owner, one phone.** No login, no server, no internet. English and Telugu.
- **Stack:** Flutter 3.44 / Dart 3.12, BLoC (`flutter_bloc` + `bloc_concurrency`), Drift over SQLite, `go_router`, `get_it`, `timezone`, `uuid` (v7).

### Status at this commit

| Area | State |
|---|---|
| Foundation (design system, l10n, schema v1, CI) | Done |
| Onboarding: language → shop setup → done | Done |
| Parties: add, edit, archive, duplicate-phone check, opening balance | Done |
| Ledger: customer credit, customer payment, supplier purchase, supplier payment, oldest-first allocation, ledger history | Done |
| Dashboard (Home) on live data | Done |
| More tab: shop profile, reset app data, debug widget gallery | Done |
| Reports tab | Placeholder (`FeatureNotReadyPage`) |
| Reversal, returns, expenses, cash book, daily closing, reminders, backup, app lock | Not built yet. The tables already exist in schema v1. |

---

## 2. Folder map

```
lib/
├── main.dart                → calls bootstrap()
├── bootstrap.dart           → error handlers, DI, first read, runApp
├── app/
│   ├── app.dart             → SmartKhataApp (MaterialApp.router), StartupFailureApp
│   ├── app_bloc_observer.dart
│   ├── di/injection.dart    → configureDependencies(): every get_it registration
│   ├── localization/locale_cubit.dart → AppLocales, LocaleCubit
│   └── router/              → AppRoutes (paths + redirect), createAppRouter, AppShell, Quick Add sheet
├── core/                    → shared; never imports features/ or app/
│   ├── money/               → Money (integer paise), MoneyFormatter
│   ├── date_time/           → Clock, BusinessDate, ShopTimeZone (Asia/Kolkata)
│   ├── ids/                 → IdGenerator (UUID v7)
│   ├── domain/              → enums stored as codes, BalanceKind, ContactText
│   ├── errors/              → Failure (sealed), Result<T>, guard/guardStream, LoadState
│   ├── logging/             → AppLogger (redacting)
│   ├── database/            → AppDatabase, schema/*.drift, daos/, converters
│   ├── theme/               → colours, tokens, ThemeData
│   └── widgets/             → design-system widgets + l10n helpers
├── features/
│   ├── onboarding/          → language page, OnboardingCubit
│   ├── shop/                → shop setup + profile
│   ├── parties/             → customers and suppliers
│   ├── ledger/              → posting entries + ledger history
│   ├── dashboard/           → Home screen
│   ├── settings/            → More tab, locale + onboarding flags, reset
│   └── gallery/             → debug-only widget gallery
└── l10n/                    → app_en.arb, app_te.arb, generated/
test/                        → mirrors lib/ + helpers/ + architecture/
docs/product/                → approved baseline (do not edit)
docs/engineering/            → how the code is built
docs/adr/                    → decisions (ADR-015 … ADR-023)
drift_schemas/               → exported schema snapshots for migration tests
```

Each feature uses the same three layers:

```
presentation (Flutter, BLoC)  ──▶  domain (plain Dart)  ◀──  data (Drift)
```

- **domain**: entities, repository *interfaces*, use cases, validation. No Flutter, Drift or BLoC imports.
- **data**: `Drift*Repository` classes that implement the interfaces using DAOs.
- **presentation**: pages, widgets, BLoCs and Cubits. Only talks to domain.

`test/architecture/dependency_rules_test.dart` fails the build if these rules are broken. It also fails on `double` in money code, and on `print` or `DateTime.now()` outside the clock.

---

## 3. App startup flow

```mermaid
flowchart TD
  A["main()"] --> B["bootstrap()"]
  B --> C["runZonedGuarded + error handlers + AppBlocObserver"]
  C --> D["ShopTimeZone.ensureInitialized()"]
  D --> E["configureDependencies()"]
  E --> F["_start(): read locale, onboarding flag, shop"]
  F -->|all reads Ok| G["runApp(SmartKhataApp)"]
  F -->|DB can't open| H["runApp(StartupFailureApp) with Retry"]
  G --> I["createAppRouter + redirect"]
  I -->|onboarding not complete| J["/onboarding/language"]
  I -->|complete| K["/home"]
```

Key points:

- [bootstrap.dart](../lib/bootstrap.dart#L21-L84). Onboarding only counts as complete when the flag is set **and** a shop exists (`flag && shop != null`).
- **Reset app data** (ADR-022): `MoreCubit.eraseAllData()` closes and deletes the DB files. The app then calls `_restartAfterReset()`, which runs `getIt.reset(dispose: false)`, registers everything again and calls `_start()`. The owner lands on language selection, like a new install.
- [AppDatabase](../lib/core/database/app_database.dart) turns on `foreign_keys = ON`, `journal_mode = WAL` and `synchronous = FULL` every time it opens. `schemaVersion = 1`.

---

## 4. Dependency injection

All registrations live in [injection.dart](../lib/app/di/injection.dart#L34-L116), in layer order:

| Kind | Registered |
|---|---|
| Singletons | `AppLogger`, `Clock` (`SystemClock`), `IdGenerator` (`UuidIdGenerator`), `AppDatabase` (disposed with `close()`) |
| Lazy singletons (repositories) | `SettingsRepository`, `DataResetRepository`, `ShopRepository`, `PartyRepository`, `LedgerRepository`, `DashboardRepository` |
| Factories (use cases) | `SetUpShop`, `UpdateShopProfile`, `SaveParty`, `PostOpeningBalance`, `PostEntry` |

`getIt` is only read in `bootstrap.dart` and in the route builders inside `app_router.dart`. Every class gets its dependencies through its constructor. Tests call `configureDependencies(database: inMemory, clock: fake, …)`.

---

## 5. Navigation

Paths live in [app_routes.dart](../lib/app/router/app_routes.dart). The router itself is in [app_router.dart](../lib/app/router/app_router.dart#L45-L221).

| Path | Screen | BLoC created at the route |
|---|---|---|
| `/onboarding/language` | `LanguageSelectionPage` | (uses `LocaleCubit`) |
| `/onboarding/shop` | `ShopSetupPage` | `ShopFormBloc.setup` |
| `/onboarding/done` | `SetupCompletePage` | (calls `OnboardingCubit.complete()`) |
| `/home` (tab) | `HomePage` | `HomeCubit` |
| `/parties?role=` (tab) | `PartiesPage` | `PartiesListCubit` |
| `/reports` (tab) | `FeatureNotReadyPage` | none |
| `/more` (tab) | `MorePage` | `MoreCubit` |
| `/new-party?role=&pick=1` | `PartyFormPage` | `PartyFormBloc` |
| `/party/:id` | `PartyDetailPage` | `PartyDetailCubit` (+ `PartyLedgerCubit`, `OpeningBalanceBloc` inside) |
| `/party/:id/edit` | `PartyFormPage` | `PartyFormBloc` (edit) |
| `/entry/:type?party=` | `EntryFormPage` | `EntryFormBloc` (gets a fresh `operationId`) |
| `/shop-profile` | `ShopProfilePage` | `ShopFormBloc.edit` |
| `/gallery` (debug only) | `WidgetGalleryPage` | none |

- The shell is a `StatefulShellRoute.indexedStack` with 4 tabs. **Quick Add** is the middle button of the bottom bar. It opens a bottom sheet (`showQuickAddSheet`), not a tab.
- `AppRoutes.redirect()` is a pure function. Before setup is finished, every route goes to `/onboarding/language`. After setup, onboarding routes go to `/home`. The router runs it again whenever `OnboardingCubit` emits.
- `EntryType` codes are used in routes: `customerCredit`, `customerPayment`, `supplierPurchase`, `supplierPayment`.

---

## 6. How a write flows (the main pattern)

```
Widget ─event▶ BLoC ─command▶ UseCase (validates) ─▶ Repository interface
                                                         │
                               Drift*Repository: guard(() => db.transaction(() { DAO calls }))
                                                         │
BLoC ◀── Result<T> = Ok(value) | Err(Failure) ◀──────────┘
  └─ emits state ─▶ the widget shows success only after Ok
```

- **`guard()` / `guardStream()`** in [failure_mapper.dart](../lib/core/errors/failure_mapper.dart#L12-L49) catch every exception and turn it into a `Failure`. SQLite errors are classified by their extended result code: a UNIQUE error on `operation_id` becomes `DuplicateOperationFailure`; others become `ConstraintFailure`, `StorageFullFailure` or `DatabaseFailure`. Anything else becomes `UnexpectedFailure`. Only the failure *code* is logged.
- **To abort inside a transaction**, throw `FailureException(failure)`. Drift rolls back and `guard` returns that failure.
- **The `Failure` types** (sealed, [failure.dart](../lib/core/errors/failure.dart)): `ValidationFailure` (one error per field), `DuplicateOperationFailure`, `NotFoundFailure`, `ConstraintFailure`, `BusinessRuleFailure` (for example `partyArchived`, `openingBalanceAlreadySet`), `StorageFullFailure`, `DatabaseFailure`, `UnexpectedFailure`.
- **The UI** shows translated text with `context.l10n.failureMessage(failure)` ([l10n_extensions.dart](../lib/core/widgets/l10n_extensions.dart)).
- **Three separate guards against a double post:** the button's `isLoading`, the `droppable()` transformer on submit, and a unique `operation_id` created when the form opens.
- **Live reads** (ledger, party list, dashboard) return a `Stream`. A DAO's `changes()` emits once at the start and again on every change to the watched tables. The repository re-runs its query through `asyncMap`. The BLoC subscribes, and cancels in `close()`.

---

## 7. Feature walkthroughs

### 7.1 Onboarding and shop setup

1. **Language:** `LocaleCubit.setLocale()` saves `locale_code` via `SettingsRepository`.
2. **Shop setup:** `ShopFormBloc` → `SetUpShop` → `validateShopProfile` → `DriftShopRepository.createShop()`. That runs **one transaction** that:
   - returns the existing shop if there already is one (one shop only; a resumed setup writes nothing),
   - inserts `shops` (time zone `Asia/Kolkata`),
   - inserts the **Cash** `money_accounts` row with the opening cash,
   - writes 2 `audit_logs` rows.
3. **Done:** `OnboardingCubit.complete()` saves `onboarding_complete`, emits `true`, and the router redirects to `/home`.

Files: [shop_use_cases.dart](../lib/features/shop/domain/shop_use_cases.dart), [drift_shop_repository.dart](../lib/features/shop/data/drift_shop_repository.dart#L51-L100), [drift_settings_repository.dart](../lib/features/settings/data/drift_settings_repository.dart).

### 7.2 Parties (customers and suppliers)

- **One party can have two roles.** `parties` holds the contact, and `party_accounts` holds **one account per role**. Customer and supplier balances are **never netted** together.
- **`SaveParty`** ([party_use_cases.dart](../lib/features/parties/domain/party_use_cases.dart#L166-L201)):
  1. `validateParty()`: name required, at least one role, phones must be 10 digits (`ContactText.normalizePhone`), credit limit only for customers.
  2. If there is a phone and the owner hasn't said "save anyway", call `findByPhone`. If another party has that phone, return `DuplicatePhoneFound(matches)` and save nothing. Parties are never merged automatically.
  3. Then `create` or `update`.
- **`DriftPartyRepository`** ([drift_party_repository.dart](../lib/features/parties/data/drift_party_repository.dart)):
  - `create`: inserts the party, one account per role and an audit row, all in one transaction.
  - `update`: updates the contact and **only adds** new roles. An existing account is never removed, so its ledger stays.
  - `setArchived`: changes only the status. The ledger and balances are untouched. Archived parties cannot receive new entries.
  - `watchList` / `watchDetails`: live streams with derived balances.
- **Opening balance** (`PostOpeningBalance`, direction `owed` → +amount, `advance` → −amount). In one transaction: idempotency check, account must exist and be active, only **one opening per account**, then a `financial_transactions` header (positive amount), a `party_ledger_entries` row (signed, kind `opening`) and an audit row. **No money movement**, because an opening balance moves no cash.

### 7.3 Ledger: posting an entry (the heart of the app)

**`EntryType`** ([entry_type.dart](../lib/features/ledger/domain/entry_type.dart)) fixes what each entry does to the books:

| EntryType | Role | Ledger sign | Money movement |
|---|---|---|---|
| `customerCredit` | customer | **+** (charge) | none |
| `customerPayment` | customer | **−** (payment) | inflow |
| `supplierPurchase` | supplier | **+** (charge) | none |
| `supplierPayment` | supplier | **−** (payment) | outflow |

**Flow:** `EntryFormPage` → `EntryFormBloc` → `PostEntry` (use case) → `DriftLedgerRepository.post()`

1. **`PostEntry`** ([ledger.dart](../lib/features/ledger/domain/ledger.dart#L157-L189)) validates: a party is picked, amount > 0, and a payment method is set for payments. A due date is kept for charges only. It builds an `EntryPosting`.
2. **`DriftLedgerRepository.post()`** ([drift_ledger_repository.dart](../lib/features/ledger/data/drift_ledger_repository.dart#L67-L173)) runs **one DB transaction**:
   1. **Idempotency:** if `operation_id` already exists, throw `DuplicateOperationFailure`.
   2. **Checks:** the account belongs to this shop, its role matches the entry type, and the party is not archived.
   3. **`financial_transactions` header:** amount always positive, plus `business_date` in the shop's time zone.
   4. **`party_ledger_entries`:** the signed amount.
   5. **Allocations, oldest first** (`_allocate`). A payment settles open charges. A new charge first uses up any advance the account holds. Each share is one `ledger_allocation_events` row; the source is always the negative entry and the target the positive one.
   6. **`money_movements`** (payments only). Cash goes to the **Cash** account. UPI and bank transfer go to the **"Bank & UPI"** account, which is created the first time it's needed (ADR-023).
   7. **`audit_logs`**, then the new balance is returned as `PostedEntry(balanceAfter)`.
3. **`EntryFormBloc._onSubmitted`**: `Ok` → success with the new balance. `DuplicateOperationFailure` → also treated as success, because the first write stands. `ValidationFailure` → errors shown on the fields. Any other failure → error message.

**The allocation algorithm:** `allocateOldestFirst(amount, items)` in [allocation.dart](../lib/features/ledger/domain/allocation.dart). Items are sorted by `dueAt ?? effectiveAt`, then `effectiveAt`, then `entryId`. Each item takes `min(open, remaining)`. Anything left over stays on the ledger as an advance (or a due); it is never lost.

**Open amounts** come from SQL in [ledger_dao.dart `_open`](../lib/core/database/daos/ledger_dao.dart#L95-L134): the entry amount minus the sum of its allocate/release events. `openCharges` looks at positive entries; `openSettlements` looks at negative ones (advances).

**Ledger history:** `PartyLedgerCubit` ([party_ledger.dart](../lib/features/ledger/presentation/party_ledger.dart)) watches `watchLedger(accountId, limit)`, 20 rows per page with `loadMore()`. Each `LedgerLine` carries its running balance.

### 7.4 Dashboard (Home)

`HomeCubit` → `DashboardRepository.watchSummary()` ([drift_dashboard_repository.dart](../lib/features/dashboard/data/drift_dashboard_repository.dart#L31-L86)):

- "Today" is the **shop's business date**, not the UTC date.
- `roleTotals`: owed, advance, number of accounts with dues, per role.
- `dayTotals`: today's credit given, collections and expenses.
- `recentActivity`: the last 6 transactions.

### 7.5 More / Settings

- `MoreCubit` loads the shop profile and runs `eraseAllData()` via `FileDataResetRepository`, which uses `DatabaseFiles.closeAndDelete` to remove the db file and its `-wal`, `-shm` and `-journal` files.
- Settings are key/value rows in `app_settings`, with the keys `locale_code` and `onboarding_complete`.

---

## 8. Database (schema v1)

The schema is written as SQL in `lib/core/database/schema/*.drift` and mirrors `docs/product/schema_v1.sql` (ADR-015).

| File | Tables |
|---|---|
| `parties.drift` | `shops`, `parties`, `party_accounts` |
| `ledger.drift` | `financial_transactions`, `party_ledger_entries`, `ledger_allocation_events` |
| `money.drift` | `money_accounts`, `money_movements`, `expense_categories`, `expenses`, `transaction_items`, `attachments` |
| `operations.drift` | `reminders`, `daily_closings`, `audit_logs`, `backup_history`, `app_settings` |

**Triggers that protect the records:**

- `*_no_update` / `*_no_delete` on `financial_transactions`, `party_ledger_entries`, `ledger_allocation_events`, `money_movements`, `daily_closings` and `audit_logs`. These tables are **append-only**.
- `allocation_event_validate_insert` blocks wrong signs, allocations across accounts, and over-allocation.

**DAOs** (`lib/core/database/daos/`):

| DAO | Main methods |
|---|---|
| `SettingsDao` | `read(key)`, `write(key, value)` |
| `ShopDao` | `currentShop`, `watchCurrentShop`, `insertShop`, `updateShop`, `insertMoneyAccount`, `insertAudit` |
| `PartiesDao` | `changes`, `listAccounts`, `partyById`, `accountsOf`, `partiesWithPhone`, `accountContext`, `operationExists`, `insertTransaction`, `insertLedgerEntry`, `insertAudit` |
| `LedgerDao` | `changes`, `openCharges`, `openSettlements`, `balanceOf`, `ledgerLines`, `moneyAccountOf`, `insertMoneyAccount`, `insertAllocation`, `insertMovement` |
| `DashboardDao` | `changes`, `roleTotals`, `dayTotals`, `recentActivity` |

**Converters** ([converters.dart](../lib/core/database/converters.dart)): `CodedEnumConverter` stores an enum's `code` string, and `EpochMsConverter` stores time as UTC epoch milliseconds.

**Changing the schema needs all of these:** a higher `schemaVersion`, a migration step, a new export in `drift_schemas/`, a migration test and an ADR. A destructive migration is never allowed.

---

## 9. Core value types

| Type | What to know |
|---|---|
| `Money` ([money.dart](../lib/core/money/money.dart)) | Integer **paise**. `tryParse("12.50")`, `fromPaise`, `+ − <`, `abs`, `isPositive`/`isZero`/`isNegative`, `sum`. Max `99,999,999,999` paise. Never use `double`. |
| `BusinessDate` | A calendar date in the shop's time zone, stored as an ISO string `yyyy-MM-dd`. `fromInstant(utc, location)`, `startUtc`, `endUtcExclusive`. |
| `Clock` | `nowUtc()`. The only place allowed to call `DateTime.now()`. Fake it in tests. |
| `IdGenerator` | `newId()` returns a UUID v7, which sorts by time. |
| `BalanceKind` | Turns a role + balance into words: `customerOwes`, `customerAdvance`, `youOweSupplier`, `supplierAdvance`, `settled`. A positive balance is the account's normal direction (ADR-016). |
| `Result<T>` | `Ok(value)` or `Err(failure)`, with `map` and `valueOrNull`. |
| `LoadState<T>` | `Loading`, `Loaded`, `LoadFailed`, used by screens that load data. |
| Enums ([ledger_enums.dart](../lib/core/domain/ledger_enums.dart)) | `PartyRole`, `PartyStatus`, `TransactionType` (14 types), `LedgerEntryKind`, `AllocationEventType`, `MoneyAccountType`, `PaymentMethod`, `MovementDirection`, `ReminderType/Status`, `BackupStatus`. The **code** is stored, never a translated label. |
| `AppLogger` | Redacts data. Log fixed text and codes only, never names, phones or amounts. |

---

## 10. Rules that are never broken (short list)

1. Money is integer paise (`Money`). No `double`.
2. Posted financial rows are append-only. A correction is a reversal plus a replacement.
3. A balance is always `SUM(amount_paise)` of ledger entries. It is never stored.
4. Customer and supplier accounts are never netted.
5. One business operation = one DB transaction with a unique `operation_id`.
6. Show success only after the commit returns.
7. A cash count never posts to the cash book.
8. No SQL outside `lib/core/database/`.
9. Domain code is plain Dart.
10. Every user-facing string lives in both `app_en.arb` and `app_te.arb`.
11. No customer or financial data in logs.
12. No secrets in SQLite, preferences, logs or source.
13. Make no claim V1 can't keep: no "Profit", no "GST", no "delivered".
14. No network. The release build has no `INTERNET` permission.

The full text is in [CLAUDE.md](../CLAUDE.md). The 14 accounting invariants and their tests are in [testing.md](engineering/testing.md).

---

## 11. Tests

| Folder | Covers |
|---|---|
| `test/architecture/` | Import/layer rules, no `double` in money code, no `print`/`DateTime.now()` |
| `test/core/` | Money, BusinessDate, BalanceKind, ContactText, failure mapping, logger, schema + triggers, theme contrast, widgets |
| `test/features/` | Drift repositories (in-memory DB), ledger posting/allocation, BLoCs, screens, domain values |
| `test/app/` | Full app flow, cubits and routes |
| `test/l10n/` | Same keys in the English and Telugu ARB files |
| `test/helpers/` | `createTestDatabase`, fake repositories, `pumpApp`, fakes |

Every financial write gets 3 tests: **success** (rows + balances), **rollback** (a late step fails, no rows left behind) and **idempotency** (the same `operation_id` twice posts once).

---

## 12. Commands

```powershell
flutter pub get
dart run build_runner build        # after editing a .drift file or a DAO
flutter gen-l10n                   # after editing an .arb file
dart format .
flutter analyze                    # must report no issues
flutter test
flutter test --coverage; dart run tool/check_coverage.dart
flutter build apk --debug
```

---

## 13. Using trail (codebase memory)

The code map is already built, so trail queries return `file:line` answers without reading whole files. In PowerShell, call **`trail.cmd`**: `trail.ps1` is blocked by the execution policy on this machine.

| You want to… | Run |
|---|---|
| Get oriented | `trail.cmd map` |
| Understand a flow | `trail.cmd ask "how is a payment allocated" --source` |
| See a file's API | `trail.cmd skeleton lib/features/ledger/data/drift_ledger_repository.dart` |
| Find every use of a name | `trail.cmd grep "operationId"` |
| Check what breaks if you change a symbol | `trail.cmd callers guard --depth 2` |
| Save a decision for the next person | `trail.cmd note --title "…"` (text on stdin) |
| Check a change against past learnings | `trail.cmd check` |

Hotspots (most-called code): `guard` (15 callers), `createTestDatabase` (9), `DriftPartyRepository._shop` (7), `showConfirmDialog` (6), `balanceColor` (5), `guardStream` (5), `configureDependencies` (4).

---

## 14. Where to look next

| Task | Read |
|---|---|
| Add or change a feature | `docs/product/01_PRD.md` (FR-*), `05_Screen_Wireframes.md` (WF-*), `07_Implementation_Backlog.md` (SK-*) |
| Touch money, ledger or payments | `docs/product/06_Drift_Database_Schema.md` §4, §5, §9 + `docs/engineering/testing.md` |
| Touch the database | `.claude/rules/database.md`, ADR-015, ADR-016, ADR-020 |
| Build a screen | `docs/engineering/design-system.md`, `.claude/rules/presentation.md` |
| Something not decided yet | `docs/engineering/open-decisions.md`, then `docs/adr/` |

**Order of work for a new feature:** domain + unit tests → data + in-memory DB tests → BLoC + state tests → page + widget tests → strings in both ARB files.
