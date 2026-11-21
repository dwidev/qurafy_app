import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/storage/qurafy_preference_store.dart';
import '../../domain/entities/playback_history_entry.dart';
import '../../domain/repositories/playback_history_repository.dart';
import '../../domain/utils/playback_history_rules.dart';
import '../models/playback_history_model.dart';

/// Menyimpan riwayat putar sebagai satu JSON list lewat [QurafyPreferenceStore].
///
/// Riwayat bersifat per perangkat, sama seperti preferensi pemutar: tidak ada
/// `userId` di kunci penyimpanan.
@LazySingleton(as: PlaybackHistoryRepository)
class PlaybackHistoryRepositoryImpl implements PlaybackHistoryRepository {
  final QurafyPreferenceStore _store;

  const PlaybackHistoryRepositoryImpl(this._store);

  @override
  List<PlaybackHistoryEntry> readHistory() {
    final raw = _store.read<String>(StorageKeys.playbackHistory);
    if (raw == null || raw.isEmpty) return const [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const [];
      return decoded
          .map(PlaybackHistoryModel.fromJson)
          .whereType<PlaybackHistoryEntry>()
          .toList(growable: false);
    } catch (error) {
      debugPrint('[PlaybackHistory] read failed, mulai kosong: $error');
      return const [];
    }
  }

  @override
  Future<List<PlaybackHistoryEntry>> record(PlaybackHistoryEntry entry) async {
    final merged = readHistory().mergedWith(entry);
    await _store.write(
      StorageKeys.playbackHistory,
      jsonEncode(merged.map(PlaybackHistoryModel.toJson).toList()),
    );
    return merged;
  }
}
