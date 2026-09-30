import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/notification_unread_count.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../domain/usecases/get_unread_count_use_case.dart';
import 'notification_badge_event.dart';
import 'notification_badge_state.dart';

/// Lencana pada ikon lonceng.
///
/// Angkanya **selalu** dari `GET /notifications/unread-count`, tidak pernah
/// diturunkan dari daftar yang sudah dimuat: halaman pertama hanya memuat
/// sepuluh baris, sehingga angkanya akan salah begitu ada lebih dari sepuluh
/// yang belum dibaca.
@injectable
class NotificationBadgeBloc
    extends Bloc<NotificationBadgeEvent, NotificationBadgeState> {
  final GetUnreadCountUseCase _getUnreadCount;
  final NotificationRepository _repository;

  StreamSubscription<NotificationUnreadCount>? _subscription;

  NotificationBadgeBloc(this._getUnreadCount, this._repository)
    : super(const NotificationBadgeState()) {
    on<NotificationBadgeLoadRequested>(_onLoad);
    on<NotificationBadgeRefreshRequested>(_onRefresh);
    on<NotificationBadgeUnreadCountReceived>(_onReceived);

    // Penandaan baca terjadi di layar lain, jadi lencana tidak bisa menunggu
    // dipanggil ulang: repository yang memberi tahu.
    _subscription = _repository.onUnreadCountChanged.listen(
      (count) => add(NotificationBadgeUnreadCountReceived(count)),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }

  Future<void> _onLoad(
    NotificationBadgeLoadRequested event,
    Emitter<NotificationBadgeState> emit,
  ) async {
    final cached = _repository.cachedUnreadCount;
    if (cached != null) emit(NotificationBadgeState(unreadCount: cached));
    await _refresh(emit);
  }

  Future<void> _onRefresh(
    NotificationBadgeRefreshRequested event,
    Emitter<NotificationBadgeState> emit,
  ) {
    return _refresh(emit);
  }

  /// Kegagalan dibiarkan: angka terakhir yang benar lebih berguna daripada
  /// lencana yang tiba-tiba kosong karena satu permintaan gagal.
  Future<void> _refresh(Emitter<NotificationBadgeState> emit) async {
    final result = await _getUnreadCount(const NoParams());
    result.fold(
      (_) {},
      (count) => emit(NotificationBadgeState(unreadCount: count)),
    );
  }

  void _onReceived(
    NotificationBadgeUnreadCountReceived event,
    Emitter<NotificationBadgeState> emit,
  ) {
    emit(NotificationBadgeState(unreadCount: event.count));
  }
}
