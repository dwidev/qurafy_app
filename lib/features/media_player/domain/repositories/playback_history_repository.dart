import '../entities/playback_history_entry.dart';

/// Riwayat qari yang pernah diputar, disimpan di perangkat ini.
abstract class PlaybackHistoryRepository {
  /// Terbaru lebih dulu. Daftar rusak atau kosong menghasilkan list kosong.
  List<PlaybackHistoryEntry> readHistory();

  /// Mencatat [entry], lalu mengembalikan daftar terbaru yang sudah dinormalisasi.
  Future<List<PlaybackHistoryEntry>> record(PlaybackHistoryEntry entry);
}
