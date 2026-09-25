import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../domain/entities/focus_session.dart';

@lazySingleton
class FocusSessionLocalDataSource {
  final SharedPreferences _prefs;

  const FocusSessionLocalDataSource(this._prefs);

  Future<void> save(FocusSession session) async {
    final json = <String, dynamic>{
      'scheduleId': session.scheduleId,
      'startedAt': session.startedAtMillis,
      'accumulatedSeconds': session.accumulatedSeconds,
      'isPlaying': session.isPlaying,
      'isFocusMode': session.isFocusMode,
      'targetTitle': session.targetTitle,
      'endSurah': session.endSurah,
      'endVerse': session.endVerse,
      'endPage': session.endPage,
    };
    await _prefs.setString(StorageKeys.focusSession, jsonEncode(json));
  }

  FocusSession? load() {
    final raw = _prefs.getString(StorageKeys.focusSession);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return FocusSession(
        scheduleId: map['scheduleId'] as String? ?? '',
        startedAtMillis: map['startedAt'] as int? ?? 0,
        accumulatedSeconds: map['accumulatedSeconds'] as int? ?? 0,
        isPlaying: map['isPlaying'] as bool? ?? false,
        isFocusMode: map['isFocusMode'] as bool? ?? false,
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
}
