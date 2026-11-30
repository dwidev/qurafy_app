# Qurafy — Flutter Tech Stack & Architecture Specification

Dokumen spesifikasi teknis, standar arsitektur Clean Architecture, state management **BLoC**, dependency injection otomatis via **Injectable**, centralized error handling via **BaseUseCase (`processCall`)**, crash reporting (**Firebase Crashlytics**), HTTP network inspection (**Alice** - UAT/Dev only), multi-environment configuration via **`--dart-define-from-file`**, Firebase Authentication & Google Sign-In, networking, dan pemetaan terhadap `docs/api-contract.md`.

---

## 1. Core Tech Stack Matrix

| Kategori                      | Paket / Teknologi                                  | Versi Target                 | Alasan / Peruntukan                                                            |
| ----------------------------- | -------------------------------------------------- | ---------------------------- | ------------------------------------------------------------------------------ |
| **Framework**                 | Flutter / Dart SDK                                 | `^3.13.2` / `^3.0.0`         | Mobile cross-platform (iOS, Android)                                           |
| **Authentication & SDK**      | `firebase_core`, `firebase_auth`, `google_sign_in` | `^3.6.0`, `^5.3.1`, `^6.2.1` | Native Google Sign-In dan perolehan Firebase ID Token                          |
| **Crash Reporting**           | `firebase_crashlytics`                             | `^4.1.3`                     | Logging fatal/non-fatal crash & error tracking ke Firebase Console             |
| **HTTP Monitoring (UAT/Dev)** | `flutter_alice`                                    | `^2.0.1`                     | In-app HTTP inspector & logging khusus UAT/Dev (dinonaktifkan di PROD)         |
| **State Management**          | `flutter_bloc`, `bloc`, `equatable`                | `^8.1.3`, `^8.1.2`, `^2.0.5` | Predictable event-driven state machine, pemisahan UI & business logic          |
| **Dependency Injection**      | `get_it`, `injectable`                             | `^7.6.0`, `^2.4.1`           | Service locator otomatis dengan anotasi `@injectable`, `@lazySingleton`        |
| **Code Generation (Dev)**     | `injectable_generator`, `build_runner`             | `^2.6.1`, `^2.4.8`           | Code generator otomatis untuk dependency registration                          |
| **Networking**                | `dio`                                              | `^5.4.0`                     | HTTP client, interceptors (auth token, basic auth header, auto-refresh, Alice) |
| **Functional Error Handling** | `fpdart`                                           | `^1.1.0`                     | `Either<Failure, T>` return type pada UseCases untuk konsumsi BLoC             |
| **Routing**                   | `go_router`                                        | `^14.0.0`                    | Declarative routing, auth redirect guards, shell route bottom navigation       |
| **Secure Token Storage**      | `flutter_secure_storage`                           | `^10.3.2`                    | Menyimpan JWT `accessToken` & `refreshToken` secara terenkripsi                |
| **Local Key-Value Cache**     | `shared_preferences`                               | `^2.2.2`                     | Menyimpan preferensi user lokal (theme, reader settings, cache ringan)         |
| **Icons & UI System**         | `lucide_icons_flutter`, `google_fonts`             | `^3.1.17`, `^6.1.0`          | Iconography outline konsisten, typography tokens (`docs/design-system.md`)     |
| **Testing**                   | `flutter_test`, `bloc_test`, `mocktail`            | dev                          | Unit testing domain logic, repository mocking, BLoC state stream testing       |

---

## 2. Environment Configuration & Security Best Practice

### 2.1 Mengapa Memakai `--dart-define-from-file`?

1. **Keamanan Build (Bukan Asset Bundle)**:
   File `.env` tidak dimasukkan ke dalam `assets/` APK/IPA. Nilainya diinjeksi saat **compile-time** langsung ke dalam binary Dart AOT (`String.fromEnvironment`), sehingga aman dari ekstraksi unzipping asset.
2. **Git Isolation**:
   File `.env.uat` dan `.env.prod` berada di `.gitignore`. Hanya template `.env.example` yang dikomit ke repository.

### 2.2 Cara Menjalankan Per Environment

| Environment           | Base URL                      | File Config | Command CLI                                                   |
| --------------------- | ----------------------------- | ----------- | ------------------------------------------------------------- |
| **UAT (Staging)**     | `https://api-uat.qurafy.site` | `.env.uat`  | `flutter run --flavor uat --dart-define-from-file=.env.uat`   |
| **PROD (Production)** | `https://api.qurafy.site`     | `.env.prod` | `flutter run --flavor prod --dart-define-from-file=.env.prod` |

> **Sementara:** `.env.prod` masih diarahkan ke `https://api-uat.qurafy.site` sampai API prod siap, supaya build prod bisa di-smoke-test. Build dari kondisi ini belum boleh dirilis ke Play. Setelah API prod hidup, ganti `BASE_URL` di `.env.prod` lalu hapus catatan ini.

---

## 3. Centralized Error Handling di BaseUseCase (Template Pattern)

Untuk mengeliminasi boilerplate `try-catch` berulang di setiap Repository dan UseCase, penanganan error dipusatkan pada **`BaseUseCase`** menggunakan Template Method Pattern:

### 3.1 Struktur `lib/core/usecase/usecase.dart`

```dart
abstract class UseCase<T, Params> {
  const UseCase();

  Future<Either<Failure, T>> call(Params params) async {
    try {
      final result = await processCall(params);
      return Right(result);
    } on ServerException catch (e, stack) {
      _logErrorToAlice(e, stack, params);
      _recordNonFatalError(e, stack);
      return Left(ServerFailure(message: e.message, code: e.code, statusCode: e.statusCode));
    } on UnauthorizedException catch (e, stack) {
      _logErrorToAlice(e, stack, params);
      _recordNonFatalError(e, stack);
      return Left(UnauthorizedFailure(message: e.message, code: e.code));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(message: e.message));
    } on CacheException catch (e, stack) {
      _logErrorToAlice(e, stack, params);
      _recordNonFatalError(e, stack);
      return Left(CacheFailure(message: e.message));
    } catch (e, stack) {
      _logErrorToAlice(e, stack, params);
      _recordNonFatalError(e, stack);
      return Left(ServerFailure(message: 'Unexpected error: $e'));
    }
  }

  @protected
  Future<T> processCall(Params params);
}
```

---

## 4. Crash Reporting & HTTP Monitoring (Crashlytics & Alice)

- **Firebase Crashlytics**: Menangkap fatal errors di `main.dart` dan non-fatal exceptions di `BaseUseCase`.
- **Alice HTTP Inspector**: Diaktifkan eksklusif untuk environment UAT / Dev (`!isProd`).
