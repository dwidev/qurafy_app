import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/storage/qurafy_in_memory_cache_manager.dart';

import '../../domain/entities/notification_category.dart';
import '../../domain/entities/notification_page_result.dart';
import '../../domain/entities/notification_preferences.dart';
import '../../domain/entities/notification_unread_count.dart';
import '../../domain/entities/notification_update.dart';
import '../../domain/repositories/notification_repository.dart';
import '../datasources/notification_remote_data_source.dart';

@LazySingleton(as: NotificationRepository)
class NotificationRepositoryImpl implements NotificationRepository {
  final NotificationRemoteDataSource _remoteDataSource;

  /// Salinan terakhir jumlah belum dibaca. Dipakai lencana supaya angka
  /// terakhir tetap tampil sementara penyegaran berjalan, dan dibuang saat
  /// pengguna keluar dari akun.
  static const String _unreadKey = 'notification:unread';

  final _unreadController =
      StreamController<NotificationUnreadCount>.broadcast();
  final QurafyInMemoryCacheManager _cache;

  NotificationRepositoryImpl(this._remoteDataSource, this._cache);

  @override
  Stream<NotificationUnreadCount> get onUnreadCountChanged =>
      _unreadController.stream;

  @override
  NotificationUnreadCount? get cachedUnreadCount =>
      _cache.get<NotificationUnreadCount>(_unreadKey);

  @override
  Future<NotificationPageResult> getNotifications({
    NotificationCategory? category,
    int page = 1,
    int limit = 10,
    bool unreadOnly = false,
  }) {
    return _remoteDataSource.getNotifications(
      category: category,
      page: page,
      limit: limit,
      unreadOnly: unreadOnly,
    );
  }

  @override
  Future<void> markRead(
    String id, {
    bool isRead = true,
    NotificationCategory? category,
  }) async {
    await _remoteDataSource.markRead(id, isRead: isRead);
    await _adjustForOne(category, isRead: isRead);
  }

  @override
  Future<NotificationUnreadCount> markAllRead({
    NotificationCategory? category,
  }) async {
    final count = await _remoteDataSource.markAllRead(category: category);

    // `unreadCount` pada respons adalah sisa di seluruh kategori, jadi lencana
    // dapat disetel dari respons yang sama tanpa permintaan lanjutan.
    //
    // Rincian per kategori tidak ikut dikirim `read-all`, jadi bila kategori
    // yang ditandai diketahui, bagian itu disesuaikan sendiri: seluruh kategori
    // berarti nol, satu kategori berarti hanya kategori itu yang nol. Membuang
    // `byCategory` akan membuat lencana per tab kosong padahal sisanya masih ada.
    final resolved = category == null
        ? count.copyWith(byCategory: const {})
        : count.copyWith(
            byCategory: {
              ...(cachedUnreadCount?.byCategory ??
                  const <NotificationCategory, int>{}),
              category: 0,
            },
          );

    _cache.put(_unreadKey, resolved);
    _unreadController.add(resolved);
    return resolved;
  }

  @override
  Future<NotificationUnreadCount> getUnreadCount() async {
    final count = await _remoteDataSource.getUnreadCount();
    _cache.put(_unreadKey, count);
    _unreadController.add(count);
    return count;
  }

  @override
  Future<NotificationPreferences> getPreferences() {
    return _remoteDataSource.getPreferences();
  }

  @override
  Future<NotificationPreferences> updatePreferences(NotificationUpdate update) {
    return _remoteDataSource.updatePreferences(update);
  }

  @override
  void clearCache() => _cache.remove(_unreadKey);

  /// Menyesuaikan jumlah belum dibaca, lalu memancarkannya ke lencana.
  ///
  /// Selalu memancarkan angka yang konsisten — itulah satu-satunya cara lencana
  /// di layar lain ikut berubah tanpa ada yang perlu memanggilnya dari UI.
  ///
  /// Hanya disesuaikan bila kategorinya diketahui: menebak kategori akan membuat
  /// angka per tab salah, dan angka yang salah lebih buruk daripada angka yang
  /// tertinggal satu penyegaran.
  ///
  /// Bila salinan belum ada — mungkin karena lencana belum pernah dimuat, atau
  /// permintaan `unread-count` masih berjalan — angkanya **dibaca ulang**,
  /// bukan dilewati. Melewatinya akan membiarkan lencana tertinggal satu
  /// selamanya selama sesi itu: daftar menunjukkan tiga belum dibaca sementara
  /// lencana masih empat, dan tidak ada apa pun yang akan memperbaikinya sampai
  /// aplikasi dibuka ulang.
  Future<void> _adjustForOne(
    NotificationCategory? category, {
    required bool isRead,
  }) async {
    final current = cachedUnreadCount;
    if (current == null) {
      if (category == null) return;
      await getUnreadCount();
      return;
    }
    if (category == null) return;

    final before = current.of(category);
    final after = before + (isRead ? -1 : 1);
    final adjusted = after < 0 ? 0 : after;
    final delta = adjusted - before;

    final byCategory = Map<NotificationCategory, int>.from(current.byCategory)
      ..[category] = adjusted;

    final total = current.total + delta;

    final updated = current.copyWith(
      total: total < 0 ? 0 : total,
      byCategory: byCategory,
    );

    _cache.put(_unreadKey, updated);
    _unreadController.add(updated);
  }
}
