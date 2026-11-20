import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/entities/ambient_sound.dart';
import '../../../domain/entities/playback_history_entry.dart';
import '../../../domain/entities/player_track.dart';
import '../../../domain/repositories/playback_history_repository.dart';
import 'playback_history_state.dart';

/// Membaca dan mencatat riwayat qari yang benar-benar mulai diputar.
///
/// Satu qari menyimpan surah terakhirnya saja. Pencatatan dipicu halaman
/// pemutar saat audio berbunyi, bukan saat track dipilih, dan diulang saat
/// suara latar berubah agar baris qari itu memuat suara latar terbaru.
@injectable
class PlaybackHistoryCubit extends Cubit<PlaybackHistoryState> {
  final PlaybackHistoryRepository _repository;

  PlaybackHistoryCubit(this._repository) : super(const PlaybackHistoryState()) {
    emit(state.copyWith(entries: _repository.readHistory()));
  }

  Future<void> record(
    PlayerTrack track, {
    required AmbientSound ambient,
  }) async {
    final merged = await _repository.record(
      PlaybackHistoryEntry.fromTrack(
        track,
        ambient: ambient,
        playedAt: DateTime.now(),
      ),
    );
    if (isClosed) return;
    emit(state.copyWith(entries: merged));
  }
}
