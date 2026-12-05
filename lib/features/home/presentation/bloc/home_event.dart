import 'package:equatable/equatable.dart';

import '../../../khatam/domain/entities/reading_session.dart';
import '../../../khatam_group/domain/entities/group_changed_event.dart';
import '../../../habit_tracker/domain/entities/habit.dart';
import '../../../habit_tracker/domain/entities/habit_entry_result.dart';
import '../../../habit_tracker/domain/entities/prayer_entry_result.dart';

abstract class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

class LoadHomeDataEvent extends HomeEvent {
  final bool forceRefresh;

  /// Kode bahasa aktif (`id`/`en`) untuk teks pengingat habit.
  final String language;

  const LoadHomeDataEvent({this.forceRefresh = false, required this.language});

  @override
  List<Object?> get props => [forceRefresh, language];
}

class HomePlanCancelledEvent extends HomeEvent {
  const HomePlanCancelledEvent();
}

class ApplyHomeSessionCreatedEvent extends HomeEvent {
  final ReadingSession session;

  const ApplyHomeSessionCreatedEvent(this.session);

  @override
  List<Object?> get props => [session];
}

/// Ambil ulang data grup Khatam Bareng saja, tanpa menyentuh plan/jadwal/progres.
///
/// Dipicu oleh kabar realtime [WatchGroupChangedUseCase] ketika ada perubahan di
/// halaman Khatam Group. Dipisah dari [LoadHomeDataEvent] supaya kartu lain tidak
/// berkedip saat hanya grup yang berubah.
///
/// Membawa [change] supaya bila server sudah mengembalikan grup terbaru
/// (`GroupChangedEvent.group`), grup itu bisa dipakai langsung tanpa memanggil
/// ulang `groups/me`. Fetch hanya terjadi untuk perubahan yang tak membawa grup
/// (mis. keluar/hapus) atau sekadar progres kolektif.
class RefreshHomeGroupEvent extends HomeEvent {
  final GroupChangedEvent change;

  const RefreshHomeGroupEvent(this.change);

  @override
  List<Object?> get props => [change];
}

/// Ambil ulang plan/jadwal/progres saja, tanpa menyentuh grup.
///
/// Dipicu oleh kabar realtime [WatchPlanUpdatedUseCase] ketika plan baru dibuat
/// atau diubah. Dipisah dari [LoadHomeDataEvent] supaya kartu grup tidak ikut
/// berkedip saat hanya plan yang berubah.
class RefreshHomePlanEvent extends HomeEvent {
  const RefreshHomePlanEvent();
}

/// Menandai/membatalkan satu sholat dari quick action kartu Habit di Home.
class ToggleHomePrayerEvent extends HomeEvent {
  final String prayerKey;
  final DateTime date;
  final bool done;

  const ToggleHomePrayerEvent({
    required this.prayerKey,
    required this.date,
    required this.done,
  });

  @override
  List<Object?> get props => [prayerKey, date, done];
}

/// Habit baru dibuat dari layar Habit Tracker; kartu Home ikut diperbarui.
class HabitCreatedHomeEvent extends HomeEvent {
  final Habit habit;

  const HabitCreatedHomeEvent(this.habit);

  @override
  List<Object?> get props => [habit];
}

/// Entry habit berubah di layar lain; kartu Home ikut diperbarui.
class HabitEntryChangedHomeEvent extends HomeEvent {
  final HabitEntryResult entry;

  const HabitEntryChangedHomeEvent(this.entry);

  @override
  List<Object?> get props => [entry];
}

/// Checklist sholat berubah di layar lain; kartu Home ikut diperbarui.
class PrayerDoneChangedHomeEvent extends HomeEvent {
  final PrayerEntryResult entry;

  const PrayerDoneChangedHomeEvent(this.entry);

  @override
  List<Object?> get props => [entry];
}

/// Menulis progres habit dari quick action kartu Habit di Home.
class SetHomeHabitEntryEvent extends HomeEvent {
  final String habitId;
  final DateTime date;
  final int value;

  const SetHomeHabitEntryEvent({
    required this.habitId,
    required this.date,
    required this.value,
  });

  @override
  List<Object?> get props => [habitId, date, value];
}

/// Habit diubah (mis. pin dilepas/dipasang) dari layar Habit Tracker.
class HabitUpdatedHomeEvent extends HomeEvent {
  final Habit habit;

  const HabitUpdatedHomeEvent(this.habit);

  @override
  List<Object?> get props => [habit];
}

/// Habit dihapus permanen; kartu Home ikut membuangnya.
class HabitDeletedHomeEvent extends HomeEvent {
  final String habitId;

  const HabitDeletedHomeEvent(this.habitId);

  @override
  List<Object?> get props => [habitId];
}

/// Muat agenda satu tanggal untuk intip kalender di Home.
///
/// [date] berformat `yyyy-MM-dd` sesuai `GET /api/v1/calendar/day`.
class LoadHomeCalendarDayEvent extends HomeEvent {
  final String date;

  const LoadHomeCalendarDayEvent(this.date);

  @override
  List<Object?> get props => [date];
}

/// Muat penanda bulanan untuk intip kalender di Home.
///
/// [month] berformat `yyyy-MM` sesuai `GET /api/v1/calendar`.
class LoadHomeCalendarMonthEvent extends HomeEvent {
  final String month;

  const LoadHomeCalendarMonthEvent(this.month);

  @override
  List<Object?> get props => [month];
}
