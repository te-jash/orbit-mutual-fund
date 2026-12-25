# Orbit Mutual Fund — Personal Investment Tracker

A production-grade Flutter application implementing feature-based **Clean Architecture**, **`flutter_bloc` (BLoC + Cubit)** state management, **`GoRouter`** persistent bottom navigation, **`GetIt`** dependency injection, **`Dio`** REST integration with centralized error handling, **AES-256 encrypted Hive** offline caching, **`flutter_secure_storage`** token persistence, a **pure-Dart SIP & Lumpsum calculator engine**, and automated unit, BLoC, and widget tests.

---

## Demo Login Credentials

| Field | Value |
|---|---|
| **Username** | `demo.investor` |
| **Password** | `Demo@1234` |

Any other combination returns `"Invalid username or password"`, keeps the username, and clears the password field.

---

## Features Implemented

- **Authentication (`SCR-01`):** Trim/length/regex username validation, min-8-char password validation, obscured default with eye toggle, autocorrect/suggestions disabled, loading & duplicate-submission guard, keyboard `Next` / `Done` navigation, scroll-safe layout, secure session storage, stack replacement (`context.go('/home')`).
- **Main Shell & Navigation:** Exactly 3 tabs (**Home**, **Portfolio**, **Calculator**) using `StatefulShellRoute.indexedStack` with independent stacks, preserved scroll positions and calculator inputs, persistent bottom bar on nested screens, Android `PopScope` back handling, and re-tap-to-root (`NAV-05`).
- **Home Dashboard (`SCR-02`):** Concurrent independent loading of Portfolio Summary (`5.2`), Active SIPs (`5.7`), and Recent Transactions (`5.5`) with per-section Loading/Success/Empty/Error + Retry, pull-to-refresh reloading all three, interactive `fl_chart` performance area/line chart (current value vs. invested), privacy amount mask toggle, live light/dark theme toggle, reusable Quick Actions grid (`Coming soon` feedback), Asset Allocation doughnut chart (handles unknown categories safely), Active SIP carousel with `"Due soon"` badge and detail bottom sheet, and latest 5 transactions reusing the shared `TransactionTile`.
- **Transaction History (`SCR-03`):** Infinite scroll pagination (`pageSize: 10`, 20 total transactions) powered by `TransactionHistoryBloc` with `droppable()` pagination guard (zero duplicate concurrent requests), preserved rows with inline bottom Retry on page-2+ failures, full-screen error + Retry on page-1 failure, pull-to-refresh awaiting settled BLoC reload, empty state, and type/status filter chips.
- **Transaction Details (`SCR-04`):** Fetches `5.6` by `transactionId`, displays exact API charges & net amount (no client recalculation), handles `PENDING` (`"Awaiting allotment"` for null NAV/date/units) and `FAILED` (prominent failure reason box, zero net amount), hides null non-SIP fields, handles 404 not-found cleanly, renders vertical `statusHistory` timeline, includes copy-to-clipboard for Transaction ID, and offers a receipt summary share bottom sheet (`TXD-06`).
- **Portfolio (`SCR-05`):** Summary header (`5.3`), lazy `SliverList.builder` holdings list (`NFR 4.5`) with category/sub-category chip, folio, invested/current/returns, `"SIP active"` indicator, pull-to-refresh, empty/error states, and client-side sorting & category filtering.
- **Scheme Details (`SCR-06`):** Fetches `5.4` by `(schemeCode, folioNumber)`, renders scheme header + riskometer, My Holding metrics, conditional Active SIP card (hidden when `activeSip` is `null`), NAV trend sparkline, Fund Information, and 404 not-found state.
- **Returns Calculator (`SCR-07`):** Pure-Dart `ReturnsCalculator` (zero Flutter imports), independent SIP and Lumpsum inputs preserved across mode and tab switches, exact PDF ranges & defaults, inline validation hiding results whenever any input is invalid, live calculation updates (paired with synced sliders, doughnut breakdown chart, and expandable year-wise growth table), all 6 PDF reference test cases matched to the exact rupee, and verbatim disclaimer.
- **Theme, Accessibility & Localization-Readiness (`COM-06`):** Full light and dark modes (`ThemeMode.system` default + live toggle via `ThemeCubit`) backed by `ThemeExtension<AppSemanticColors>`, screen-reader `Semantics` on key cards, headers, live error regions, charts, and controls, plus centralized `AppStrings`.

---

## Architecture & Folder Structure

