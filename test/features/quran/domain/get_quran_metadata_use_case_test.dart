import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/quran/domain/entities/quran_metadata.dart';
import 'package:qurafy_app/features/quran/domain/repositories/quran_repository.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_quran_metadata_use_case.dart';

class MockQuranRepository extends Mock implements QuranRepository {}

void main() {
  late MockQuranRepository mockRepository;
  late GetQuranMetadataUseCase useCase;

  setUp(() {
    mockRepository = MockQuranRepository();
    useCase = GetQuranMetadataUseCase(mockRepository);
  });

  test(
    'GetQuranMetadataUseCase returns QuranMetadata from repository',
    () async {
      const testMetadata = QuranMetadata(
        totalVerses: 6236,
        totalPages: 604,
        totalJuz: 30,
        totalSurahs: 114,
        juzList: [],
        surahList: [],
      );

      when(() => mockRepository.getMetadata())
          .thenAnswer((_) async => testMetadata);

      final result = await useCase(const NoParams());

      expect(result.isRight(), isTrue);
      result.fold((_) => fail('Should succeed'), (data) {
        expect(data.totalVerses, 6236);
        expect(data.totalPages, 604);
        expect(data.totalJuz, 30);
        expect(data.totalSurahs, 114);
      });
      verify(() => mockRepository.getMetadata()).called(1);
    },
  );
}
