import 'dart:async';

import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';

import '../../../features/quran/domain/entities/verse.dart';

import 'base_audio_player_service.dart';

@lazySingleton
class QuranAudioPlayerService extends BaseAudioPlayerService {
  AudioPlayer get _player => super.player;

  List<Verse> _currentPlaylistVerses = [];
  int? _currentVerseIndex;
  StreamSubscription? _positionSub;
  StreamSubscription? _indexSub;

  /// Antrean operasi playlist. `setAudioSources` dan `addAudioSources` tidak
  /// boleh berjalan bersamaan: append halaman berikutnya yang datang saat
  /// playlist baru sedang dipasang bisa membuat index melompat ke ayat
  /// halaman berikutnya dan mushaf langsung berganti halaman.
  Future<void> _playerQueue = Future<void>.value();

  /// True selama sumber playlist baru sedang dipasang. `just_audio` masih
  /// memancarkan index dari sequence lama saat itu; index ter sebut bila
  /// dipetakan ke playlist baru menunjuk ayat yang salah, sehingga pembaca
  /// sempat menggulir ke ayat terakhir yang diputar sebelumnya.
  bool _isSettingPlaylist = false;

  final _wordPositionController = StreamController<int?>.broadcast();
  final _activeVerseController = StreamController<Verse?>.broadcast();

  List<Verse> get currentPlaylistVerses => _currentPlaylistVerses;
  int? get currentVerseIndex => _currentVerseIndex;
  Verse? get currentVerse =>
      (_currentVerseIndex != null &&
          _currentVerseIndex! >= 0 &&
          _currentVerseIndex! < _currentPlaylistVerses.length)
      ? _currentPlaylistVerses[_currentVerseIndex!]
      : null;

  Stream<int?> get activeVerseIndexStream => _player.currentIndexStream;
  Stream<int?> get activeWordPositionStream => _wordPositionController.stream;
  Stream<Verse?> get activeVerseStream => _activeVerseController.stream;

  QuranAudioPlayerService() {
    _initStreams();
  }

  void _initStreams() {
    _indexSub = _player.currentIndexStream.listen((index) {
      if (_isSettingPlaylist) return;
      _currentVerseIndex = index;
      if (index != null &&
          index >= 0 &&
          index < _currentPlaylistVerses.length) {
        _activeVerseController.add(_currentPlaylistVerses[index]);
      } else if (index == null && _currentPlaylistVerses.isEmpty) {
        _activeVerseController.add(null);
      }
      _wordPositionController.add(null);
    });

    _positionSub = _player.positionStream.listen((pos) {
      final verse = currentVerse;
      if (verse == null || verse.audio == null) {
        _wordPositionController.add(null);
        return;
      }

      final segments = verse.audio?.segments ?? [];
      if (segments.isEmpty) {
        _wordPositionController.add(null);
        return;
      }

      final currentMs = pos.inMilliseconds;
      int? activeWord;

      // Kata aktif = segmen terakhir yang sudah mulai, dan bertahan sampai
      // kata berikutnya mulai. Dengan begitu highlight tidak berkedip ke null
      // saat ada jeda kecil antar-segmen.
      if (currentMs >= segments.first.startMs &&
          currentMs <= segments.last.endMs) {
        activeWord = segments.first.wordPosition;
        for (final segment in segments) {
          if (currentMs >= segment.startMs) {
            activeWord = segment.wordPosition;
          } else {
            break;
          }
        }
      }

      _wordPositionController.add(activeWord);
    });
  }

  /// Mengembalikan `false` bila playlist gagal dimuat, supaya pemanggil bisa
  /// menampilkan status error alih-alih diam.
  Future<bool> playVerseList(
    List<Verse> verses, {
    int startIndex = 0,
    bool autoPlay = true,
  }) {
    return _enqueue(
      () => _playVerseList(verses, startIndex: startIndex, autoPlay: autoPlay),
    );
  }

  Future<T> _enqueue<T>(Future<T> Function() operation) {
    final result = _playerQueue.then((_) => operation());
    _playerQueue = result.then<void>((_) {}).catchError((_) {});
    return result;
  }

