import 'package:equatable/equatable.dart';

import '../../../domain/entities/player_track.dart';
import '../../../../quran/domain/entities/reciter.dart';

enum MediaCatalogStatus { initial, loading, ready, error }

/// Data katalog pemutar: daftar qari dan antrean track dari API.
///
/// Cubit ini tidak menyentuh audio sama sekali — pemutaran ada di
/// `MediaPlaybackCubit`.
class MediaCatalogState extends Equatable {
  final MediaCatalogStatus status;
  final String? errorMessage;
  final List<Reciter> reciters;
  final List<PlayerTrack> queue;
  final Reciter? selectedReciter;

  /// `true` bila antrean berasal dari cache yang sudah lewat 3 jam.
  final bool isTracksStale;

  const MediaCatalogState({
    this.status = MediaCatalogStatus.initial,
    this.errorMessage,
    this.reciters = const [],
    this.queue = const [],
    this.selectedReciter,
    this.isTracksStale = false,
  });

  MediaCatalogState copyWith({
    MediaCatalogStatus? status,
    String? errorMessage,
    List<Reciter>? reciters,
    List<PlayerTrack>? queue,
    Reciter? selectedReciter,
    bool? isTracksStale,
  }) {
    return MediaCatalogState(
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      reciters: reciters ?? this.reciters,
      queue: queue ?? this.queue,
      selectedReciter: selectedReciter ?? this.selectedReciter,
      isTracksStale: isTracksStale ?? this.isTracksStale,
    );
  }

  @override
  List<Object?> get props => [
    status,
    errorMessage,
    reciters,
    queue,
    selectedReciter,
    isTracksStale,
  ];
}
