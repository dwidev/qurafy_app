import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/features/quran/domain/entities/mushaf_page.dart';
import 'package:qurafy_app/features/quran/domain/repositories/quran_repository.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_mushaf_page_use_case.dart';

class MockQuranRepository extends Mock implements QuranRepository {}

void main() {
  late MockQuranRepository repository;
  late GetMushafPageUseCase useCase;

  setUp(() {
    repository = MockQuranRepository();
    useCase = GetMushafPageUseCase(repository);
  });

  const tPage = MushafPage(
    pageNumber: 3,
    totalPages: 604,
    juzNumber: 1,
    surahsOnPage: [],
    lines: [],
  );

  test('calls repository when page is valid (1-604)', () async {
    when(() => repository.getMushafPage(3)).thenAnswer((_) async => tPage);

    final result = await useCase(const GetMushafPageParams(page: 3));

    expect(result.isRight(), true);
    result.fold(
      (_) => fail('Should succeed'),
      (page) => expect(page.pageNumber, 3),
    );
    verify(() => repository.getMushafPage(3)).called(1);
  });

  test('returns ServerFailure when page < 1', () async {
    final result = await useCase(const GetMushafPageParams(page: 0));

    expect(result.isLeft(), true);
    result.fold((failure) {
      expect(failure, isA<ServerFailure>());
      expect(failure.code, 'QURAN_PAGE_OUT_OF_RANGE');
    }, (_) => fail('Should fail'));
    verifyNever(() => repository.getMushafPage(any()));
  });

  test('returns ServerFailure when page > 604', () async {
    final result = await useCase(const GetMushafPageParams(page: 605));

    expect(result.isLeft(), true);
    result.fold((failure) {
      expect(failure, isA<ServerFailure>());
      expect(failure.code, 'QURAN_PAGE_OUT_OF_RANGE');
    }, (_) => fail('Should fail'));
    verifyNever(() => repository.getMushafPage(any()));
  });

  test('propagates repository exceptions via UseCase error mapping', () async {
    when(() => repository.getMushafPage(3))
        .thenThrow(const NetworkException(message: 'No connection'));

    final result = await useCase(const GetMushafPageParams(page: 3));

    expect(result.isLeft(), true);
    result.fold(
      (failure) => expect(failure, isA<NetworkFailure>()),
      (_) => fail('Should fail'),
    );
  });
}
