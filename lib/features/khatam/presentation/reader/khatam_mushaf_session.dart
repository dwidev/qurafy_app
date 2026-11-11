import 'package:flutter/widgets.dart';

import '../../../../core/reader/save_context.dart';

/// Apa yang dilakukan `KhatamMushafPage` saat sesinya **disimpan** atau
/// **dituntaskan**.
///
/// Halaman mushaf sesi punya dua "pemilik" sesi yang berbeda endpoint-nya:
/// jadwal personal (`TodayScheduleBloc`, `POST .../schedules/{id}/sessions`)
/// dan porsi Khatam Bareng (`GroupReadingSessionBloc`,
/// `POST /groups/{groupId}/sessions`, §3.20.20). Semua bagian lain — timer,
/// tutorial, konfirmasi target, batas halaman, blur ayat, lembar ayat,
/// konfirmasi keluar — identik untuk keduanya.
///
/// Karena itu endpoint **tidak** dicabang dengan `if (isGroup)` di dalam
/// halaman, melainkan disuntikkan lewat antarmuka ini. Pola yang sama dipakai
/// [QfVerseReaderShell] lewat `ReaderSavePolicy`/`ReaderCompletionPolicy`.
abstract class KhatamMushafSession {
  /// `true` bila porsi ini punya endpoint simpan — dasar aksi "Simpan sesi"
  /// dan "Selesaikan sesi" di lembar ayat. Tamu tidak pernah menampilkannya.
  bool get canSave;

  /// Simpan sesi berjalan. Dipanggil dari aksi "Simpan sesi" di lembar ayat.
  ///
  /// Implementasi bertanggung jawab atas status UI-nya sendiri (menunggu,
  /// lalu menutup halaman) — halaman mushaf tidak tahu bloc mana yang dipakai.
  Future<void> save(SaveContext context);

  /// Tuntaskan sesi (ayat terakhir target tercapai).
  ///
  /// Personal memakai alur refleksi + emoji; grup langsung menyimpan lalu
  /// ditutup karena relay tidak punya endpoint completion plan.
  Future<void> complete(BuildContext context, SaveContext saveContext);

  /// Bebaskan sumber daya yang dimiliki implementasi (bloc milik halaman).
  void dispose();
}
