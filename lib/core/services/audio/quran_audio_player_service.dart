import 'dart:async';

import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';

import '../../../features/quran/domain/entities/verse.dart';

@lazySingleton
class QuranAudioPlayerService {
  final AudioPlayer _player = AudioPlayer();

  List<Verse> _currentPlaylistVerses = [];
  int? _currentVerseIndex;
  StreamSubscription? _positionSub;
  StreamSubscription? _indexSub;

  final _wordPositionController = StreamController<int?>.broadcast();
  final _activeVerseController = StreamController<Verse?>.broadcast();

  AudioPlayer get player => _player;
  List<Verse> get currentPlaylistVerses => _currentPlaylistVerses;
  int? get currentVerseIndex => _currentVerseIndex;
  Verse? get currentVerse =>
      (_currentVerseIndex != null &&
          _currentVerseIndex! >= 0 &&
          _currentVerseIndex! < _currentPlaylistVerses.length)
      ? _currentPlaylistVerses[_currentVerseIndex!]
      : null;

  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<int?> get activeVerseIndexStream => _player.currentIndexStream;
  Stream<int?> get activeWordPositionStream => _wordPositionController.stream;
  Stream<Verse?> get activeVerseStream => _activeVerseController.stream;

  QuranAudioPlayerService() {
    _initStreams();
  }

  void _initStreams() {
    _indexSub = _player.currentIndexStream.listen((index) {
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

  Future<void> playVerseList(
    List<Verse> verses, {
    int startIndex = 0,
    bool autoPlay = true,
  }) async {
    final validVerses = verses.where((v) => v.fullAudioUrl != null).toList();
    if (validVerses.isEmpty) return;

    _currentPlaylistVerses = validVerses;

    int targetIndex = 0;
    if (startIndex < verses.length) {
      final targetVerse = verses[startIndex];
      final found = validVerses.indexWhere((v) => v.id == targetVerse.id);
      if (found != -1) targetIndex = found;
    }

    try {
      final audioSources = validVerses.map((v) {
        return AudioSource.uri(Uri.parse(v.fullAudioUrl!), tag: v);
      }).toList();

      await _player.setAudioSources(audioSources, initialIndex: targetIndex);

      if (autoPlay) {
        await _player.play();
      }
    } catch (e) {
      debugPrint("$e");
      // Audio playback initialization error handled silently
    }
  }

  /// Menyambung playlist yang sedang diputar dengan ayat dari halaman
  /// berikutnya. Ayat yang sudah ada dilewati dan index aktif tidak berubah,
  /// jadi audio tidak berhenti di ayat terakhir halaman yang sedang dimuat.
  ///
  /// Bila sumber gagal ditambahkan, daftar internal dikembalikan ke keadaan
  /// semula agar percobaan sinkronisasi berikutnya tidak menganggap ayat itu
  /// sudah masuk playlist.
  Future<List<Verse>> appendVerses(List<Verse> verses) async {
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

  Future<void> playVerse(Verse verse) async {
    final url = verse.fullAudioUrl;
    if (url == null) return;

    _currentPlaylistVerses = [verse];
    _currentVerseIndex = 0;
    _activeVerseController.add(verse);

    try {
      await _player.setUrl(url);
      await _player.play();
    } catch (_) {
      // Silent error fallback
    }
  }

  Future<void> playSample(String sampleUrl) async {
    try {
      await _player.stop();
      _currentPlaylistVerses = [];
      _currentVerseIndex = null;
      _activeVerseController.add(null);
      await _player.setUrl(sampleUrl);
      await _player.play();
    } catch (_) {
      // Silent error fallback
    }
  }

  Future<void> play() async {
    await _player.play();
  }

  Future<void> pause() async {
    await _player.pause();
  }

  Future<void> togglePlay() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  Future<void> stop() async {
    // Kosongkan playlist lebih dulu: `_player.stop()` bisa memancarkan ulang
    // `currentIndexStream` dengan index lama, dan listener index akan
    // memunculkan lagi ayat yang baru saja ditutup (butuh dua kali close).
    _currentPlaylistVerses = [];
    _currentVerseIndex = null;
    _activeVerseController.add(null);
    _wordPositionController.add(null);
    await _player.stop();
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

  Future<void> seek(Duration position) async {
    await _player.seek(position);
  }

  @disposeMethod
  void dispose() {
    _positionSub?.cancel();
    _indexSub?.cancel();
    _wordPositionController.close();
    _activeVerseController.close();
    _player.dispose();
  }
}
