import 'package:equatable/equatable.dart';

import 'chapter_audio_track.dart';

/// Daftar track satu qari beserta asal datanya.
///
/// [isStale] bernilai `true` bila daftar ini diambil dari cache yang sudah
/// melewati TTL karena server tidak bisa dihubungi. UI boleh menampilkan
/// penanda "data tersimpan" tanpa memblokir pemutaran.
class ReciterChapterTracks extends Equatable {
  final List<ChapterAudioTrack> tracks;
  final bool isStale;

  const ReciterChapterTracks({required this.tracks, this.isStale = false});

  @override
  List<Object?> get props => [tracks, isStale];
}
