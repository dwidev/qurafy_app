import 'dart:async';

import 'package:injectable/injectable.dart';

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

  final _unreadController =
      StreamController<NotificationUnreadCount>.broadcast();

  /// Salinan terakhir jumlah belum dibaca. Dipakai lencana supaya angka
  /// terakhir tetap tampil sementara penyegaran berjalan, dan dibuang saat
  /// pengguna keluar dari akun.
  NotificationUnreadCount? _cachedUnreadCount;

  NotificationRepositoryImpl(this._remoteDataSource);

  @override
  Stream<NotificationUnreadCount> get onUnreadCountChanged =>
      _unreadController.stream;

  @override
  NotificationUnreadCount? get cachedUnreadCount => _cachedUnreadCount;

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
    _adjustForOne(category, isRead: isRead);
  }

  @override
  Future<NotificationUnreadCount> markAllRead({
    NotificationCategory? category,
  }) async {
    final count = await _remoteDataSource.markAllRead(category: category);

    // `unreadCount` pada respons adalah sisa di seluruh kategori, jadi lencana
    // dapat disetel dari respons yang sama tanpa permintaan lanjutan.
    _cachedUnreadCount = count;
    _unreadController.add(count);
    return count;
  }

  @override
  Future<NotificationUnreadCount> getUnreadCount() async {
    final count = await _remoteDataSource.getUnreadCount();
    _cachedUnreadCount = count;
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
  void clearCache() {
    _cachedUnreadCount = null;
  }

  /// Menyesuaikan jumlah belum dibaca tanpa meminta ulang ke server.
  ///
  /// Hanya dikerjakan bila kategorinya diketahui: menebak kategori akan membuat
  /// angka per tab salah, dan angka yang salah lebih buruk daripada angka yang
  /// tertinggal satu penyegaran. Saat kategorinya tidak diketahui, lencana
  /// direkonsiliasi oleh penyegaran berikutnya.
  void _adjustForOne(NotificationCategory? category, {required bool isRead}) {
    final current = _cachedUnreadCount;
    if (current == null || category == null) return;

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

    _cachedUnreadCount = updated;
    _unreadController.add(updated);
  }
}
