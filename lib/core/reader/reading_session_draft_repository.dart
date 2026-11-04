import 'reading_session_draft.dart';

/// Kontrak persist/recovery draft sesi baca (mushaf fisik & reader digital).
///
/// Shell (`PhysicalTimerShell`, `QfVerseReaderShell`) hanya bergantung pada interface
/// ini — bukan pada data source — supaya layer UI tidak menyentuh penyimpanan
/// secara langsung. Implementasinya ada di feature `read`
/// (`ReadingSessionDraftRepositoryImpl`).
abstract class ReadingSessionDraftRepository {
  /// Simpan snapshot sesi untuk recovery (biasanya saat app ke background).
  Future<void> save(ReadingSessionDraft draft);

  /// Muat snapshot sesi tersimpan, atau `null` bila tidak ada / rusak.
  Future<ReadingSessionDraft?> load();

  /// Hapus draft (saat sesi selesai atau dibatalkan).
  Future<void> clear();
}
