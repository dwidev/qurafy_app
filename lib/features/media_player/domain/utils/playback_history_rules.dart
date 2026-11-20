import '../entities/playback_history_entry.dart';

/// Jumlah entri riwayat yang disimpan di perangkat.
const playbackHistoryLimit = 20;

/// Aturan penggabungan riwayat putar.
extension PlaybackHistoryMerge on List<PlaybackHistoryEntry> {
  /// Menyisipkan [entry] di depan, membuang entri qari yang sama (surah lain),
  /// lalu memotong daftar pada [limit].
  List<PlaybackHistoryEntry> mergedWith(
    PlaybackHistoryEntry entry, {
    int limit = playbackHistoryLimit,
  }) {
    return [
      entry,
      ...where((existing) => !existing.hasSameReciterAs(entry)),
    ].take(limit).toList(growable: false);
  }
}