```text
orbit_mutual_fund/
├── assets/mock_api/                  # Consistent JSON fixtures (Sections 5.2–5.7)
├── docs/ARCHITECTURE.md              # Clean Architecture, Navigation, Data & BLoC Mermaid diagrams
├── lib/
│   ├── main.dart                     # Portrait lock & app bootstrap
│   ├── app/
│   │   ├── app.dart                  # MaterialApp.router, Theme, shell-scoped MultiBlocProvider
│   │   └── bootstrap.dart            # GetIt, encrypted Hive init, token expiry check, safe BlocObserver
│   ├── core/
│   │   ├── config/app_config.dart    # Environment config (--dart-define=APP_ENV=dev|staging|prod)
│   │   ├── constants/                # AppColors, AppStrings, ApiEndpoints, AppConstants
│   │   ├── di/injection_container.dart
│   │   ├── errors/failures.dart      # Sealed Failure hierarchy, ErrorMapper, Result<T>
│   │   ├── logging/app_logger.dart   # Safe metadata-only logger (debug/dev/staging only)
│   │   ├── network/                  # DioClient, MockApiInterceptor, MockErrorSimulator
│   │   ├── routing/                  # AppRouter (StatefulShellRoute.indexedStack), RouteNames
│   │   ├── storage/                  # SecureTokenStorage, EncryptedCacheManager (HiveAesCipher)
│   │   ├── theme/                    # AppTheme, AppSemanticColors, ThemeCubit (light/dark)
│   │   ├── utils/                    # AppFormatters, EnumMappers, JsonUtils, AppValidators
│   │   └── widgets/                  # PrimaryButton, SecondaryButton, CustomTextField, StatusBadge,
│   │                                 # SectionHeader, LoadingSkeleton, Empty/Error widgets, BottomNav
│   ├── features/
│   │   ├── authentication/           # data / domain / presentation (LoginCubit, LoginPage)
│   │   ├── home/                     # data / domain / presentation (3 independent Cubits + HomePage)
│   │   ├── transactions/             # data / domain / presentation (TransactionHistoryBloc + DetailsCubit)
│   │   ├── portfolio/                # data / domain / presentation (PortfolioCubit + PortfolioPage)
│   │   ├── scheme_details/           # data / domain / presentation (SchemeDetailsCubit + Page)
│   │   └── calculator/               # domain (pure Dart ReturnsCalculator) + presentation (CalculatorCubit)
│   └── shared/
│       ├── models/transaction_summary.dart
│       └── widgets/transaction_tile.dart
└── test/
    ├── unit/                         # Calculator ref cases, validators/formatters, repository & JSON tests
    ├── bloc/                         # LoginCubit, TransactionHistoryBloc, CalculatorCubit tests
    └── widget/                       # LoginPage & CalculatorPage widget tests
```

See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) for Mermaid diagrams covering:
1. Clean Architecture layering
2. Application navigation flow
3. API, repository, and encrypted cache data flow
4. BLoC/Cubit state management flow

---

## Key Engineering & Design Decisions

1. **State Management (`flutter_bloc` only):**
   - `Cubit` is used for straightforward request/state workflows (`LoginCubit`, `PortfolioSummaryCubit`, `ActiveSipsCubit`, `RecentTransactionsCubit`, `TransactionDetailsCubit`, `PortfolioCubit`, `SchemeDetailsCubit`, `CalculatorCubit`).
   - `Bloc` is used for event-driven pagination (`TransactionHistoryBloc`), combining `droppable()` (prevents duplicate page fetches) and `restartable()` (cancels stale refreshes/filter changes cleanly).
2. **Calculator Update Strategy (`CAL-04`):** Results update **live** on every valid input change (smoothly synced with sliders) and hide immediately whenever any input fails validation (`CAL-03`).
3. **Immutable Models without Codegen Friction:** Models use `Equatable` with explicit, defensive `fromJson` helpers (`JsonUtils`) so the repository compiles and runs immediately after `flutter pub get` without failing on missing `.g.dart` / `.freezed.dart` files, and safely rejects malformed payloads with `ParseFailure`.
4. **Offline Persistence & Security (`NFR 4.4`):**
   - Auth tokens, session expiry, and username live exclusively in `flutter_secure_storage` (Android `EncryptedSharedPreferences` / iOS Keychain).
   - Cached API JSON payloads live in a **Hive box encrypted with `HiveAesCipher`** using a 256-bit key generated via `Hive.generateSecureKey()` and stored in `flutter_secure_storage`.
   - Environment-aware `AppLogger` (via `AppConfig` and `--dart-define=APP_ENV=dev|staging|prod`) is active **only** in debug builds, `dev`, or `staging` — completely disabled in release `prod`. Even when enabled, HTTP and BLoC logs record metadata only (method, path, query keys, status code, duration, runtime type transitions) with regex redaction as defense in depth against accidental secret leakage.
