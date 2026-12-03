import 'package:equatable/equatable.dart';

import '../../../domain/entities/ambient_sound.dart';
import '../../../domain/entities/player_track.dart';
import '../../../../quran/domain/entities/reciter.dart';

enum MediaCatalogStatus { initial, loading, ready, error }

/// Kode error terlokalisasi untuk kegagalan katalog pemutar.
enum MediaCatalogErrorCode {
  recitersUnavailable,
  noFullSurahReciter,
  reciterHasNoTracks,
}

/// Data katalog pemutar: daftar qari dan antrean track dari API.
///
/// Cubit ini tidak menyentuh audio sama sekali — pemutaran ada di
/// `MediaPlaybackCubit`.
class MediaCatalogState extends Equatable {
  final MediaCatalogStatus status;
  final String? errorMessage;
  final MediaCatalogErrorCode? errorCode;
  final List<Reciter> reciters;
  final List<PlayerTrack> queue;
  final Reciter? selectedReciter;

  /// `true` bila antrean berasal dari cache yang sudah lewat 3 jam.
  final bool isTracksStale;

  /// Surah yang harus langsung diputar setelah antrean siap, dipakai saat
  /// riwayat diketuk. `null` berarti pemutaran mengikuti perilaku biasa.
  final int? pendingPlayChapter;

  /// Suara latar yang dipulihkan bersama [pendingPlayChapter]. Diterapkan
  /// setelah track baru berbunyi supaya suara latar entri lama tidak tertimpa.
  final AmbientSound? pendingPlayAmbient;

  const MediaCatalogState({
    this.status = MediaCatalogStatus.initial,
    this.errorMessage,
    this.errorCode,
    this.reciters = const [],
    this.queue = const [],
    this.selectedReciter,
    this.isTracksStale = false,
    this.pendingPlayChapter,
    this.pendingPlayAmbient,
  });

  MediaCatalogState copyWith({
    MediaCatalogStatus? status,
    String? errorMessage,
    MediaCatalogErrorCode? Function()? errorCode,
    List<Reciter>? reciters,
    List<PlayerTrack>? queue,
    Reciter? selectedReciter,
    bool? isTracksStale,
    int? Function()? pendingPlayChapter,
    AmbientSound? Function()? pendingPlayAmbient,
  }) {
    return MediaCatalogState(
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      errorCode: errorCode != null ? errorCode() : this.errorCode,
      reciters: reciters ?? this.reciters,
      queue: queue ?? this.queue,
      selectedReciter: selectedReciter ?? this.selectedReciter,
      isTracksStale: isTracksStale ?? this.isTracksStale,
      pendingPlayChapter: pendingPlayChapter != null
          ? pendingPlayChapter()
          : this.pendingPlayChapter,
      pendingPlayAmbient: pendingPlayAmbient != null
          ? pendingPlayAmbient()
          : this.pendingPlayAmbient,
    );
  }

  @override
  List<Object?> get props => [
    status,
    errorMessage,
    errorCode,
    reciters,
    queue,
    selectedReciter,
    isTracksStale,
    pendingPlayChapter,
    pendingPlayAmbient,
  ];
}
