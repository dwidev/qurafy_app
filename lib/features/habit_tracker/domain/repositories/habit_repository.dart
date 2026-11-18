import '../entities/habit.dart';
import '../entities/habit_day.dart';
import '../entities/habit_entry_result.dart';
import '../entities/prayer_entry_result.dart';

abstract class HabitRepository {
  /// Daftar habit + checklist sholat hari ini. [from]/[to] `null` berarti
  /// server memakai bawaan kontrak (awal bulan lalu → hari ini).
  Future<HabitDay> getHabits({
    HabitStatus status = HabitStatus.active,
    DateTime? from,
    DateTime? to,
  });

  /// Menandai atau membatalkan satu sholat pada [date]. Server mengembalikan
  /// status absolut, jadi retry/double-tap aman.
  Future<PrayerEntryResult> setPrayerDone({
    required String prayerKey,
    required DateTime date,
    required bool done,
  });

  /// Membuat habit baru. Response server adalah habit lengkap dengan `id`.
  Future<Habit> createHabit(Habit draft);

  /// Mengubah field yang boleh diedit (§12.3). Response server adalah habit
  /// terbaru.
  Future<Habit> updateHabit(Habit habit);

  /// Menyetel progres absolut satu habit pada [date] (§12.4).
  Future<HabitEntryResult> setHabitEntry({
    required String habitId,
    required DateTime date,
    required int value,
  });

  /// Perubahan entry habit yang sudah dikonfirmasi server, dipancarkan setelah
  /// setiap tulis. Dipakai Home agar kartunya ikut berubah.
  Stream<HabitEntryResult> get onHabitEntryChanged;

  /// Perubahan checklist sholat yang sudah dikonfirmasi server, dipancarkan
  /// setelah setiap tulis. Dipakai Home agar kartunya ikut berubah.
  Stream<PrayerEntryResult> get onPrayerDoneChanged;

  /// Habit yang baru dibuat, dipancarkan setelah server mengonfirmasi. Dipakai
  /// Home agar kartunya ikut berubah tanpa memuat ulang seluruh halaman.
  Stream<Habit> get onHabitCreated;

  /// Habit yang diubah (mis. pin) setelah server mengonfirmasi.
  Stream<Habit> get onHabitUpdated;

  /// ID habit yang dihapus permanen.
  Stream<String> get onHabitDeleted;

  /// Menandai habit sebagai prioritas atau melepasnya (§12.3).
  Future<Habit> setHabitPinned({
    required String habitId,
    required bool isPinned,
  });

  /// Menghapus habit permanen beserta riwayatnya.
  Future<void> deleteHabit(String habitId);
}
