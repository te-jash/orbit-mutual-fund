# Orbit Mutual Fund — Architecture Diagrams

## 1. Clean Architecture Layering

```mermaid
flowchart TB
  subgraph Presentation["Presentation Layer"]
    UI["Pages & Reusable Widgets"]
    BLOC["BLoCs & Cubits (flutter_bloc)"]
  end

  subgraph Domain["Domain Layer (Pure Dart)"]
    ENT["Entities & Value Objects"]
    REPO_INT["Repository Contracts"]
    CALC["ReturnsCalculator Engine (No Flutter Imports)"]
  end

  subgraph Data["Data Layer"]
    REPO_IMPL["Repository Implementations"]
    DIO["DioClient + AuthHeaderInterceptor + MockApiInterceptor"]
    CACHE["EncryptedCacheManager (HiveAesCipher)"]
    SEC["SecureTokenStorage (flutter_secure_storage)"]
    ASSETS["Mock JSON Fixtures (assets/mock_api/)"]
  end

  UI --> BLOC
  BLOC --> REPO_INT
  BLOC --> CALC
  REPO_IMPL -. implements .-> REPO_INT
  REPO_IMPL --> DIO
  REPO_IMPL --> CACHE
  REPO_IMPL --> SEC
  DIO --> ASSETS
  CACHE --> SEC
  DIO --> ENT
```

## 2. Application Navigation Flow (`GoRouter` + `StatefulShellRoute.indexedStack`)

```mermaid
flowchart LR
  LOGIN["/login (SCR-01)\nOutside Shell"] -->|"context.go('/home')\n(Clears back stack)"| SHELL

  subgraph SHELL["Main Shell — Persistent BottomNavigationBar"]
    direction TB
    subgraph TAB0["Branch 0: Home"]
      HOME["/home (SCR-02)\nDashboard"] --> TXNH["/home/transactions (SCR-03)\nTransaction History"]
      HOME --> TXND["/home/transactions/:id (SCR-04)\nTransaction Details"]
      TXNH --> TXND
    end

    subgraph TAB1["Branch 1: Portfolio"]
      PORT["/portfolio (SCR-05)\nHoldings List"] --> SCH["/portfolio/schemes/:code?folioNumber=... (SCR-06)\nScheme Details"]
    end

    subgraph TAB2["Branch 2: Calculator"]
      CALC["/calculator (SCR-07)\nSIP / Lumpsum"]
    end
  end

  HOME -. "View Portfolio" .-> PORT
  HOME -. "Plan a SIP (empty SIPs)" .-> CALC
```

## 3. API, Repository & Encrypted Offline Cache Data Flow

```mermaid
sequenceDiagram
  participant UI as Home / Portfolio / Transactions UI
  participant BLoC as BLoC / Cubit
  participant Repo as RepositoryImpl
  participant Dio as Dio + MockApiInterceptor
  participant Cache as Encrypted Hive (AES-256)

  UI->>BLoC: load() / refresh()
  BLoC-->>UI: Loading State (Skeleton)
  BLoC->>Repo: getResource()
  Repo->>Dio: GET /api/v1/...
  alt Network Success (200)
    Dio-->>Repo: JSON payload
    Repo->>Repo: Defensive parse via JsonUtils
    Repo->>Cache: writeJson(sanitizedKey, envelope)
    Repo-->>BLoC: Success(data, isFromCache: false)
    BLoC-->>UI: Loaded State (or Empty)
  else Network / Timeout Failure
    Dio-->>Repo: DioException
    Repo->>Cache: readJson(sanitizedKey)
    alt Cache Hit
      Cache-->>Repo: CacheEntry(payload, savedAt)
      Repo-->>BLoC: Success(data, isFromCache: true)
      BLoC-->>UI: Loaded State + Offline Notice Banner
    else Cache Miss
      Repo-->>BLoC: Err(NetworkFailure / TimeoutFailure)
      BLoC-->>UI: Error State + Retry Button
    end
  end
```

## 4. BLoC / Cubit State Management Flow

```mermaid
flowchart LR
  subgraph Home["Home Dashboard (Concurrent Independent Sections)"]
    H1["PortfolioSummaryCubit\n(5.2 Summary + Perf + Allocation)"]
    H2["ActiveSipsCubit\n(5.7 Active SIPs)"]
    H3["RecentTransactionsCubit\n(5.5 Latest 5)"]
  end

  subgraph Txns["Transaction History (Event-Driven Pagination)"]
    E1["TransactionHistoryRequested\n(restartable)"] --> THB["TransactionHistoryBloc"]
    E2["TransactionNextPageRequested\n(droppable — no duplicates)"] --> THB
    E3["TransactionFilterChanged\n(restartable)"] --> THB
    THB --> S1["Loading -> Loaded / Empty / Error"]
    THB --> S2["LoadingMore -> Loaded / PaginationError\n(preserves loaded rows)"]
  end

  subgraph Other["Feature Cubits"]
    L["LoginCubit"]
    TD["TransactionDetailsCubit"]
    P["PortfolioCubit (client sort/filter)"]
    SD["SchemeDetailsCubit"]
    C["CalculatorCubit (independent SIP/Lumpsum)"]
  end
```
