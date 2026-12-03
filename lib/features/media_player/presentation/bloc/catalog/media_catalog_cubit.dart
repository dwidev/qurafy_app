import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../quran/domain/entities/reciter.dart';
import '../../../../quran/domain/usecases/get_reciter_chapter_tracks_use_case.dart';
import '../../../../quran/domain/usecases/get_recitations_use_case.dart';
import '../../../domain/entities/ambient_sound.dart';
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
  int? _pendingPlayChapter;
  AmbientSound? _pendingPlayAmbient;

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
          errorMessage: '',
          errorCode: () => MediaCatalogErrorCode.recitersUnavailable,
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
          errorMessage: '',
          errorCode: () => MediaCatalogErrorCode.noFullSurahReciter,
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

  /// Menyiapkan pemutaran satu surah dari riwayat: pilih qarinya bila berbeda,
  /// lalu tandai [MediaCatalogState.pendingPlayChapter] dan suara latarnya untuk
  /// halaman.
  ///
  /// Surah target dikirim bersama antrean baru dalam satu emisi state, supaya
  /// halaman hanya memuat audio sekali — dua pemuatan beruntun membuat
  /// `just_audio` membatalkan yang pertama ("Loading interrupted").
  Future<void> playHistoryEntry({
    required Reciter reciter,
    required int surahNumber,
    required AmbientSound ambient,
  }) async {
    if (!reciter.hasChapterAudio) return;

    final needsLoad =
        reciter.id != state.selectedReciter?.id ||
        state.status != MediaCatalogStatus.ready;
    if (needsLoad) {
      _pendingPlayChapter = surahNumber;
      _pendingPlayAmbient = ambient;
      await _loadTracksFor(reciter);
      _pendingPlayChapter = null;
      _pendingPlayAmbient = null;
      return;
    }

    final found = state.queue.any((track) => track.surah.number == surahNumber);
    if (!found) return;
    emit(
      state.copyWith(
        pendingPlayChapter: () => surahNumber,
        pendingPlayAmbient: () => ambient,
      ),
    );
  }

  /// Dipanggil halaman setelah surah dan suara latar dari riwayat diterapkan.
  void clearPendingPlayback() {
    if (state.pendingPlayChapter == null && state.pendingPlayAmbient == null) {
      return;
    }
    emit(
      state.copyWith(
        pendingPlayChapter: () => null,
        pendingPlayAmbient: () => null,
      ),
    );
  }

  Future<void> _loadTracksFor(Reciter reciter) async {
    final result = await _getChapterTracks(reciter.id);
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        state.copyWith(
          status: MediaCatalogStatus.error,
          errorMessage: failure.message,
          errorCode: () => null,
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
              errorMessage: '',
              errorCode: () => MediaCatalogErrorCode.reciterHasNoTracks,
            ),
          );
          return;
        }

        final playerTracks = tracks
            .map((track) => PlayerTrack.fromChapterAudio(track, reciter))
            .toList(growable: false);
        final chapter = _pendingPlayChapter;
        final safeChapter =
            chapter != null &&
            playerTracks.any((track) => track.surah.number == chapter);

        emit(
          state.copyWith(
            status: MediaCatalogStatus.ready,
            errorMessage: '',
            errorCode: () => null,
            queue: playerTracks,
            selectedReciter: reciter,
            isTracksStale: library.isStale,
            pendingPlayChapter: () => safeChapter ? chapter : null,
            pendingPlayAmbient: () => safeChapter ? _pendingPlayAmbient : null,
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
