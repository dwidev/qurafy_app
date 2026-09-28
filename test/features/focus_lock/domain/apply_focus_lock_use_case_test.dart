import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/constants/focus_lock_status.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/focus_lock/domain/entities/focus_lock_config.dart';
import 'package:qurafy_app/features/focus_lock/domain/repositories/focus_lock_repository.dart';
import 'package:qurafy_app/features/focus_lock/domain/usecases/apply_focus_lock_use_case.dart';

class MockFocusLockRepository extends Mock implements FocusLockRepository {}

void main() {
  late MockFocusLockRepository repository;
  late ApplyFocusLockUseCase useCase;

  setUp(() {
    repository = MockFocusLockRepository();
    useCase = ApplyFocusLockUseCase(repository);
  });

  const configWithSelection = FocusLockConfig(
    selectionBlob: 'QUJD',
    authStatus: FocusLockAuthStatus.approved,
    blockedCount: 2,
  );

  group('platform yang butuh daftar aplikasi (iOS)', () {
    setUp(() {
      when(() => repository.requiresSelection).thenReturn(true);
    });

    test('tidak memanggil native kalau belum ada pilihan aplikasi', () async {
      when(() => repository.loadConfig()).thenAnswer((_) async => null);

      final result = await useCase(const NoParams());

      expect(result.getOrElse((_) => false), isFalse);
      verifyNever(() => repository.apply());
    });

    test('memasang kunci dan mengembalikan true', () async {
      when(() => repository.loadConfig())
          .thenAnswer((_) async => configWithSelection);
      when(() => repository.apply()).thenAnswer((_) async => true);

      final result = await useCase(const NoParams());

      expect(result.getOrElse((_) => false), isTrue);
      verify(() => repository.apply()).called(1);
    });
  });

  group('platform tanpa daftar aplikasi (Android)', () {
    setUp(() {
      when(() => repository.requiresSelection).thenReturn(false);
    });

    test('memasang kunci walau config tidak ada', () async {
      when(() => repository.loadConfig()).thenAnswer((_) async => null);
      when(() => repository.apply()).thenAnswer((_) async => true);

      final result = await useCase(const NoParams());

      expect(result.getOrElse((_) => false), isTrue);
      verify(() => repository.apply()).called(1);
    });
  });

  test('PlatformException jadi PlatformFailure, bukan ServerFailure', () async {
    when(() => repository.requiresSelection).thenReturn(false);
    when(() => repository.apply()).thenThrow(
      PlatformException(code: 'AUTH_DENIED', message: 'Izin ditolak.'),
    );

    final result = await useCase(const NoParams());

    final failure = result.fold((f) => f, (_) => null);
    expect(failure, isA<PlatformFailure>());
    expect(failure, isNot(isA<ServerFailure>()));
    expect(failure?.code, 'AUTH_DENIED');
    expect(failure?.message, 'Izin ditolak.');
  });

  test('melempar Left saat repository gagal membaca config', () async {
    when(() => repository.requiresSelection).thenReturn(true);
    when(() => repository.loadConfig()).thenThrow(Exception('boom'));

    final result = await useCase(const NoParams());

    expect(result.isLeft(), isTrue);
    expect(result.fold((f) => f, (_) => null), isA<ServerFailure>());
  });
}
