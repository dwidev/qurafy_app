import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/reader/reading_session_draft.dart';
import '../../../quran/domain/entities/position.dart';

/// Persist lokal untuk draft sesi baca (mushaf fisik + reader digital).
///
/// Memakai satu key SharedPreferences (`StorageKeys.focusSession`, nilai
/// `read_focus_session`) yang dipertahankan dari `FocusSessionLocalDataSource`
/// agar draft sesi yang sedang berjalan tidak hilang saat upgrade.
@lazySingleton
class ReadingSessionDraftLocalDataSource {
  final SharedPreferences _prefs;

  const ReadingSessionDraftLocalDataSource(this._prefs);

  Future<void> save(ReadingSessionDraft draft) async {
    final json = <String, dynamic>{
      'kind': draft.kind.name,
      'key': draft.key,
      'durationSeconds': draft.durationSeconds,
      'isFocusMode': draft.isFocusMode,
      'isPlaying': draft.isPlaying,
      'startPosition': draft.startPosition?.toJson(),
      'currentPosition': draft.currentPosition?.toJson(),
      'progressFraction': draft.progressFraction,
      'startedAtMillis': draft.startedAtMillis,
      'accumulatedSeconds': draft.accumulatedSeconds,
      'targetTitle': draft.targetTitle,
      'endSurah': draft.endSurah,
      'endVerse': draft.endVerse,
      'endPage': draft.endPage,
    };
    await _prefs.setString(StorageKeys.focusSession, jsonEncode(json));
  }

  Future<ReadingSessionDraft?> load() async {
    final raw = _prefs.getString(StorageKeys.focusSession);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return ReadingSessionDraft(
        kind: _parseKind(map['kind'] as String?),
        key: map['key'] as String? ?? '',
        durationSeconds: map['durationSeconds'] as int? ?? 0,
        isFocusMode: map['isFocusMode'] as bool? ?? false,
        isPlaying: map['isPlaying'] as bool? ?? true,
        startPosition: _parsePosition(map['startPosition']),
        currentPosition: _parsePosition(map['currentPosition']),
        progressFraction: (map['progressFraction'] as num?)?.toDouble(),
        startedAtMillis: map['startedAtMillis'] as int?,
        accumulatedSeconds: map['accumulatedSeconds'] as int?,
        targetTitle: map['targetTitle'] as String?,
        endSurah: map['endSurah'] as int?,
        endVerse: map['endVerse'] as int?,
        endPage: map['endPage'] as int?,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() async {
    await _prefs.remove(StorageKeys.focusSession);
  }

  ReadingSessionKind _parseKind(String? raw) {
    // Default ke `physical` supaya draft lama (dari FocusSession, yang tidak
    // punya field `kind`) tetap terbaca sebagai sesi mushaf fisik.
    return ReadingSessionKind.values.firstWhere(
      (k) => k.name == raw,
      orElse: () => ReadingSessionKind.physical,
    );
  }

  Position? _parsePosition(dynamic raw) {
    if (raw is! Map<String, dynamic>) return null;
    return Position.fromJson(raw);
  }
}
