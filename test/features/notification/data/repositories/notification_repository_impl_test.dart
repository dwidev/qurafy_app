import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/notification/data/datasources/notification_remote_data_source.dart';
import 'package:qurafy_app/features/notification/data/models/notification_page_result_model.dart';
import 'package:qurafy_app/features/notification/data/models/notification_preferences_model.dart';
import 'package:qurafy_app/features/notification/data/models/notification_unread_count_model.dart';
import 'package:qurafy_app/core/storage/qurafy_in_memory_cache_manager.dart';
import 'package:qurafy_app/features/notification/data/repositories/notification_repository_impl.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_category.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_update.dart';

/// Data source palsu: mencatat panggilan dan mengembalikan angka yang
/// ditentukan test, tanpa jaringan.
///
/// Publik karena test sinkronisasi lencana memakainya juga.
class FakeNotificationRemoteDataSource implements NotificationRemoteDataSource {
  FakeNotificationRemoteDataSource({required this.serverUnread});

  /// Angka yang "dipegang server". Test mengubahnya untuk meniru penandaan baca
  /// yang sudah terjadi.
  NotificationUnreadCountModel serverUnread;

  int getUnreadCountCalls = 0;
  final List<String> markedRead = [];

  @override
  Future<NotificationUnreadCountModel> getUnreadCount() async {
    getUnreadCountCalls++;
    return serverUnread;
  }

  @override
  Future<void> markRead(String id, {bool isRead = true}) async {
    markedRead.add(id);
  }

  @override
  Future<NotificationUnreadCountModel> markAllRead({
    NotificationCategory? category,
  }) async {
    return serverUnread;
  }

  @override
  Future<NotificationPageResultModel> getNotifications({
    NotificationCategory? category,
    int page = 1,
    int limit = 10,
    bool unreadOnly = false,
  }) async => throw UnimplementedError();

  @override
  Future<NotificationPreferencesModel> getPreferences() async =>
      throw UnimplementedError();

  @override
  Future<NotificationPreferencesModel> updatePreferences(
    NotificationUpdate u,
  ) async => throw UnimplementedError();
}

