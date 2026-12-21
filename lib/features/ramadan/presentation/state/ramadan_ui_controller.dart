import 'package:flutter/foundation.dart';

import '../../data/ramadan_mock_data.dart';
import '../../domain/entities/ramadan_day_record.dart';
import '../../domain/entities/ramadan_plan_config.dart';
import '../../domain/entities/ramadan_progress_profile.dart';
import 'ramadan_preview_mode.dart';

/// Status tampilan lokal untuk mendukung simulasi state siap, memuat, kosong,
/// dan galat secara deterministik tanpa panggilan jaringan.
enum RamadanViewStatus { ready, loading, empty, error }

/// Pengelola state UI lokal Mode Ramadan 1448 H dalam memori.
///
/// Menjaga konsistensi aksi antar layar (memulai atau mengubah rencana, toggle
/// check-in tilawah/puasa/tarawih, serta pengaturan pengingat) tanpa memanggil
/// API atau menyimpan preferensi lokal.
///
/// TODO(ramadan-api): Migrasikan pengelolaan state ini ke BLoC + UseCase yang
/// terhubung ke endpoint backend Mode Ramadan saat integrasi dimulai.
class RamadanUiController extends ChangeNotifier {
  RamadanUiController._() : _profile = RamadanMockData.initialProfile();

  static final RamadanUiController instance = RamadanUiController._();

  RamadanViewStatus _status = RamadanViewStatus.ready;
  RamadanProgressProfile _profile;

  /// Status tampilan saat ini.
  RamadanViewStatus get status => _status;

  /// Profil progres Ramadan aktif di memori.
  RamadanProgressProfile get profile => _profile;

  /// Mengubah status tampilan (dipakai untuk pratinjau/pengujian state kosong,
  /// memuat, atau galat).
  void setStatus(RamadanViewStatus nextStatus) {
    if (_status == nextStatus) return;
    _status = nextStatus;
    notifyListeners();
  }

  /// Memulihkan tampilan ke state siap dengan data profil saat ini.
  void retry() {
    _status = RamadanViewStatus.ready;
    notifyListeners();
  }

  /// Membalik status check-in untuk hari Ramadan berjalan.
  void toggleTodayCheckIn(RamadanCheckInType type) {
    toggleDayCheckIn(_profile.currentDay, type);
  }

  /// Membalik status satu item check-in pada hari tertentu (`1..currentDay`)
  /// dan menyelaraskan statistik halaman, juz, serta streak lokal.
  void toggleDayCheckIn(int day, RamadanCheckInType type) {
    if (day < 1 || day > _profile.currentDay) return;
    final current = _profile.dayRecord(day);
    final updated = switch (type) {
      RamadanCheckInType.tilawah => current.copyWith(
        tilawahDone: !current.tilawahDone,
        pagesRead: !current.tilawahDone ? current.targetPages : 10,
      ),
      RamadanCheckInType.puasa => current.copyWith(
        puasaDone: !current.puasaDone,
      ),
      RamadanCheckInType.tarawih => current.copyWith(
        tarawihDone: !current.tarawihDone,
      ),
    };

    final updatedDays = List<RamadanDayRecord>.from(_profile.days);
    updatedDays[day - 1] = updated;

    final pageDelta = updated.pagesRead - current.pagesRead;
    final nextPages = (_profile.completedPages + pageDelta).clamp(0, 604);
    final nextJuz = (nextPages / 30).floor().clamp(0, 30);
    final nextStreak = _computeStreak(updatedDays, _profile.currentDay);

    _profile = _profile.copyWith(
      days: updatedDays,
      completedPages: nextPages,
      completedJuz: nextJuz,
      streakDays: nextStreak,
      presenceTrophyAchieved: true,
      khatamTrophyAchieved: nextJuz >= 30,
    );
    _status = RamadanViewStatus.ready;
    notifyListeners();
  }

  /// Memulai atau memperbarui rencana khatam Ramadan lokal dan menyelaraskan
  /// target halaman harian pada jadwal yang belum lewat.
  void savePlan(RamadanPlanConfig config) {
    final activeConfig = config.copyWith(
      isActive: true,
      startedAtDay: config.startedAtDay ?? _profile.currentDay,
    );

    final updatedDays = [
      for (final record in _profile.days)
        record.day >= _profile.currentDay
            ? record.copyWith(targetPages: activeConfig.pagesPerDay)
            : record,
    ];

    _profile = _profile.copyWith(plan: activeConfig, days: updatedDays);
    _status = RamadanViewStatus.ready;
    notifyListeners();
  }

  /// Mengubah status aktif/belum dimulai pada rencana (untuk simulasi pratinjau
  /// dan pengujian kedua kondisi layar rencana).
  void setPlanActive(bool isActive) {
    _profile = _profile.copyWith(
      plan: _profile.plan.copyWith(
        isActive: isActive,
        clearStartedAtDay: !isActive,
      ),
    );
    notifyListeners();
  }

  /// Mengubah toggle pengingat tilawah harian (simulasi lokal).
  void toggleTilawahReminder(bool enabled) {
    _profile = _profile.copyWith(
      reminders: _profile.reminders.copyWith(tilawahEnabled: enabled),
    );
    notifyListeners();
  }

  /// Mengubah toggle pengingat imsak & berbuka (simulasi lokal).
  void toggleImsakIftarReminder(bool enabled) {
    _profile = _profile.copyWith(
      reminders: _profile.reminders.copyWith(imsakIftarEnabled: enabled),
    );
    notifyListeners();
  }

  /// Mengubah toggle pengingat salat tarawih (simulasi lokal).
  void toggleTarawihReminder(bool enabled) {
    _profile = _profile.copyWith(
      reminders: _profile.reminders.copyWith(tarawihEnabled: enabled),
    );
    notifyListeners();
  }

  /// Mengembalikan seluruh state controller dan pratinjau tema ke nilai awal.
  void reset() {
    _status = RamadanViewStatus.ready;
    _profile = RamadanMockData.initialProfile();
    RamadanPreviewMode.instance.reset();
    notifyListeners();
  }

  /// Menghitung streak beruntun menuju [currentDay]; hari berjalan yang belum
  /// ditandai selesai tetap mempertahankan streak hari sebelumnya.
  int _computeStreak(List<RamadanDayRecord> days, int currentDay) {
    var streak = 0;
    final startDay = days[currentDay - 1].isCompleted
        ? currentDay
        : currentDay - 1;
    for (var day = startDay; day >= 1; day--) {
      if (days[day - 1].isCompleted) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }
}
