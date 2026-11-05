/// Nilai filter timeline rencana khatam.
///
/// Empat pilihan di sheet filter, dan `today` **bukan** status jadwal: ia
/// menyaring rentang tanggal lewat `from=today` dengan `status=all`
/// (`docs/api-contract.md` §3.9). Konstanta ini satu-satunya sumber nilai —
/// BLoC memakainya untuk menerjemahkan ke query, UI memakainya untuk memilih
/// chip yang menyala.
abstract final class ScheduleFilter {
  /// Seluruh jadwal, tanpa batas tanggal.
  static const String all = 'all';

  /// Sisa perjalanan mulai hari ini sampai target.
  static const String today = 'today';

  /// Jadwal yang belum dibaca.
  static const String upcoming = 'upcoming';

  /// Jadwal yang sudah selesai.
  static const String completed = 'completed';

  /// Semua nilai yang sah, urut seperti di sheet filter.
  static const List<String> values = [today, all, upcoming, completed];

  /// Status yang dikirim ke server untuk [filter]. `today` mengirim `all`.
  static String wireStatus(String filter) => filter == today ? all : filter;
}
