import 'package:equatable/equatable.dart';

import '../../../khatam/domain/entities/reading_session.dart';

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
class RefreshHomeGroupEvent extends HomeEvent {
  const RefreshHomeGroupEvent();
}

/// Ambil ulang plan/jadwal/progres saja, tanpa menyentuh grup.
///
/// Dipicu oleh kabar realtime [WatchPlanUpdatedUseCase] ketika plan baru dibuat
/// atau diubah. Dipisah dari [LoadHomeDataEvent] supaya kartu grup tidak ikut
/// berkedip saat hanya plan yang berubah.
class RefreshHomePlanEvent extends HomeEvent {
  const RefreshHomePlanEvent();
}
