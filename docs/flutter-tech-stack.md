# Qurafy — Flutter Tech Stack & Architecture Specification

Dokumen spesifikasi teknis, standar arsitektur Clean Architecture, state management **BLoC**, dependency injection otomatis via **Injectable**, centralized error handling via **BaseUseCase (`processCall`)**, crash reporting (**Firebase Crashlytics**), HTTP network inspection (**Alice** - UAT/Dev only), multi-environment configuration (UAT & PROD), Firebase Authentication & Google Sign-In, networking, dan pemetaan terhadap `docs/api-contract.md`.

---

## 1. Core Tech Stack Matrix

| Kategori | Paket / Teknologi | Versi Target | Alasan / Peruntukan |
|---|---|---|---|
| **Framework** | Flutter / Dart SDK | `^3.13.2` / `^3.0.0` | Mobile cross-platform (iOS, Android) |
| **Authentication & SDK** | `firebase_core`, `firebase_auth`, `google_sign_in` | `^3.6.0`, `^5.3.1`, `^6.2.1` | Native Google Sign-In dan perolehan Firebase ID Token |
| **Crash Reporting** | `firebase_crashlytics` | `^4.1.3` | Logging fatal/non-fatal crash & error tracking ke Firebase Console |
| **HTTP Monitoring (UAT/Dev)**| `flutter_alice` / `alice` | `^0.4.0` | In-app HTTP inspector & logging khusus UAT/Dev (dinonaktifkan di PROD) |
| **State Management** | `flutter_bloc`, `bloc`, `equatable` | `^8.1.3`, `^8.1.2`, `^2.0.5` | Predictable event-driven state machine, pemisahan UI & business logic |
| **Dependency Injection** | `get_it`, `injectable` | `^7.6.0`, `^2.4.1` | Service locator otomatis dengan anotasi `@injectable`, `@lazySingleton` |
| **Code Generation (Dev)**| `injectable_generator`, `build_runner` | `^2.6.1`, `^2.4.8` | Code generator otomatis untuk dependency registration |
| **Networking** | `dio` | `^5.4.0` | HTTP client, interceptors (auth token, basic auth header, auto-refresh, Alice) |
| **Functional Error Handling**| `fpdart` | `^1.1.0` | `Either<Failure, T>` return type pada UseCases untuk konsumsi BLoC |
| **Routing** | `go_router` | `^14.0.0` | Declarative routing, auth redirect guards, shell route bottom navigation |
| **Secure Token Storage** | `flutter_secure_storage` | `^9.0.0` | Menyimpan JWT `accessToken` & `refreshToken` secara terenkripsi |
| **Local Key-Value Cache** | `shared_preferences` | `^2.2.2` | Menyimpan preferensi user lokal (theme, reader settings, cache ringan) |
| **Icons & UI System** | `lucide_icons_flutter`, `google_fonts` | `^3.1.17`, `^6.1.0` | Iconography outline konsisten, typography tokens (`docs/design-system.md`) |
| **Testing** | `flutter_test`, `bloc_test`, `mocktail` | dev | Unit testing domain logic, repository mocking, BLoC state stream testing |

---

## 2. Crash Reporting & HTTP Monitoring (Crashlytics & Alice)

### 2.1 Firebase Crashlytics
1. **Fatal Flutter Error Capture (`lib/main.dart`):**
   ```dart
   FlutterError.onError = (errorDetails) {
     FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
   };
   PlatformDispatcher.instance.onError = (error, stack) {
     FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
     return true;
   };
   ```
2. **Non-Fatal Error Capture:** Di-trigger pada catch block `BaseUseCase` untuk mencatat error API atau unexpected failure tanpa menghentikan aplikasi.

### 2.2 Alice HTTP Inspector (Khusus UAT & Local Dev)
1. **Inisialisasi Kondisional:**
   ```dart
   final isProd = ApiEndpoints.environment == AppEnvironment.prod;
   final alice = Alice(
     showNotification: !isProd,
     showInspectorOnShake: !isProd,
     darkTheme: true,
   );
   ```
2. **Dio Interceptor:** Ditambahkan ke `DioClient` hanya jika `!isProd`.
3. **Keamanan:** Memastikan payload request/response tidak bocor di environment Production.

