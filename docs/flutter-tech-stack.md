# Qurafy — Flutter Tech Stack & Architecture Specification

Dokumen spesifikasi teknis, standar arsitektur Clean Architecture, state management **BLoC**, dependency injection otomatis via **Injectable**, multi-environment configuration (UAT & PROD), networking, dan pemetaan terhadap `docs/api-contract.md`.

---

## 1. Core Tech Stack Matrix

| Kategori | Paket / Teknologi | Versi Target | Alasan / Peruntukan |
|---|---|---|---|
| **Framework** | Flutter / Dart SDK | `^3.13.2` / `^3.0.0` | Mobile cross-platform (iOS, Android) |
| **State Management** | `flutter_bloc`, `bloc`, `equatable` | `^8.1.3`, `^8.1.2`, `^2.0.5` | Predictable event-driven state machine, pemisahan UI & business logic |
| **Dependency Injection** | `get_it`, `injectable` | `^7.6.0`, `^2.4.1` | Service locator otomatis dengan anotasi `@injectable`, `@lazySingleton` |
| **Code Generation (Dev)**| `injectable_generator`, `build_runner` | `^2.6.1`, `^2.4.8` | Code generator otomatis untuk dependency registration |
| **Networking** | `dio` | `^5.4.0` | HTTP client, interceptors (auth token, basic auth header, auto-refresh) |
| **Functional Error Handling**| `fpdart` | `^1.1.0` | `Either<Failure, T>` return type pada UseCases dan Repositories |
| **Routing** | `go_router` | `^14.0.0` | Declarative routing, auth redirect guards, shell route bottom navigation |
| **Secure Token Storage** | `flutter_secure_storage` | `^9.0.0` | Menyimpan JWT `accessToken` & `refreshToken` secara terenkripsi |
| **Local Key-Value Cache** | `shared_preferences` | `^2.2.2` | Menyimpan preferensi user lokal (theme, reader settings, cache ringan) |
| **Icons & UI System** | `lucide_icons_flutter`, `google_fonts` | `^3.1.17`, `^6.1.0` | Iconography outline konsisten, typography tokens (`docs/design-system.md`) |
| **Testing** | `flutter_test`, `bloc_test`, `mocktail` | dev | Unit testing domain logic, repository mocking, BLoC state stream testing |

---

## 2. Environment Configuration (UAT & PROD)

Aplikasi mendukung multi-environment via `--dart-define`:

| Environment | Base URL | Cara Menjalankan |
|---|---|---|
| **UAT (Staging)** | `https://api.uat.qurafy.my.id` | `flutter run --dart-define=ENV=uat` (Default) |
| **PROD (Production)** | `https://api.qurafy.my.id` _(TBD)_ | `flutter run --dart-define=ENV=prod` |
| **Local / Dev** | `http://localhost:8080` (iOS) / `http://10.0.2.2:8080` (Android) | `flutter run --dart-define=ENV=local` |
| **Custom URL** | Custom string | `flutter run --dart-define=BASE_URL=https://...` |

Implementasi terdapat pada `lib/core/constants/api_endpoints.dart`.

---

## 3. Clean Architecture Layering Standard (Per-Feature)

Struktur direktori wajib per fitur (`lib/features/<feature_name>/`):

```
lib/
├── core/
│   ├── constants/             # App constants, API endpoints (Multi-Env), storage keys
│   ├── design_system/         # Colors, typography, spacing, themes (Tokens)
│   ├── di/                    # Dependency injection registry (@InjectableInit)
│   │   ├── injection.dart     # configureDependencies() setup
│   │   └── injection.config.dart # Auto-generated file dari build_runner
│   ├── error/                 # Failures & Exceptions hierarchy
│   ├── network/               # DioClient, AuthInterceptor, ErrorInterceptor
│   ├── router/                # GoRouter single source of truth (app_router.dart)
│   ├── storage/               # SecureStorage & Preferences wrappers
│   ├── usecase/               # Base UseCase<Type, Params> interface
│   └── widgets/               # Design-system primitives (prefix `Qf*`)
│
└── features/
    ├── auth/
    ├── quran/
    ├── khatam/
    └── settings/
        ├── domain/            # Pure Dart — dilarang import Flutter / Dio
        │   ├── entities/      # Business models (immutable)
        │   ├── repositories/  # Abstract interfaces
        │   └── usecases/      # Single-purpose business actions (anotasi @injectable)
        ├── data/              # Implementasi data access & mapping
        │   ├── datasources/   # Remote (Dio) & Local (Storage/DB) (@lazySingleton)
        │   ├── models/        # DTOs & JSON serialization (`fromJson`/`toJson`)
        │   └── repositories/  # Implementasi concrete abstract repository (@LazySingleton(as: Repo))
        └── presentation/      # UI & State handling
            ├── bloc/          # Bloc, Event, State (@injectable)
            ├── pages/         # 1 File = 1 Screen (Wajib terdaftar di GoRouter)
            └── widgets/       # Widgets spesifik fitur (tanpa prefix `Qf`)
```

