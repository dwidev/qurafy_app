import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../quran/domain/entities/reciter.dart';
import '../../../../quran/domain/usecases/get_reciter_chapter_tracks_use_case.dart';
import '../../../../quran/domain/usecases/get_recitations_use_case.dart';
import '../../../domain/entities/player_track.dart';
import 'media_catalog_state.dart';

/// Mengurus data pemutar: daftar qari dan track audio dari API/cache.
///
/// Tidak memuat state pemutaran. `MediaPlaybackCubit` menerima antrean dari
/// halaman lewat `BlocListener` saat [MediaCatalogState.queue] berubah.
@injectable
class MediaCatalogCubit extends Cubit<MediaCatalogState> {
  final GetRecitationsUseCase _getRecitations;
  final GetReciterChapterTracksUseCase _getChapterTracks;

  int _preferredRecitationId = 7;

  MediaCatalogCubit(this._getRecitations, this._getChapterTracks)
    : super(const MediaCatalogState());

  Future<void> load({int? recitationId}) async {
    if (isClosed) return;
    if (recitationId != null) _preferredRecitationId = recitationId;
    emit(const MediaCatalogState(status: MediaCatalogStatus.loading));

    final recitersResult = await _getRecitations(
      const GetRecitationsParams(hasChapterAudio: true),
    );
    final reciters = recitersResult.getOrElse((_) => const <Reciter>[]);
    if (isClosed) return;

    if (reciters.isEmpty) {
      emit(
        state.copyWith(
          status: MediaCatalogStatus.error,
          errorMessage: 'Daftar qari tidak tersedia',
        ),
      );
      return;
    }

    final reciter =
        _firstReciterOrNull(
          reciters,
          (r) => r.id == _preferredRecitationId && r.hasChapterAudio,
        ) ??
        _firstReciterOrNull(reciters, (r) => r.id == 7 && r.hasChapterAudio) ??
        _firstReciterOrNull(reciters, (r) => r.hasChapterAudio);

    if (reciter == null) {
      emit(
        state.copyWith(
          status: MediaCatalogStatus.error,
          errorMessage: 'Belum ada qari dengan audio full-surah',
        ),
      );
      return;
    }

    emit(state.copyWith(reciters: reciters));
    await _loadTracksFor(reciter);
  }

  /// `false` berarti qari tidak punya audio full-surah.
  Future<bool> selectReciter(Reciter reciter) async {
    if (!reciter.hasChapterAudio) return false;
    if (reciter.id == state.selectedReciter?.id) return true;

    await _loadTracksFor(reciter);
    return state.status == MediaCatalogStatus.ready;
  }

  Future<void> _loadTracksFor(Reciter reciter) async {
    final result = await _getChapterTracks(reciter.id);
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        state.copyWith(
          status: MediaCatalogStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (library) {
        final tracks = library.tracks
            .where((track) => track.audioUrl.isNotEmpty)
            .toList(growable: false);
        if (tracks.isEmpty) {
          emit(
            state.copyWith(
              status: MediaCatalogStatus.error,
              errorMessage: 'Qari ini belum punya audio full-surah',
            ),
          );
          return;
        }

        emit(
          state.copyWith(
            status: MediaCatalogStatus.ready,
            errorMessage: '',
            queue: tracks
                .map((track) => PlayerTrack.fromChapterAudio(track, reciter))
                .toList(growable: false),
            selectedReciter: reciter,
            isTracksStale: library.isStale,
          ),
        );
      },
    );
  }

  Reciter? _firstReciterOrNull(
    List<Reciter> reciters,
    bool Function(Reciter) test,
  ) {
    for (final reciter in reciters) {
      if (test(reciter)) return reciter;
    }
    return null;
  }
}
