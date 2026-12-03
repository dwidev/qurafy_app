import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/notification_item.dart';
import '../../domain/usecases/get_notifications_use_case.dart';
import '../../domain/usecases/mark_all_read_use_case.dart';
import '../../domain/usecases/mark_notification_read_use_case.dart';
import 'notification_list_event.dart';
import 'notification_list_state.dart';

/// Daftar pemberitahuan: memuat, menyaring per kategori, dan menandai terbaca.
///
/// Penyaringan dikirim ke server, bukan dikerjakan di sini. Menyaring lokal
/// hanya benar untuk halaman yang sudah dimuat, sehingga tab akan menampilkan
/// hasil yang salah begitu isinya melebihi satu halaman.
@injectable
class NotificationListBloc
    extends Bloc<NotificationListEvent, NotificationListState> {
  /// Sejalan dengan batas maksimum `limit` pada kontrak §5.1.
  static const int pageSize = 10;

  final GetNotificationsUseCase _getNotifications;
  final MarkNotificationReadUseCase _markRead;
  final MarkAllReadUseCase _markAllRead;

  NotificationListBloc(
    this._getNotifications,
    this._markRead,
    this._markAllRead,
  ) : super(const NotificationListInitial()) {
    on<NotificationListLoadRequested>(_onLoad);
    on<NotificationListLoadMoreRequested>(_onLoadMore);
    on<NotificationReadToggled>(_onReadToggled);
    on<NotificationAllReadRequested>(_onAllReadRequested);
    on<NotificationClearFeedback>(_onClearFeedback);
  }

  Future<void> _onLoad(
    NotificationListLoadRequested event,
    Emitter<NotificationListState> emit,
  ) async {
    emit(NotificationListLoading(event.category));

    final result = await _getNotifications(
      GetNotificationsParams(category: event.category, limit: pageSize),
    );

    result.fold(
      (failure) => emit(
        NotificationListError(
          failure.message,
          code: failure.code,
          category: event.category,
        ),
      ),
      (page) => emit(
        NotificationListLoaded(
          items: page.items,
          category: event.category,
          currentPage: page.page,
          hasNextPage: page.hasNextPage,
        ),
      ),
    );
  }

  Future<void> _onLoadMore(
    NotificationListLoadMoreRequested event,
    Emitter<NotificationListState> emit,
  ) async {
    final current = state;
    if (current is! NotificationListLoaded ||
        !current.hasNextPage ||
        current.isLoadingMore) {
      return;
    }

    emit(current.copyWith(isLoadingMore: true));

    final result = await _getNotifications(
      GetNotificationsParams(
        category: current.category,
        page: current.currentPage + 1,
        limit: pageSize,
      ),
    );

    result.fold(
      // Kegagalan muat-tambah ditelan: mengganggu daftar yang sudah tampil demi
      // satu halaman tambahan adalah pertukaran yang buruk.
      (failure) => emit(current.copyWith(isLoadingMore: false)),
      (page) => emit(
        current.copyWith(
          items: [...current.items, ...page.items],
          currentPage: page.page,
          hasNextPage: page.hasNextPage,
          isLoadingMore: false,
        ),
      ),
    );
  }

  /// Kartu berubah lebih dulu, permintaannya menyusul: menunggu satu putaran
  /// jaringan sebelum kartu berubah akan terasa lambat pada aksi sesederhana
  /// ini. Bila permintaannya gagal, perubahan itu dikembalikan.
  Future<void> _onReadToggled(
    NotificationReadToggled event,
    Emitter<NotificationListState> emit,
  ) async {
    final current = state;
    if (current is! NotificationListLoaded) return;

    emit(
      current.copyWith(
        items: _withRead(current.items, event),
        clearFeedback: true,
      ),
    );

    final result = await _markRead(
      MarkNotificationReadParams(
        id: event.id,
        isRead: event.isRead,
        category: event.category,
      ),
    );

    result.fold((failure) {
      final latest = state;
      if (latest is! NotificationListLoaded) return;
      emit(
        latest.copyWith(
          items: _withRead(
            latest.items,
            NotificationReadToggled(
              id: event.id,
              category: event.category,
              isRead: !event.isRead,
            ),
          ),
          actionError: failure.message,
          actionErrorCode: failure.code,
        ),
      );
    }, (_) {});
  }

  Future<void> _onAllReadRequested(
    NotificationAllReadRequested event,
    Emitter<NotificationListState> emit,
  ) async {
    final current = state;
    if (current is! NotificationListLoaded) return;

    emit(
      current.copyWith(
        items: [for (final item in current.items) item.copyWith(isRead: true)],
        clearFeedback: true,
      ),
    );

    // Seluruh kategori ditandai, bukan hanya chip yang sedang terbuka: tombolnya
    // berada di app bar, di atas chip, jadi artinya memang seluruh pemberitahuan.
    final result = await _markAllRead(const MarkAllReadParams());

    result.fold((failure) {
      final latest = state;
      if (latest is! NotificationListLoaded) return;
      emit(
        latest.copyWith(
          actionError: failure.message,
          actionErrorCode: failure.code,
        ),
      );
    }, (_) {});
  }

  void _onClearFeedback(
    NotificationClearFeedback event,
    Emitter<NotificationListState> emit,
  ) {
    final current = state;
    if (current is! NotificationListLoaded) return;
    emit(current.copyWith(clearFeedback: true));
  }

  List<NotificationItem> _withRead(
    List<NotificationItem> items,
    NotificationReadToggled event,
  ) {
    return [
      for (final item in items)
        if (item.id == event.id) item.copyWith(isRead: event.isRead) else item,
    ];
  }
}
