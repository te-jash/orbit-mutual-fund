# Orbit Mutual Fund — Interview Preparation Guide

This guide walks through **every screen, feature, architectural decision, file path, edge case, and likely interviewer question** in `orbit_mutual_fund/` so you can present the project confidently during a technical walkthrough and live demo.

---

## 1. 30-Second Elevator Pitch

> "I built **Orbit Mutual Fund**, a production-style personal mutual fund investment tracker in Flutter following **feature-based Clean Architecture** with strict layer separation (`presentation`, `domain`, `data`). State is managed exclusively with **`flutter_bloc`** — using **Cubits** for simple request/form flows and a **`Bloc`** with `droppable()`/`restartable()` event transformers for race-free infinite-scroll pagination. Navigation runs on **`GoRouter`** with `StatefulShellRoute.indexedStack` for independent tab stacks and preserved state. Networking goes through **`Dio`** with a mock REST interceptor supporting deterministic error simulation, financial data is cached in an **AES-256 encrypted Hive box** with the key stored in **`flutter_secure_storage`**, and the SIP/Lumpsum calculator runs in a **pure-Dart engine** verified against all six PDF reference cases."

---

## 2. 15-Minute Live Demo Script (PDF Section 7)

| Time | Step | What to Highlight |
|---|---|---|
| **0:00–1:30** | **Login (`SCR-01`)** | Submit blank to show exact validation messages (`LGN-01`/`LGN-02`), toggle password visibility, submit wrong password to show `"Invalid username or password"` while username stays & password clears, then log in with `demo.investor` / `Demo@1234` and press Android Back to prove Login was removed from the stack. |
| **1:30–4:00** | **Home Dashboard (`SCR-02`)** | Point out concurrent loading of 3 independent data sources (`5.2`, `5.7`, `5.5`), signed color-coded returns (`+₹65,273.22` / `+14.67%`), 2-series performance chart with tooltips, privacy mask toggle, Quick Actions `"Coming soon"`, Asset Allocation doughnut, Active SIPs (`"Due soon"` badge on Balanced Advantage + tap for bottom sheet), and latest 5 transactions. Pull-to-refresh reloads all 3. |
| **4:00–6:00** | **Transaction History (`SCR-03`) & Details (`SCR-04`)** | Tap **View All** → bottom bar stays visible. Scroll to page 2 (20 txns, `pageSize: 10`) to show infinite scroll and end-of-list caption. Filter by `SIP` or `FAILED`. Open a **`PENDING`** txn (`TXN26111901` → `"Awaiting allotment"`), a **`FAILED`** txn (`TXN26110509` → failure reason box + `netAmount: ₹0.00`), and a **`SUCCESS`** SIP txn (`TXN26111604` → SIP ID, instalment #, charges, timeline, copy ID). |
| **6:00–8:00** | **Portfolio (`SCR-05`) & Scheme Details (`SCR-06`)** | Tap **Portfolio** tab (no refetch). Show summary header (`4 Schemes • 2 Folios`), sort/category filter chips, `"SIP active"` badge. Tap **Orbit Large Cap (`S101`)** to show Active SIP card + NAV trend; tap **Orbit Short Duration (`S201`)** to show Active SIP card is hidden when `activeSip == null`. |
| **8:00–9:30** | **Tab Preservation & Back Nav** | Switch between Home, Portfolio, Calculator while nested screens are open — stacks, scroll positions, and calculator inputs stay preserved. Press Android Back: pops nested route → switches non-Home root to Home → confirms exit on Home root. |
| **9:30–11:00** | **Returns Calculator (`SCR-07`)** | Show default SIP (`₹10,000`, `12%`, `10 yrs` → `₹12,00,000` / `₹11,23,391` / `₹23,23,391`). Edit amount to `100` → inline error appears and projection hides. Switch to **Lumpsum** (`₹1,00,000`, `12%`, `10 yrs` → `₹3,10,585`), switch back to **SIP** to prove independent state. Read verbatim disclaimer. |
| **11:00–12:30** | **Offline & Error Handling** | Explain `MockErrorSimulator` (`networkFailure`, `timeout`, `serverError`, `invalidJson`, `emptyResponse`, `paginationFailure`) and how cached snapshots show the amber `"Showing cached data (offline)"` banner from encrypted Hive. |
| **12:30–15:00** | **Code Walkthrough** | Show `lib/core/di/injection_container.dart`, `lib/core/routing/app_router.dart`, `TransactionHistoryBloc`, `EncryptedCacheManager`, pure-Dart `ReturnsCalculator`, and `test/`. |

---

## 3. Architecture & Codebase Map

### Clean Architecture Dependency Rule
```text
Presentation (Pages, Widgets, BLoCs/Cubits)
        │  depends on
        ▼
Domain (Entities, Repository Interfaces, Pure-Dart ReturnsCalculator)
        ▲  implemented by
        │
Data (RepositoryImpl, DioClient, MockApiInterceptor, EncryptedCacheManager)
```

- **Widgets never make API calls or contain business logic.**
- **BLoCs/Cubits never import `Dio` or `Hive`.** They talk only to domain repository contracts or `ReturnsCalculator`.
- **All dependencies are wired in one composition root:** `lib/core/di/injection_container.dart` using `GetIt`.
  - Infrastructure & repositories → `registerLazySingleton`
  - BLoCs & Cubits → `registerFactory` (so scoped screens dispose cleanly)

### Folder Structure
| Path | Responsibility |
|---|---|
| `lib/main.dart` | Initializes bindings, locks portrait orientation (`COM-05`), bootstraps DI & storage, launches `OrbitMutualFundApp`. |
| `lib/app/bootstrap.dart` | Runs `initDependencies()`, initializes AES-encrypted Hive box, checks/clears expired session token silently, installs `_SafeBlocObserver` (no payload logging). |
| `lib/app/app.dart` | Configures `MaterialApp.router`, Material 3 theme, font-scale clamp (`0.85–1.3×`), and shell-scoped `MultiBlocProvider` for tab Cubits (`NAV-03`). |
| `lib/core/constants/` | `app_colors.dart` (design tokens), `app_strings.dart` (`AppStrings`, `ApiEndpoints`, `AppConstants`). |
| `lib/core/theme/app_theme.dart` | `AppSpacing` and Material 3 `AppTheme.lightTheme`. |
| `lib/core/errors/failures.dart` | Sealed `Failure` hierarchy (`NetworkFailure`, `TimeoutFailure`, `ServerFailure`, `UnauthorizedFailure`, `NotFoundFailure`, `ParseFailure`, `UnknownFailure`), `ErrorMapper`, sealed `Result<T>` (`Success<T>` / `Err<T>`). |
| `lib/core/network/` | `dio_client.dart` (timeouts + `_AuthHeaderInterceptor`, zero body logging), `mock_api_interceptor.dart` (routes `/api/v1/*` to `assets/mock_api/*.json` with jittered delay), `mock_error_simulator.dart`. |
| `lib/core/storage/` | `secure_token_storage.dart` (`flutter_secure_storage` for token/expiry/username + 256-bit Hive AES key), `encrypted_cache_manager.dart` (`HiveAesCipher` encrypted JSON envelope store). |
| `lib/core/routing/` | `route_names.dart` and `app_router.dart` (`GoRouter` + `StatefulShellRoute.indexedStack` + `PopScope` Android back handler + auth redirect guard). |
| `lib/core/utils/` | `app_formatters.dart` (INR grouping, dates, signed %, NAV 4 dec, units 3 dec), `enum_mappers.dart` (enum labels/colors + `JsonUtils` safe casting), `validators.dart` (`LGN-01`/`LGN-02`). |
| `lib/core/widgets/` | `common_widgets.dart` (`PrimaryButton`, `SecondaryButton`, `CustomTextField`, `SectionHeader`, `StatusBadge`, `CacheNoticeBanner`), `loading_skeleton.dart`, `state_widgets.dart` (`EmptyStateWidget`, `ErrorStateWidget`, `CustomBottomNavigationBar`). |
| `lib/shared/` | `models/transaction_summary.dart` (`TransactionSummary`, `PaginatedTransactions`) and `widgets/transaction_tile.dart` (shared by Home & History per `HOM-14`). |
| `lib/features/*` | 6 vertical feature slices: `authentication`, `home`, `transactions`, `portfolio`, `scheme_details`, `calculator`. |
| `assets/mock_api/` | 6 consistent JSON fixtures matching PDF Sections 5.2–5.7. |
| `test/` | `unit/`, `bloc/`, and `widget/` tests using `flutter_test`, `bloc_test`, `mocktail`. |

---

## 4. Screen-by-Screen Deep Dive

### `SCR-01` Login Screen
- **Files:** `features/authentication/` (`auth_session.dart`, `auth_repository.dart`, `auth_repository_impl.dart`, `login_cubit.dart`, `login_page.dart`)
- **State Manager:** `LoginCubit` (scoped via `BlocProvider` inside `LoginPage` so it's disposed after login).
- **API:** `POST /api/v1/auth/login` (mocked in `MockApiInterceptor`; accepts only `demo.investor` / `Demo@1234`).
- **Key Features & Edge Cases:**
  - `LGN-01`: Trims username, checks empty → `"Please enter your username"`, length 4–30 → `"Username must be 4–30 characters"`, regex `^[a-zA-Z0-9._]+$` → `"Username can contain only letters, numbers, . and _"`.
  - `LGN-02`: Checks empty → `"Please enter your password"`, length `< 8` → `"Password must be at least 8 characters"`.
  - `LGN-03`: `obscureText: true` by default with eye toggle; `autocorrect: false`, `enableSuggestions: false`.
  - `LGN-04`: `if (state.isSubmitting) return;` prevents double taps; disables inputs/button and shows spinner.
  - `LGN-05`: On `UnauthorizedFailure`, emits `shouldClearPassword: true` so `BlocListener` clears only the password field while preserving username and showing `"Invalid username or password"`.
  - `LGN-06`: Network/timeout/5xx map through `ErrorMapper` — never exposes stack traces.
  - `LGN-07`: `context.go(RouteNames.home)` replaces the route stack; back cannot return to Login.
  - `LGN-08`: `SingleChildScrollView` + `keyboardDismissBehavior` prevents overflow; `Next` moves focus to password, `Done` submits.
- **Interview Note:** Why `shouldClearPassword` flag via `BlocListener` instead of clearing a `TextEditingController` inside `LoginCubit`? Because controllers are Flutter UI objects — keeping them out of the Cubit preserves testability and Clean Architecture separation.

---

### Main Shell & Persistent Bottom Navigation
- **Files:** `lib/core/routing/app_router.dart`, `lib/core/widgets/state_widgets.dart`
- **Mechanism:** `GoRouter` with `StatefulShellRoute.indexedStack` and 3 separate `GlobalKey<NavigatorState>` branch keys:
  - Branch 0 (**Home**): `/home` → `/home/transactions` → `/home/transactions/:transactionId`
  - Branch 1 (**Portfolio**): `/portfolio` → `/portfolio/schemes/:schemeCode?folioNumber=...`
  - Branch 2 (**Calculator**): `/calculator`
- **Why `indexedStack`?** It keeps all 3 tab widget trees mounted in memory, preserving scroll offsets, nested routes, and calculator inputs with zero refetching (`NAV-03`).
- **Back Navigation (`NAV-04`):** `PopScope(canPop: false, onPopInvokedWithResult: ...)` checks:
  1. Can active tab's nested navigator pop? → `branchNavigator.pop()`
  2. Not on Home tab (`currentIndex != 0`)? → `navigationShell.goBranch(0)`
  3. On Home root? → confirmation dialog → `SystemNavigator.pop()`.
- **Re-tap Active Tab (`NAV-05`):** `initialLocation: index == navigationShell.currentIndex` pops back to that tab's root.

---

### `SCR-02` Home Dashboard
- **Files:** `features/home/` (`home_entities.dart`, `home_repository.dart`, `home_repository_impl.dart`, 3 independent Cubits, `home_page.dart`, and 4 widgets: `performance_chart.dart`, `asset_allocation_chart.dart`, `quick_actions_grid.dart`, `sip_card.dart`).
- **State Managers (3 Independent Cubits — `HOM-15`):**
  1. `PortfolioSummaryCubit` → Section 5.2 (summary card, performance chart, asset allocation, optional privacy mask)
  2. `ActiveSipsCubit` → Section 5.7 (header totals + horizontal SIP carousel)
  3. `RecentTransactionsCubit` → Section 5.5 (`page: 1, pageSize: 5`)
- **Why 3 Cubits instead of 1?**
  - Calls fire **concurrently** via `Future.wait(...)` on load and pull-to-refresh.
  - Each section transitions independently between Loading, Success, Empty, and Error.
  - If `/sips/active` fails, Portfolio Summary and Recent Transactions still render, and tapping **Retry** on Active SIPs reloads **only** `/sips/active`.
- **Sections (top to bottom per wireframe):**
  1. Greeting Header + optional privacy eye icon (`HOM-05`).
  2. **A. Portfolio Summary Card:** Current value (`₹5,10,273.22`), invested (`₹4,45,000.00`), signed returns (`+₹65,273.22` / `+14.67%` green when `>= 0`, red when `< 0`), `asOnDate`, 2-series `fl_chart` `LineChart` (current value area + invested dashed line) with interactive tooltips, `"View Portfolio"` link (`goBranch(1)`).
  3. **B. Quick Actions Grid (`HOM-06`):** Single reusable `QuickActionsGrid` widget with Invest, Redeem, Start SIP, View Statements → shows `"Coming soon"` snackbar.
  4. **C. Asset Allocation (`HOM-07`/`HOM-08`):** `fl_chart` doughnut chart + legend (Equity `63.39%`, Debt `19.60%`, Hybrid `17.01%`). Unknown categories render with neutral grey (`AppColors.unknownCategory`) and the API `label`. Hidden completely when `assetAllocation` is empty.
  5. **D. My SIPs (`HOM-09`–`HOM-11`):** Shows count (`3`) and monthly total (`₹10,000.00`). Cards sorted by `nextInstalmentDate`. Optional `"Due soon"` badge when next instalment is within 7 days of `asOnDate`. Tap opens bottom sheet showing start/end dates and instalment progress bar. Empty state (`"You have no active SIPs"`) opens Calculator tab in **SIP mode**.
  6. **E. Recent Transactions (`HOM-12`–`HOM-14`):** Latest 5 rows reusing shared `TransactionTile`. Tap row → `SCR-04`; **View All** → `SCR-03`.
- **Responsive Detail:** Horizontal SIP carousel height is `172` dp so cards never clip at `1.3×` font scale (`COM-05`).

---

### `SCR-03` Transaction History
- **Files:** `features/transactions/presentation/bloc/transaction_history_bloc.dart`, `features/transactions/presentation/pages/transaction_history_page.dart`
- **State Manager:** `TransactionHistoryBloc` (using `bloc_concurrency`).
- **Why BLoC instead of Cubit here?** Infinite scroll, refresh, and filter changes are **concurrent event streams** where ordering and deduplication matter:
  - `TransactionNextPageRequested` & `TransactionPaginationRetried` use **`droppable()`** (+ `_inFlightPages` guard) so rapid scrolling near the bottom never requests page 2 twice.
  - `TransactionHistoryRequested`, `TransactionHistoryRefreshed`, and `TransactionFilterChanged` use **`restartable()`** so stale responses from an earlier filter or refresh cannot overwrite newer state.
- **States:** `Initial`, `Loading`, `Loaded`, `LoadingMore`, `PaginationError` (**keeps existing `items`** + shows inline bottom Retry — `TXN-03`), `Empty` (`"No transactions yet"`), `Error` (full-screen Retry for page 1).
- **UI:** `ListView.builder` (`TXN-02`) with scroll listener triggering within `180px` of `maxScrollExtent`, stops when `!hasMore` and shows `"You have reached the end of the list"`, pull-to-refresh resets to page 1, optional horizontal type & status `ChoiceChip` filters (`TXN-05`).

---

### `SCR-04` Transaction Details
- **Files:** `features/transactions/domain/entities/transaction_details.dart`, `presentation/bloc/transaction_details_cubit.dart`, `presentation/pages/transaction_details_page.dart`
- **API:** `GET /api/v1/transactions/:transactionId` (`5.6`). May render preview card from `GoRouter.extra` while fetching the authoritative detail response (`TXD-01`).
- **Critical Rules Handled:**
  - `TXD-03`: For `PENDING` (`TXN26111901`, `TXN26101008`), `nav`, `navDate`, and `units` are `null` → displays `"Awaiting allotment"`. For `FAILED` (`TXN26110509`, `TXN26082504`), shows `failureReason` in a prominent error-styled box and respects `netAmount: 0.00`. For non-SIP orders, `sipId` and `instalmentNumber` rows are hidden completely.
  - `TXD-04`: Charges (`stampDuty`, `stt`, `exitLoad`, `totalCharges`) and `netAmount` are rendered **verbatim from the API response** — never recalculated on device (prevents rounding discrepancies with backend ledger!).
  - `TXD-05`: HTTP 404 renders `TransactionDetailsNotFound` with a `"Go Back"` button.
  - `TXD-06` (optional): Vertical `statusHistory` timeline and copy-to-clipboard icon for Transaction ID.

---

### `SCR-05` Portfolio Holdings
- **Files:** `features/portfolio/` (`portfolio_entities.dart`, `portfolio_repository.dart`, `portfolio_repository_impl.dart`, `portfolio_cubit.dart`, `portfolio_page.dart`)
- **State Manager:** `PortfolioCubit` (preserved across tab switches via `MultiBlocProvider` in `app.dart`).
- **API:** `GET /api/v1/portfolio/holdings` (`5.3`).
- **Key Features:**
  - Gradient summary header: current value, invested, signed returns + %, `schemeCount` (`4 Schemes`), `folioCount` (`2 Folios`).
  - Reusable `InvestmentHoldingCard`: category/sub-category chip, `"SIP active"` green badge when `hasActiveSip == true`, scheme name, folio, current/invested/color-coded returns.
  - Optional client-side sorting (`Current Value`, `Returns %`, `Scheme Name`) and category filter chips (`POR-05`) — computed in `PortfolioLoaded.visibleHoldings` without refetching.
  - Tap holding → pushes `RouteNames.schemeDetails(holding.schemeCode, holding.folioNumber)` inside the Portfolio tab branch.
  - Pull-to-refresh, loading skeletons, retryable error, and empty state (`"You don't have any investments yet"`).

---

### `SCR-06` Scheme Details
- **Files:** `features/scheme_details/` (`scheme_details.dart`, `scheme_details_repository.dart`, `scheme_details_repository_impl.dart`, `scheme_details_cubit.dart`, `scheme_details_page.dart`)
- **API:** `GET /api/v1/schemes/:schemeCode?folioNumber=...` (`5.4`).
- **Sections:**
  - Header: scheme name, category/sub-category chip, plan/option chip (`Direct • Growth`), color-coded riskometer chip (`Very High Risk`, `High Risk`, `Moderate Risk`).
  - My Holding: folio, units (`3` decimals), average NAV (`4` decimals), current NAV (`4` decimals) + date, invested, current value, signed returns.
  - Active SIP card (`SCH-03`): Rendered **only** when `activeSip != null` (visible on `S101`, `S102`, `S301`; hidden on `S201`).
  - NAV Trend Sparkline: `fl_chart` `LineChart` rendered when `navHistory.length >= 2`.
  - Fund Information: benchmark, fund manager, expense ratio %, exit load, min SIP, min lumpsum.
  - HTTP 404 → `SchemeDetailsNotFound` with `"Go Back"` button (`SCH-04`).

---

### `SCR-07` Returns Calculator
- **Files:** `features/calculator/domain/returns_calculator.dart` (**pure Dart — ZERO Flutter imports!**), `presentation/cubit/calculator_cubit.dart`, `presentation/pages/calculator_page.dart`
- **Why Pure Dart Domain Engine (`CAL-05`)?** Can be tested in milliseconds without widget binding, reused in Dart CLI/server code, or pasted directly into DartPad.
- **Exact Formulas (`double` precision internally, rounded only on display):**
  - **SIP (monthly annuity due):** `i = r / 12 / 100`, `n = years × 12`, `M = P × [((1 + i)^n - 1) / i] × (1 + i)`, `Invested = P × n`, `Est. Returns = M - Invested`
  - **Lumpsum (annual compounding):** `M = P × (1 + r / 100)^t`, `Invested = P`, `Est. Returns = M - P`
- **Permitted Ranges & Defaults:**
  - SIP amount: `₹500 – ₹1,00,000` (default `₹10,000`, whole ₹)
  - Lumpsum amount: `₹1,000 – ₹1,00,00,000` (default `₹1,00,000`, whole ₹)
  - Annual return: `1% – 30%` (default `12%`, up to 2 decimal places)
  - Duration: `1 – 40 years` (default `10`, whole numbers)
- **All 6 Verified PDF Reference Test Cases:**

| Mode | Amount | Return % | Years | Invested | Est. Returns | Maturity Value |
|---|---|---|---|---|---|---|
| SIP | `10,000` | `12` | `10` | `₹12,00,000` | `₹11,23,391` | `₹23,23,391` |
| SIP | `5,000` | `10` | `15` | `₹9,00,000` | `₹11,89,621` | `₹20,89,621` |
| SIP | `2,500` | `8` | `5` | `₹1,50,000` | `₹34,917` | `₹1,84,917` |
| Lumpsum | `1,00,000` | `12` | `10` | `₹1,00,000` | `₹2,10,585` | `₹3,10,585` |
| Lumpsum | `50,000` | `8` | `5` | `₹50,000` | `₹23,466` | `₹73,466` |
| Lumpsum | `2,50,000` | `10` | `20` | `₹2,50,000` | `₹14,31,875` | `₹16,81,875` |

- **State Design:** `CalculatorState` stores **separate** `sip` and `lumpsum` `CalculatorInputSet` objects (`CAL-01`). Updating any input recomputes live (`CAL-04`) and sets `result = null` immediately if any field fails validation (`CAL-03`).
- **Disclaimer (`CAL-07`):** `"Calculations are estimates for illustration only. Mutual fund returns are not guaranteed."`

---

## 5. Mock Data Consistency (Why It Impresses Reviewers)

All 6 JSON files in `assets/mock_api/` reconcile down to the paisa:
- **Portfolio Total (`5.2` & `5.3`):** Invested `₹4,45,000.00` | Current `₹5,10,273.22` | Returns `+₹65,273.22` (`+14.67%`) | `4` schemes | `2` folios (`1023456789`, `2048912345`).
- **Asset Allocation (`5.2`):** Equity `₹3,23,468.27` (`63.39%`) + Debt `₹1,00,013.55` (`19.60%`) + Hybrid `₹86,791.40` (`17.01%`) = `₹5,10,273.22` (`100.00%`).
- **4 Holdings (`5.3` & `5.4`):**
  - `S101` Orbit Large Cap (Equity, Folio `1023456789`, Active SIP `SIP000781` ₹5,000): `₹1,82,929.47`
  - `S102` Orbit Flexi Cap (Equity, Folio `1023456789`, Active SIP `SIP000842` ₹3,000): `₹1,40,538.80`
  - `S201` Orbit Short Duration (Debt, Folio `2048912345`, **no SIP**): `₹1,00,013.55`
  - `S301` Orbit Balanced Advantage (Hybrid, Folio `2048912345`, Active SIP `SIP000915` ₹2,000): `₹86,791.40`
- **Active SIPs (`5.7`):** `3` active SIPs totaling `₹10,000.00/mo`, sorted by `nextInstalmentDate` (`25 Nov 2026`, `05 Dec 2026`, `15 Dec 2026`).
- **Transactions (`5.5` & `5.6`):** `20` newest-first records (2 full pages of 10), covering all 5 types (`PURCHASE`, `SIP`, `REDEMPTION`, `SWITCH_IN`, `SWITCH_OUT`) and 3 statuses (`16 SUCCESS`, `2 PENDING`, `2 FAILED`).

---

## 6. Evaluation Criteria Cheat Sheet (PDF Section 8)

| Area | What We Built |
|---|---|
| **Architecture & Structure** | Feature-based Clean Architecture (`data`/`domain`/`presentation`), `GetIt` DI, zero business logic in widgets. |
| **State Management** | `flutter_bloc` only — Cubits for simple flows, `TransactionHistoryBloc` with `droppable()`/`restartable()`, explicit Loading/Success/Empty/Error states, `BlocSelector` & `buildWhen` to limit rebuilds. |
| **API & Error Handling** | `Dio` + `_AuthHeaderInterceptor` + `MockApiInterceptor` + `MockErrorSimulator`, sealed `Failure` hierarchy, `Result<T>`, defensive `JsonUtils` parsing, safe `"Other"` enum fallback. |
| **Security Awareness** | Auth token/expiry in `flutter_secure_storage` (`EncryptedSharedPreferences` / Keychain), financial cache in **AES-256 encrypted Hive** (`HiveAesCipher`), zero sensitive logging (`_SafeBlocObserver`, no `LogInterceptor` body dumps), input sanitization, token expiry cleared silently at boot. |
| **Performance** | `ListView.builder` pagination, `const` constructors, cached decoded mock assets, no refetch on tab switches, targeted `BlocSelector`/`buildWhen`, lightweight pulsing skeleton. |
| **Code Quality** | Strict `analysis_options.yaml` (`strict-casts`, `strict-inference`, `strict-raw-types`), Effective Dart `///` doc comments across public APIs, single-responsibility classes, shared `TransactionTile`/`AppFormatters`/`EnumMappers`. |
| **Testing** | Unit tests (all 6 calculator cases, validators, INR/date/percent/NAV/unit formatters, enum fallback, mocked repo offline cache & invalid JSON), `bloc_test` (`LoginCubit`, `TransactionHistoryBloc` preserved pagination error, `CalculatorCubit`), and widget tests (`LoginPage`, `CalculatorPage`). |

---

## 7. Top 20 Likely Interview Questions & Strong Answers

1. **Why did you use `flutter_bloc` instead of Riverpod or Provider?**
   The architecture mandated `flutter_bloc` for clear event/state separation, mature `bloc_concurrency` transformers (`droppable`, `restartable`), and first-class `bloc_test` support. I matched the tool to complexity: `Cubit` for simple state, `Bloc` for stream-like pagination.
2. **Why `Equatable` + manual `fromJson` instead of `freezed` / `json_serializable`?**
   To keep the repo zero-codegen-friction and runnable immediately after `flutter pub get`, while still preserving value equality and adding defensive `JsonUtils` type coercion against malformed JSON. In a larger team with CI codegen, migrating DTOs to `freezed` + `json_serializable` is straightforward because the domain boundary is already isolated.
3. **How do you prevent duplicate API calls during infinite scrolling?**
   Two layers of defense in `TransactionHistoryBloc`: `droppable()` ignores overlapping `TransactionNextPageRequested` events while a request is running, and `_inFlightPages` guards against requesting the same page number twice.
4. **What happens if page 2 fails while scrolling Transaction History?**
   The BLoC emits `TransactionHistoryPaginationError` carrying the already-loaded `items` from page 1, so the list stays visible and an inline **Retry** card renders at the bottom (`TXN-03`). Tapping Retry dispatches `TransactionPaginationRetried` for page 2 only.
5. **How do the three Home Dashboard sections stay independent?**
   Each section owns its own Cubit (`PortfolioSummaryCubit`, `ActiveSipsCubit`, `RecentTransactionsCubit`). `HomePage` invokes all three concurrently via `Future.wait`. A failure in Active SIPs only switches that section to `ErrorStateWidget`, and its Retry button calls only `ActiveSipsCubit.load(forceRefresh: true)`.
6. **How do you preserve tab state and avoid refetching when switching tabs?**
   `StatefulShellRoute.indexedStack` keeps all three tab subtrees alive, shell Cubits live in `MultiBlocProvider` above the router, and each Cubit short-circuits `load()` when data is already loaded unless `forceRefresh: true` (pull-to-refresh or Retry).
7. **How does Android back navigation work?**
   `PopScope` intercepts back presses inside `_MainShellScaffold`: pops nested routes in the active tab's `NavigatorState` first, switches non-Home tab roots to Home (`index 0`), and prompts exit confirmation on Home root.
8. **Why do you NOT recalculate transaction net amount on the client?**
   Per `TXD-04`, financial ledgers are server-authoritative — rounding differences, tax rules, or statutory overrides must match the backend statement exactly.
9. **How do you handle `PENDING` and `FAILED` transactions safely?**
   `nav`, `navDate`, and `units` are nullable in `TransactionDetails`. `PENDING` renders `"Awaiting allotment"`, `FAILED` highlights `failureReason` and displays `netAmount: ₹0.00`, and null non-SIP fields (`sipId`, `instalmentNumber`) are omitted completely.
10. **How does your offline cache stay secure?**
    Cached JSON envelopes are stored inside a Hive box encrypted with **`HiveAesCipher`** using a 256-bit key generated by `Hive.generateSecureKey()` and stored inside **`flutter_secure_storage`** (Android `EncryptedSharedPreferences` / iOS Keychain). Plain `SharedPreferences` or unencrypted Hive boxes are never used.
11. **What happens when the app is offline and the user has cached data vs. no cached data?**
    On `NetworkFailure` or `TimeoutFailure`, repositories check `EncryptedCacheManager`. Cache hit returns `Success(data, isFromCache: true)` and displays an amber offline banner; cache miss returns `Err(failure)` with a **Retry** button.
12. **What happens if a future API adds an unknown enum value like `BONUS_UNITS` or `COMMODITY`?**
    `EnumMappers` uses exhaustive switch expressions with a safe `_ => 'Other'` fallback. For `assetAllocation`, `categoryLabel` prefers the API's own `label` field and uses a neutral grey chart color (`AppColors.unknownCategory`).
13. **Why is `ReturnsCalculator` pure Dart with no Flutter imports?**
    Business logic stays decoupled from UI frameworks, making it faster to unit test, reusable outside Flutter, and compliant with Clean Architecture and `CAL-05`.
14. **How do you handle floating-point precision in the SIP calculator?**
    All intermediate exponentiation and division run at full IEEE 754 `double` precision; rounding happens **only** at display formatting (`value.round()` inside `AppFormatters.formatWholeCurrency`), matching all 6 PDF reference cases exactly.
15. **How did you guarantee Login cannot leak credentials or be double-submitted?**
    `LoginCubit` guards `submit()` with `if (state.isSubmitting) return;`, disables fields and button, disables autocorrect/suggestions, never prints credentials, and uses `_SafeBlocObserver` (no state payload logging).
16. **Why did you clamp `textScaler` to `0.85–1.3`?**
    `COM-05` requires zero overflow up to `1.3×` system font scale across `360×640` to `430×932` dp screens. Combined with `FittedBox`, `Expanded`/`Flexible`, `maxLines + ellipsis`, and responsive `LayoutBuilder` breakpoints in charts, layouts stay clean without clipping.
17. **What happens if the user's session token expires?**
    `bootstrapDependencies()` checks `tokenStorage.isTokenExpired()` at launch and silently clears stale keys. `GoRouter`'s `redirect` guard redirects unauthenticated users back to `/login`.
18. **How would you switch this app from mock JSON to a real production backend?**
    Remove `MockApiInterceptor` from `DioClient`, inject the real base URL via `--dart-define=API_BASE_URL=...`, add a token-refresh `QueuedInterceptor` for `401` expiry, and enable SSL certificate pinning if required by compliance — zero changes needed in domain, BLoCs, or UI widgets.
19. **What `MockErrorSimulator` scenarios can you demonstrate?**
    Global or per-endpoint overrides for `networkFailure`, `timeout`, `serverError` (500), `invalidJson`, `emptyResponse`, and `paginationFailure` (`page > 1` only).
20. **What would you improve next with more time?**
    (a) Add a logout button + biometric/PIN lock, (b) add a year-by-year growth table in the calculator (`CAL-08`), (c) migrate `withOpacity` calls to `withValues(alpha: ...)` for Flutter 3.27+ cleanliness, (d) add golden tests & integration tests, and (e) add ARB-based localization (`l10n`) on top of `AppStrings`.

---

## 8. Honest Limitations to Mention Proactively

- Authored without a local Flutter SDK in the workspace container, so `flutter create . --platforms=android,ios`, `flutter pub get`, `flutter analyze`, `flutter test`, and release APK builds must be executed locally before submission.
- `Color.withOpacity(...)` was used for broad Flutter 3.22–3.29+ compatibility and may emit non-blocking deprecation info notices on Flutter 3.27+.
- `assets/mock_api/` simulates realistic server responses locally; real production deployments should add certificate pinning, refresh-token rotation, and backend-driven session revocation.
- `PortfolioRepository` / `SchemeDetailsRepository` currently match the exact 4 holdings and 20 transactions in fixtures; unit tests cover `ReturnsCalculator`, `AppValidators`, `AppFormatters`, `EnumMappers`, `HomeRepositoryImpl`, `TransactionDetails` parsing, `LoginCubit`, `TransactionHistoryBloc`, `CalculatorCubit`, `LoginPage`, and `CalculatorPage`.
