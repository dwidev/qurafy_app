import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/services/audio/quran_audio_player_service.dart';
import 'package:qurafy_app/features/quran/domain/entities/verse.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/audio/quran_audio_cubit.dart';

class _MockAudioService extends Mock implements QuranAudioPlayerService {}

void main() {
  const verse = Verse(
    id: 1,
    verseNumber: 1,
    verseKey: '1:1',
    textUthmani: 'بِسْمِ اللَّهِ',
    pageNumber: 1,
    juzNumber: 1,
  );

  late _MockAudioService service;
  late QuranAudioCubit cubit;

  void stubPlayResult(bool played) {
    when(
      () => service.playVerseList(any(), startIndex: any(named: 'startIndex')),
    ).thenAnswer((_) async => played);
  }

  setUp(() {
    service = _MockAudioService();
    when(() => service.playerStateStream)
        .thenAnswer((_) => const Stream<PlayerState>.empty());
    when(() => service.activeVerseStream)
        .thenAnswer((_) => const Stream<Verse?>.empty());
    when(() => service.activeWordPositionStream)
        .thenAnswer((_) => const Stream<int?>.empty());
    when(() => service.positionStream)
        .thenAnswer((_) => const Stream<Duration>.empty());
    when(() => service.durationStream)
        .thenAnswer((_) => const Stream<Duration?>.empty());
    stubPlayResult(true);
    cubit = QuranAudioCubit(service);
  });

  tearDown(() => cubit.close());

  test('menampilkan pesan error saat audio gagal dimuat', () async {
    stubPlayResult(false);

    await cubit.playVerses([verse]);

    expect(cubit.state.errorMessage, isNotNull);
  });

  test('menghapus pesan error saat percobaan berikutnya berhasil', () async {
    stubPlayResult(false);
    await cubit.playVerses([verse]);
    expect(cubit.state.errorMessage, isNotNull);

    stubPlayResult(true);
    await cubit.playVerses([verse]);

    expect(cubit.state.errorMessage, isNull);
  });

  test('memulai playlist baru mengosongkan ayat aktif lama', () async {
    final activeVerseController = StreamController<Verse?>.broadcast();
    final localService = _MockAudioService();
    when(() => localService.playerStateStream)
        .thenAnswer((_) => const Stream<PlayerState>.empty());
    when(() => localService.activeVerseStream)
        .thenAnswer((_) => activeVerseController.stream);
    when(() => localService.activeWordPositionStream)
        .thenAnswer((_) => const Stream<int?>.empty());
    when(() => localService.positionStream)
        .thenAnswer((_) => const Stream<Duration>.empty());
    when(() => localService.durationStream)
        .thenAnswer((_) => const Stream<Duration?>.empty());
    when(
      () => localService.playVerseList(
        any(),
        startIndex: any(named: 'startIndex'),
      ),
    ).thenAnswer((_) async => true);
    final localCubit = QuranAudioCubit(localService);

    activeVerseController.add(verse);
    await Future<void>.delayed(Duration.zero);
    expect(localCubit.state.activeVerse, verse);

    await localCubit.playVerses([verse]);
    expect(localCubit.state.activeVerse, isNull);

    await activeVerseController.close();
    await localCubit.close();
  });
}
