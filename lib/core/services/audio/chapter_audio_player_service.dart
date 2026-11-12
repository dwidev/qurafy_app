import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import 'base_audio_player_service.dart';
import 'playable_audio_track.dart';

/// Pemutar audio full-surah per qari (`docs/api-contract.md` §2.12).
///
/// Antrean disusun dari daftar track qari yang sedang aktif. Setiap sumber
/// diberi tag [MediaItem] agar [ChapterAudioHandler] bisa menampilkan metadata
/// dan kontrol di notifikasi / layar kunci.
@lazySingleton
class ChapterAudioPlayerService extends BaseAudioPlayerService {
  AudioPlayer get _player => player;

  List<PlayableAudioTrack> _tracks = const [];
  final _tracksController =
      StreamController<List<PlayableAudioTrack>>.broadcast();
  final Map<int, Future<Uri?>> _artUriCache = {};

  List<PlayableAudioTrack> get tracks => _tracks;

  PlayableAudioTrack? get currentTrack {
    final index = _player.currentIndex;
    if (index == null || index < 0 || index >= _tracks.length) return null;
    return _tracks[index];
  }

  Stream<List<PlayableAudioTrack>> get tracksStream => _tracksController.stream;

  /// Memasang seluruh track qari sebagai antrean tanpa memulai pemutaran.
  Future<bool> loadQueue(
    List<PlayableAudioTrack> tracks, {
    int initialIndex = 0,
  }) async {
    final playable = tracks
        .where((track) => track.url.isNotEmpty)
        .toList(growable: false);
    if (playable.isEmpty) return false;

    _tracks = playable;
    _tracksController.add(_tracks);

    final safeIndex = initialIndex.clamp(0, playable.length - 1);
    final sources = playable
        .map(
          (track) =>
              AudioSource.uri(Uri.parse(track.url), tag: mediaItemOf(track)),
        )
        .toList(growable: false);

    try {
      await _player.setAudioSources(sources, initialIndex: safeIndex);
      return true;
    } catch (error) {
      debugPrint('Chapter audio gagal dimuat: $error');
      return false;
    }
  }

  /// Melompat ke [index] lalu memutar. Dipakai saat pengguna memilih surah.
  Future<void> playTrackAt(int index) async {
    if (index < 0 || index >= _tracks.length) return;
    await _player.seek(Duration.zero, index: index);
    unawaited(
      _player.play().catchError((Object error) {
        debugPrint('Chapter audio gagal diputar: $error');
      }),
    );
  }

  Future<void> seekToNext() async {
    if (_player.hasNext) await _player.seekToNext();
  }

  Future<void> seekToPrevious() async {
    if (_player.hasPrevious) await _player.seekToPrevious();
  }

  /// Metadata yang juga dipakai handler untuk notifikasi.
  static MediaItem mediaItemOf(PlayableAudioTrack track, {Uri? artUri}) {
    return MediaItem(
      id: track.id,
      album: track.album,
      title: track.title,
      duration: track.duration,
      artUri: artUri,
    );
  }

  /// Foto qari untuk artwork Now Playing. `audio_service` hanya membaca
  /// artwork dari file atau URL, jadi asset Flutter disalin sekali ke cache.
  Future<Uri?> artUriFor(int reciterId) {
    return _artUriCache.putIfAbsent(reciterId, () async {
      try {
        final directory = await getTemporaryDirectory();
        final file = File('${directory.path}/qurafy_reciter_$reciterId.jpg');
        if (!file.existsSync()) {
          final data = await rootBundle.load(
            'assets/images/reciters/$reciterId.jpg',
          );
          await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
        }
        return file.uri;
      } catch (error) {
        debugPrint('Artwork qari $reciterId tidak tersedia: $error');
        return null;
      }
    });
  }

  @override
  @disposeMethod
  void dispose() {
    _tracksController.close();
    super.dispose();
  }
}
