import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/chapter_audio_track_model.dart';

/// Cache lokal daftar track per qari (`docs/api-contract.md` §2.12).
///
/// Cache disimpan di `SharedPreferences` supaya daftar 114 track tetap tersedia
/// setelah aplikasi ditutup. Umur entry 3 jam per `recitationId`.
@lazySingleton
class ReciterChapterTracksLocalDataSource {
  static const Duration ttl = Duration(hours: 3);
  static const String _keyPrefix = 'quran_reciter_tracks_';

  final SharedPreferences _preferences;

  const ReciterChapterTracksLocalDataSource(this._preferences);

  /// Entry cache untuk [recitationId], termasuk yang sudah kedaluwarsa.
  ///
  /// Pemanggil yang memutuskan apakah entry basi masih layak dipakai saat
  /// jaringan gagal. JSON rusak dibuang supaya tidak terbaca berulang kali.
  CachedReciterTracks? read(int recitationId, {DateTime? now}) {
    final raw = _preferences.getString(_key(recitationId));
    if (raw == null) return null;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final cachedAt = DateTime.parse(decoded['cachedAt'] as String);
      final tracks = (decoded['tracks'] as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(ChapterAudioTrackModel.fromJson)
          .toList();

      return CachedReciterTracks(
        tracks: tracks,
        cachedAt: cachedAt,
        isFresh: (now ?? DateTime.now()).difference(cachedAt) < ttl,
      );
    } catch (_) {
      _preferences.remove(_key(recitationId));
      return null;
    }
  }

  Future<void> write(
    int recitationId,
    List<ChapterAudioTrackModel> tracks, {
    DateTime? now,
  }) {
    return _preferences.setString(
      _key(recitationId),
      jsonEncode({
        'cachedAt': (now ?? DateTime.now()).toIso8601String(),
        'tracks': tracks.map((track) => track.toJson()).toList(),
      }),
    );
  }

  String _key(int recitationId) => '$_keyPrefix$recitationId';
}

class CachedReciterTracks {
  final List<ChapterAudioTrackModel> tracks;
  final DateTime cachedAt;
  final bool isFresh;

  const CachedReciterTracks({
    required this.tracks,
    required this.cachedAt,
    required this.isFresh,
  });
}
