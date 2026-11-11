import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/features/tafsir/domain/entities/tafsir.dart';
import 'package:qurafy_app/features/tafsir/domain/usecases/get_tafsir_use_case.dart';
import 'package:qurafy_app/features/tafsir/presentation/bloc/tafsir_bloc.dart';
import 'package:qurafy_app/features/tafsir/presentation/bloc/tafsir_event.dart';
import 'package:qurafy_app/features/tafsir/presentation/bloc/tafsir_state.dart';

class MockGetTafsirUseCase extends Mock implements GetTafsirUseCase {}

Tafsir _tafsir(String source) => Tafsir(
  source: source,
  name: source,
  language: 'id',
  author: source,
  attribution: 'Atribusi $source',
  verseKey: '1:1',
  text: 'Teks $source',
);

void main() {
  late MockGetTafsirUseCase mockUseCase;

  setUp(() {
    mockUseCase = MockGetTafsirUseCase();
    registerFallbackValue(const GetTafsirParams(verseKey: '1:1'));
  });

  blocTest<TafsirBloc, TafsirState>(
    'memuat semua sumber dan memilih sumber pertama',
    build: () {
      when(() => mockUseCase(any()))
          .thenAnswer((_) async => Right([_tafsir('kemenag'), _tafsir('qf')]));
      return TafsirBloc(mockUseCase);
    },
    act: (bloc) => bloc.add(const LoadTafsirEvent('1:1')),
    expect: () => [
      const TafsirLoading(),
      isA<TafsirLoaded>()
          .having((state) => state.sources.length, 'sources', 2)
          .having((state) => state.selected.source, 'selected', 'kemenag'),
    ],
  );

  blocTest<TafsirBloc, TafsirState>(
    'sumber kosong menghasilkan pesan belum tersedia',
    build: () {
      when(() => mockUseCase(any())).thenAnswer((_) async => const Right([]));
      return TafsirBloc(mockUseCase);
    },
    act: (bloc) => bloc.add(const LoadTafsirEvent('1:1')),
    expect: () => [
      const TafsirLoading(),
      const TafsirError('Tafsir untuk ayat ini belum tersedia.'),
    ],
  );

  blocTest<TafsirBloc, TafsirState>(
    'kegagalan API diteruskan sebagai pesan error',
    build: () {
      when(() => mockUseCase(any()))
          .thenAnswer((_) async => const Left(ServerFailure(message: 'Gagal')));
      return TafsirBloc(mockUseCase);
    },
    act: (bloc) => bloc.add(const LoadTafsirEvent('1:1')),
    expect: () => [const TafsirLoading(), const TafsirError('Gagal')],
  );

  blocTest<TafsirBloc, TafsirState>(
    'memilih sumber lain hanya mengganti indeks',
    build: () {
      when(() => mockUseCase(any()))
          .thenAnswer((_) async => Right([_tafsir('kemenag'), _tafsir('qf')]));
      return TafsirBloc(mockUseCase);
    },
    act: (bloc) async {
      bloc.add(const LoadTafsirEvent('1:1'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const SelectTafsirSourceEvent(1));
    },
    skip: 2,
    expect: () => [
      isA<TafsirLoaded>().having(
        (state) => state.selected.source,
        'selected',
        'qf',
      ),
    ],
  );
}