---

## 4. Dependency Injection dengan Injectable

### 4.1 Registrasi Inisialisasi (`lib/core/di/injection.dart`)
```dart
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'injection.config.dart';

final getIt = GetIt.instance;

@InjectableInit(
  initializerName: 'init',
  preferRelativeImports: true,
  asExtension: true,
)
Future<void> configureDependencies() async => getIt.init();
```

### 4.2 Aturan Anotasi Injectable per Layer
- **Third-Party Modules (`core/di/register_module.dart`):**
  Anotasi `@module` untuk `Dio`, `FlutterSecureStorage`, `SharedPreferences`.
- **DataSources & Repositories (`data/`):**
  Gunakan `@LazySingleton(as: KhatamRepository)` pada `KhatamRepositoryImpl`.
  Gunakan `@lazySingleton` pada DataSource.
- **UseCases (`domain/usecases/`):**
  Gunakan `@injectable`.
- **BLoCs (`presentation/bloc/`):**
  Gunakan `@injectable`.

---

## 5. Network & Security Standards (Berdasarkan `docs/api-contract.md`)

### 5.1 Global Headers (`core/network/auth_interceptor.dart`)
1. **Content Headers:**
   - `Content-Type: application/json`
   - `Accept: application/json`
2. **Client Authentication (Semua Endpoint):**
   - Header: `X-Basic-Auth: Basic <base64>` atau `X-App-Key` + `X-App-Secret`
3. **User Authentication (Protected Endpoints):**
   - Header: `Authorization: Bearer <accessToken>`

### 5.2 Token Refresh Lifecycle (`Dio Interceptor`)
- Jika response HTTP `401 Unauthorized`:
  1. Interceptor menahan request antrean (`lock`).
  2. Panggil `POST /api/v1/auth/refresh` membawa `refreshToken`.
  3. Update storage lokal dengan pair token baru.
  4. Retry request awal dengan `accessToken` baru.
  5. Jika refresh token gagal/expired: trigger token clear dan emit unauthenticated state.

### 5.3 Error Mapping
Backend error schema:
```json
{
  "code": "KHATAM_PLAN_ALREADY_ACTIVE",
  "message": "user already has an active khatam plan"
}
```
Dipetakan ke dalam `core/error/failures.dart`:
- `ServerFailure(code: String, message: String, statusCode: int)`
- `NetworkFailure()`
- `UnauthorizedFailure()`
- `ValidationFailure(message: String)`
- `CacheFailure()`

---

## 6. State Management (BLoC) Pattern Standard

Setiap modul fitur memiliki triple file:
- `<feature>_event.dart` (Event: Immutable, turunan `Equatable`)
- `<feature>_state.dart` (State: Initial, Loading, Success, Failure)
- `<feature>_bloc.dart` (BLoC: Anotasi `@injectable`, menerima UseCases via constructor)

---

## 7. Domain Rules & Boundary Protection

Berdasarkan `docs/prd-mvp.md` §7 dan `docs/api-contract.md`:
1. **Aturan 1 Active Plan:** Dicek di `CreatePlanUseCase` dan ditangani bila API mengembalikan `409 KHATAM_PLAN_ALREADY_ACTIVE`.
2. **Boundary Validation:** `CompleteScheduleUseCase` memvalidasi bahwa `endPosition` berada dalam batas `ScheduleBoundary` sebelum request dikirim.
3. **No Optimistic State Corruption:** State penyelesaian bacaan tidak dimutasi permanen sebelum HTTP `200` dari `POST /api/v1/tracker/khatam/schedules/:id/complete`.

