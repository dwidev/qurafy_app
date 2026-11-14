import '../entities/habit.dart';

/// Penjadwal notifikasi lokal untuk pengingat habit.
///
/// Implementasi berada di lapisan data karena memakai plugin notifikasi dan
/// penyimpanan ID per perangkat. Domain hanya tahu kontraknya.
abstract class HabitReminderScheduler {
  /// Menjadwalkan ulang seluruh habit: batalkan range habit, lalu pasang yang
  /// aktif. Habit yang sudah selesai hari ini mulai dari besok.
  Future<void> sync(List<Habit> habits, {required DateTime now});

  /// Membatalkan seluruh alarm habit. Dipakai saat logout.
  Future<void> cancelAll();
}