5. **Formatting & Safe Enums (`COM-02`–`COM-04`):** All INR grouping, signed percentages, dates (`dd MMM yyyy`), 4-decimal NAVs, and 3-decimal units flow through `AppFormatters`. Unknown API enum values map safely to `"Other"`.

---

## Mock API Documentation

Requests pass through `DioClient` → `MockApiInterceptor` (base URL `https://mock.orbitmf.local/api/v1`) serving `assets/mock_api/*.json` with realistic async latency (550–800ms).

| Method | Endpoint | Query / Path Params | Fixture / Behavior |
|---|---|---|---|
| `POST` | `/auth/login` | JSON body `{ username, password }` | Validates `demo.investor` / `Demo@1234`; returns token + 24h expiry or `401` |
| `GET` | `/dashboard/summary` | — | `dashboard_summary.json` (`5.2`) |
| `GET` | `/sips/active` | — | `active_sips.json` (`5.7`, sorted by `nextInstalmentDate`) |
| `GET` | `/portfolio/holdings` | — | `portfolio_holdings.json` (`5.3`) |
| `GET` | `/schemes/:schemeCode` | `?folioNumber=...` | `scheme_details.json` (`5.4`); returns `404` if missing |
| `GET` | `/transactions` | `?page=1&pageSize=10&type=&status=` | `transaction_history.json` (`5.5`, 20 txns newest-first, paginated) |
| `GET` | `/transactions/:transactionId` | — | `transaction_details.json` (`5.6`); returns `404` if missing |

### Simulating Error Scenarios

`MockErrorSimulator` (registered in `GetIt`) supports deterministic failure injection globally or per endpoint:

- `MockErrorScenario.networkFailure` → `DioExceptionType.connectionError` (triggers encrypted Hive cache fallback when cached)
- `MockErrorScenario.timeout` → `DioExceptionType.receiveTimeout`
- `MockErrorScenario.serverError` → HTTP `500`
- `MockErrorScenario.invalidJson` → corrupted non-JSON payload (`ParseFailure`)
- `MockErrorScenario.emptyResponse` → valid empty payload
- `MockErrorScenario.paginationFailure` → HTTP `500` only for `page > 1` (verifies `TXN-03` preserved list + inline Retry)

---

## Setup, Run, Test & Build Instructions

> **Prerequisites:** Flutter stable **3.27+** (Dart SDK `>=3.4.0 <4.0.0`) with Android/iOS platform runners generated (`flutter create . --platforms=android,ios` if copying only `lib/`, `assets/`, `test/`, and `pubspec.yaml` into a fresh shell project).

```bash
# 1. Install dependencies
flutter pub get

# 2. Run static analyzer
flutter analyze

# 3. Run unit, BLoC, and widget tests
flutter test

# 4. Run on emulator / device (logging active in debug, dev, or staging; off in release prod)
flutter run --dart-define=APP_ENV=dev
flutter run --dart-define=APP_ENV=staging

# 5. Build release APK (Android)
flutter build apk --release --dart-define=APP_ENV=prod
```

---

## Verification & Known Limitations

- **Environment Constraint:** This project was authored in a workspace without the Flutter/Dart SDK installed. Therefore, `flutter pub get`, `flutter analyze`, `flutter test`, and `flutter build apk` have **not** been executed in this container and should be run locally after generating/attaching platform folders (`android/`, `ios/`).
- **Verified Automatically Here (via Node script):**
  - All 6 mock JSON fixtures parse cleanly and satisfy mathematical consistency (`₹5,10,273.22` current value, `₹4,45,000.00` invested, `₹65,273.22` returns, `100.00%` allocation, exact `±₹0.00` `units × currentNav = currentValue` alignment across all 4 holdings, 3 SIPs = `₹10,000.00/month`, 20 newest-first transactions with matching detail payloads and valid `PENDING`/`FAILED`/non-SIP null rules).
  - All 6 PDF calculator reference test cases match to the exact rupee.
  - Zero `package:flutter` imports exist inside `lib/features/calculator/domain/returns_calculator.dart`.
  - All internal `package:orbit_mutual_fund/...` imports resolve to real files on disk.
- **Minor Note:** All colors use `.withValues(alpha: ...)` for zero deprecation warnings on Flutter 3.27+. On Flutter 3.47+, `package:flutter/material.dart` emits non-blocking opt-in deprecation info hints pointing to the standalone `package:material_ui`; imports remain on `package:flutter/material.dart` for broad SDK and third-party package compatibility. The receipt share action uses a clipboard-backed bottom sheet to avoid extra native platform plugin dependencies.