---

## 3. Centralized Error Handling di BaseUseCase (Template Pattern)

Untuk mengeliminasi boilerplate `try-catch` berulang di setiap Repository dan UseCase, penanganan error dipusatkan pada **`BaseUseCase`** menggunakan Template Method Pattern:

### 3.1 Struktur `lib/core/usecase/usecase.dart`
```dart
abstract class UseCase<T, Params> {
  const UseCase();

  /// Entry point utama yang dipanggil oleh BLoC / Presentation layer.
  Future<Either<Failure, T>> call(Params params) async {
    try {
      final result = await processCall(params);
      return Right(result);
    } on ServerException catch (e) {
      return Left(ServerFailure(message: e.message, code: e.code, statusCode: e.statusCode));
    } on UnauthorizedException catch (e) {
      return Left(UnauthorizedFailure(message: e.message, code: e.code));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(message: e.message));
    } on CacheException catch (e) {
      return Left(CacheFailure(message: e.message));
    } catch (e) {
      return Left(ServerFailure(message: 'Unexpected error: $e'));
    }
  }

  /// Dijalankan oleh implementasi konkret UseCase.
  @protected
  Future<T> processCall(Params params);
}
```

---

## 4. Environment Configuration (UAT & PROD)

Aplikasi mendukung multi-environment via `--dart-define`:

| Environment | Base URL | Fitur Monitoring (Alice) | Cara Menjalankan |
|---|---|---|---|
| **UAT (Staging)** | `https://api.uat.qurafy.my.id` | **Aktif** (Shake to inspect) | `flutter run --dart-define=ENV=uat` (Default) |
| **PROD (Production)** | `https://api.qurafy.my.id` _(TBD)_ | **Mati / Disabled** | `flutter run --dart-define=ENV=prod` |
| **Local / Dev** | `http://localhost:8080` (iOS) / `http://10.0.2.2:8080` (Android) | **Aktif** | `flutter run --dart-define=ENV=local` |

---

## 5. Firebase Auth & Google Sign-In Flow

Alur otentikasi end-to-end:

```
[UI: LoginPage]
   │ (User tap "Lanjutkan dengan Google")
   ▼
[AuthBloc]
   │ (Dispatch AuthGoogleSignInRequested)
   ▼
[SignInWithGoogleUseCase]
   │ (Eksekusi call(NoParams) -> processCall(NoParams))
   ▼
[AuthRepository.signInWithGoogle()]
   ├── 1. Panggil GoogleSignIn.signIn() -> dapatkan Google ID Token
   ├── 2. Autentikasi ke Firebase via FirebaseAuth.signInWithCredential(...)
   ├── 3. Dapatkan Firebase ID Token: user.getIdToken()
   ├── 4. Kirim Firebase ID Token ke Backend: POST /api/v1/auth/google {"idToken": "..."}
   ├── 5. Simpan response Backend (JWT accessToken, refreshToken, user) ke SecureStorage
   └── 6. Kembalikan User (di-wrap otomatis menjadi Right(User) oleh BaseUseCase)
```

---

## 6. Clean Architecture Layering Standard (Per-Feature)

Struktur direktori wajib per fitur (`lib/features/<feature_name>/`):

```
lib/
├── core/
│   ├── constants/             # App constants, API endpoints (Multi-Env), storage keys
│   ├── design_system/         # Colors, typography, spacing, themes (Tokens)
│   ├── di/                    # Dependency injection registry (@InjectableInit)
│   ├── error/                 # Failures & Exceptions hierarchy
│   ├── monitoring/            # Alice & Crashlytics wrappers
│   ├── network/               # DioClient, AuthInterceptor, ErrorInterceptor
│   ├── router/                # GoRouter single source of truth (app_router.dart)
│   ├── storage/               # SecureStorage & Preferences wrappers
│   ├── usecase/               # Base UseCase<T, Params> dengan processCall & global catch
│   └── widgets/               # Design-system primitives (prefix `Qf*`)
│
└── features/
    ├── auth/
    ├── quran/
    ├── khatam/
    └── settings/
```

