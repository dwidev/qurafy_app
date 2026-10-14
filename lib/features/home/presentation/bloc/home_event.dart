import 'package:equatable/equatable.dart';

import '../../../khatam/domain/entities/reading_session.dart';
import '../../../khatam_group/domain/entities/group_changed_event.dart';

abstract class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

class LoadHomeDataEvent extends HomeEvent {
  final bool forceRefresh;

  const LoadHomeDataEvent({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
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