void main() {
  group('NotificationRepositoryImpl sinkronisasi lencana', () {
    test('markRead menurunkan lencana saat cache sudah ada', () async {
      final source = FakeNotificationRemoteDataSource(
        serverUnread: const NotificationUnreadCountModel(
          total: 4,
          byCategory: {NotificationCategory.pencapaian: 4},
        ),
      );
      final repository = NotificationRepositoryImpl(
        source,
        QurafyInMemoryCacheManager(),
      );

      await repository.getUnreadCount(); // cache terisi: total 4
      await repository.markRead(
        'n-1',
        category: NotificationCategory.pencapaian,
      );

      expect(repository.cachedUnreadCount!.total, 3);
      expect(
        repository.cachedUnreadCount!.of(NotificationCategory.pencapaian),
        3,
      );
    });

    test(
      'markRead saat cache kosong membaca ulang, tidak dilewati diam-diam',
      () async {
        // Regresi "lencana 4, daftar 3". Bila penandaan terjadi sebelum
        // `unread-count` sempat dimuat (lomba dua permintaan saat halaman
        // dibuka), kode lama keluar lebih awal tanpa melakukan apa pun —
        // lencana tertinggal satu selama sisa sesi.
        final source = FakeNotificationRemoteDataSource(
          serverUnread: const NotificationUnreadCountModel(
            total: 3,
            byCategory: {NotificationCategory.pencapaian: 3},
          ),
        );
        final repository = NotificationRepositoryImpl(
          source,
          QurafyInMemoryCacheManager(),
        );

        expect(repository.cachedUnreadCount, isNull);

        await repository.markRead(
          'n-1',
          category: NotificationCategory.pencapaian,
        );

        // Bukan dibiarkan kosong: angka benar-benar dibaca dari server.
        expect(source.getUnreadCountCalls, 1);
        expect(repository.cachedUnreadCount!.total, 3);
      },
    );

    test('markRead tanpa kategori membiarkan lencana apa adanya', () async {
      final source = FakeNotificationRemoteDataSource(
        serverUnread: const NotificationUnreadCountModel(total: 1),
      );
      final repository = NotificationRepositoryImpl(
        source,
        QurafyInMemoryCacheManager(),
      );

      await repository.markRead('n-1'); // kategori tidak diketahui

      // Tanpa kategori, angka tidak bisa disesuaikan dan menebak dilarang.
      // Penyegaran berikutnya yang akan merekonsiliasinya — jadi tidak ada
      // permintaan tambahan yang dilakukan di sini.
      expect(source.getUnreadCountCalls, 0);
      expect(repository.cachedUnreadCount, isNull);
    });

    test(
      'markRead tanpa kategori dengan cache ada tidak menebak per tab',
      () async {
        final source = FakeNotificationRemoteDataSource(
          serverUnread: const NotificationUnreadCountModel(
            total: 2,
            byCategory: {
              NotificationCategory.pencapaian: 1,
              NotificationCategory.hikmah: 1,
            },
          ),
        );
        final repository = NotificationRepositoryImpl(
          source,
          QurafyInMemoryCacheManager(),
        );
        await repository.getUnreadCount();

        await repository.markRead('n-1'); // kategori tidak diketahui

        // Angka tidak berubah: menebak kategori akan membuat salah satu tab
        // menampilkan angka yang salah.
        expect(repository.cachedUnreadCount!.total, 2);
        expect(
          repository.cachedUnreadCount!.of(NotificationCategory.pencapaian),
          1,
        );
      },
    );

    test(
      'markAllRead seluruh kategori mengosongkan rincian per kategori',
      () async {
        final source = FakeNotificationRemoteDataSource(
          serverUnread: const NotificationUnreadCountModel(total: 0),
        );
        final repository = NotificationRepositoryImpl(
          source,
          QurafyInMemoryCacheManager(),
        );

        final result = await repository.markAllRead();

        expect(result.total, 0);
        expect(result.byCategory, isEmpty);
      },
    );

    test('markAllRead satu kategori hanya mengosongkan kategori itu', () async {
      final source = FakeNotificationRemoteDataSource(
        // Server bilang sisa 5 (di kategori lain), tanpa rincian.
        serverUnread: const NotificationUnreadCountModel(total: 5),
      );
      final repository = NotificationRepositoryImpl(
        source,
        QurafyInMemoryCacheManager(),
      );

      // Isi dulu rincian per kategori.
      await repository.getUnreadCount();
      repository.clearCache();
      await repository.getUnreadCount();

      final result = await repository.markAllRead(
        category: NotificationCategory.pencapaian,
      );

      // Kategori yang ditandai nol; sisanya tidak ikut terhapus.
      expect(result.of(NotificationCategory.pencapaian), 0);
      expect(result.total, 5);
    });

    test('lencana disiarkan ke pendengar setiap kali berubah', () async {
      final source = FakeNotificationRemoteDataSource(
        serverUnread: const NotificationUnreadCountModel(
          total: 2,
          byCategory: {NotificationCategory.hikmah: 2},
        ),
      );
      final repository = NotificationRepositoryImpl(
        source,
        QurafyInMemoryCacheManager(),
      );

      final seen = <int>[];
      final subscription = repository.onUnreadCountChanged.listen(
        (count) => seen.add(count.total),
      );

      await repository.getUnreadCount();
      await repository.markRead('n-1', category: NotificationCategory.hikmah);
      await Future<void>.delayed(Duration.zero);

      // Dashboard mendengarkan aliran ini, jadi angka terbaru harus sampai
      // tanpa perlu ada yang memanggil ulang.
      expect(seen, [2, 1]);

      await subscription.cancel();
    });
  });
}