  /// Memasang playlist baru lalu memancarkan ayat awal secara eksplisit,
  /// karena index dari sequence lama diabaikan selama pemasangan.
  Future<bool> _playVerseList(
    List<Verse> verses, {
    required int startIndex,
    required bool autoPlay,
  }) async {
    final validVerses = verses.where((v) => v.fullAudioUrl != null).toList();
    if (validVerses.isEmpty) return false;

    _currentPlaylistVerses = validVerses;

    int targetIndex = 0;
    if (startIndex < verses.length) {
      final targetVerse = verses[startIndex];
      final found = validVerses.indexWhere((v) => v.id == targetVerse.id);
      if (found != -1) targetIndex = found;
    }

    final audioSources = validVerses.map((v) {
      return AudioSource.uri(Uri.parse(v.fullAudioUrl!), tag: v);
    }).toList();

    _isSettingPlaylist = true;
    try {
      await _player.setAudioSources(audioSources, initialIndex: targetIndex);
    } catch (e) {
      debugPrint("$e");
      return false;
    } finally {
      _isSettingPlaylist = false;
    }

    _currentVerseIndex = targetIndex;
    _activeVerseController.add(validVerses[targetIndex]);
    _wordPositionController.add(null);

    if (autoPlay) {
      unawaited(
        _player.play().catchError((Object error) => debugPrint('$error')),
      );
    }
    return true;
  }

  /// Menyambung playlist yang sedang diputar dengan ayat dari halaman
  /// berikutnya. Ayat yang sudah ada dilewati dan index aktif tidak berubah,
  /// jadi audio tidak berhenti di ayat terakhir halaman yang sedang dimuat.
  ///
  /// Bila sumber gagal ditambahkan, daftar internal dikembalikan ke keadaan
  /// semula agar percobaan sinkronisasi berikutnya tidak menganggap ayat itu
  /// sudah masuk playlist.
  Future<List<Verse>> appendVerses(List<Verse> verses) {
    return _enqueue(() => _appendVerses(verses));
  }

  Future<List<Verse>> _appendVerses(List<Verse> verses) async {
    if (_currentPlaylistVerses.isEmpty) return const [];

    final existingIds = _currentPlaylistVerses.map((v) => v.id).toSet();
    final newVerses = verses
        .where((v) => v.fullAudioUrl != null && !existingIds.contains(v.id))
        .toList();
    if (newVerses.isEmpty) return const [];

    _currentPlaylistVerses = [..._currentPlaylistVerses, ...newVerses];
    try {
      await _player.addAudioSources(
        newVerses
            .map((v) => AudioSource.uri(Uri.parse(v.fullAudioUrl!), tag: v))
            .toList(),
      );
    } catch (e) {
      debugPrint('$e');
      _currentPlaylistVerses = _currentPlaylistVerses.sublist(
        0,
        _currentPlaylistVerses.length - newVerses.length,
      );
      return const [];
    }
    return newVerses;
  }

  Future<bool> playVerse(Verse verse) {
    return _enqueue(() => _playVerse(verse));
  }

  Future<bool> _playVerse(Verse verse) async {
    final url = verse.fullAudioUrl;
    if (url == null) return false;

    _currentPlaylistVerses = [verse];
    _currentVerseIndex = 0;
    _activeVerseController.add(verse);

    try {
      await _player.setUrl(url);
      unawaited(
        _player.play().catchError((Object error) => debugPrint('$error')),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> playSample(String sampleUrl) {
    return _enqueue(() async {
      try {
        await _player.stop();
        _currentPlaylistVerses = [];
        _currentVerseIndex = null;
        _activeVerseController.add(null);
        await _player.setUrl(sampleUrl);
        await _player.seek(Duration.zero);
        unawaited(
          _player.play().catchError((Object error) => debugPrint('$error')),
        );
      } catch (_) {
        // Silent error fallback
      }
    });
  }

  @override
  Future<void> stop() {
    // Kosongkan playlist lebih dulu: `_player.stop()` bisa memancarkan ulang
    // `currentIndexStream` dengan index lama, dan listener index akan
    // memunculkan lagi ayat yang baru saja ditutup (butuh dua kali close).
    _currentPlaylistVerses = [];
    _currentVerseIndex = null;
    _activeVerseController.add(null);
    _wordPositionController.add(null);
    return _enqueue(() => _player.stop());
  }

  Future<void> seekToNext() async {
    if (_player.hasNext) {
      await _player.seekToNext();
    }
  }

  Future<void> seekToPrevious() async {
    if (_player.hasPrevious) {
      await _player.seekToPrevious();
    }
  }

  @override
  @disposeMethod
  void dispose() {
    _positionSub?.cancel();
    _indexSub?.cancel();
    _wordPositionController.close();
    _activeVerseController.close();
    super.dispose();
  }
}
