import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/constants/focus_lock_status.dart';
import 'package:qurafy_app/features/focus_lock/domain/entities/focus_lock_config.dart';
import 'package:qurafy_app/features/focus_lock/domain/repositories/focus_lock_repository.dart';
import 'package:qurafy_app/features/focus_lock/domain/usecases/reconcile_focus_lock_use_case.dart';

class MockFocusLockRepository extends Mock implements FocusLockRepository {}

void main() {
  late MockFocusLockRepository repository;
  late ReconcileFocusLockUseCase useCase;

  setUp(() {
    repository = MockFocusLockRepository();
    useCase = ReconcileFocusLockUseCase(repository);
  });

  FocusLockStatus status({
    bool isShieldActive = false,
    bool isSelectionValid = true,
    String authStatus = FocusLockAuthStatus.approved,
  }) {
    return FocusLockStatus(
      isShieldActive: isShieldActive,
      isSelectionValid: isSelectionValid,
      authStatus: authStatus,
    );
  }

  Future<FocusLockReconcileAction> run({required bool hasActiveSession}) {
    return useCase(
      ReconcileFocusLockParams(hasActiveSession: hasActiveSession),
    ).then((result) => result.getOrElse((_) => FocusLockReconcileAction.none));
  }

  test('shield yatim dilepas saat tidak ada sesi', () async {
    when(() => repository.status())
        .thenAnswer((_) async => status(isShieldActive: true));
    when(() => repository.release()).thenAnswer((_) async {});

    expect(
      await run(hasActiveSession: false),
      FocusLockReconcileAction.released,
    );
    verify(() => repository.release()).called(1);
  });

  test('tidak melepas apa pun kalau shield memang tidak aktif', () async {
    when(() => repository.status()).thenAnswer((_) async => status());

    expect(await run(hasActiveSession: false), FocusLockReconcileAction.none);
    verifyNever(() => repository.release());
  });

  test('idempoten: panggilan kedua tidak melepas shield dua kali', () async {
    when(() => repository.status())
        .thenAnswer((_) async => status(isShieldActive: true));
    when(() => repository.release()).thenAnswer((_) async {});

    expect(
      await run(hasActiveSession: false),
      FocusLockReconcileAction.released,
    );
    expect(
      await run(hasActiveSession: false),
      FocusLockReconcileAction.released,
    );
    verify(() => repository.release()).called(2);

    // Setelah shield lepas, pemanggilan berikutnya berhenti melepas.
    when(() => repository.status()).thenAnswer((_) async => status());
    expect(await run(hasActiveSession: false), FocusLockReconcileAction.none);
    verifyNever(() => repository.release());
  });

  test('selection tidak valid meminta pilih ulang, bukan apply', () async {
    when(() => repository.status()).thenAnswer(
      (_) async => status(isShieldActive: true, isSelectionValid: false),
    );

    expect(
      await run(hasActiveSession: true),
      FocusLockReconcileAction.selectionInvalid,
    );
    verifyNever(() => repository.release());
  });

  test('sesi aktif dengan shield sehat tidak mengubah apa pun', () async {
    when(() => repository.status())
        .thenAnswer((_) async => status(isShieldActive: true));

    expect(await run(hasActiveSession: true), FocusLockReconcileAction.none);
    verifyNever(() => repository.release());
  });

  test('platform tidak mendukung jadi aksi unsupported, bukan crash', () async {
    when(() => repository.status()).thenAnswer(
      (_) async => status(authStatus: FocusLockAuthStatus.unsupported),
    );

    expect(
      await run(hasActiveSession: true),
      FocusLockReconcileAction.unsupported,
    );
    verifyNever(() => repository.release());
  });
}
