import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/notification/data/models/notification_unread_count_model.dart';
import 'package:qurafy_app/core/storage/qurafy_in_memory_cache_manager.dart';
import 'package:qurafy_app/features/notification/data/repositories/notification_repository_impl.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_category.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_unread_count.dart';

import 'notification_repository_impl_test.dart'
    show FakeNotificationRemoteDataSource;

void main() {
  group('Lencana reaktif terhadap penandaan baca', () {
    test(
      'lencana menerima angka yang dikoreksi ketika penandaan terjadi sebelum '
      'lencana pernah dimuat',
      () async {
        // Skenario "lencana 4, daftar 3": halaman dibuka, pengguna langsung
        // menandai satu baris terbaca, sementara `unread-count` belum pernah
        // selesai. Tidak ada UI yang memanggil apa pun — repository yang harus
        // memancarkan angka yang benar lewat stream.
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

        final received = <NotificationUnreadCount>[];
        final subscription = repository.onUnreadCountChanged.listen(
          received.add,
        );

        await repository.markRead(
          'n-1',
          category: NotificationCategory.pencapaian,
        );
        await Future<void>.delayed(Duration.zero);

        // Yang penting: stream menyampaikan angka, bukan diam. Tanpa ini,
        // lencana di dashboard tetap 4 sampai aplikasi dibuka ulang.
        expect(received, isNotEmpty);
        expect(received.last.total, 3);

        await subscription.cancel();
      },
    );

    test(
      'penandaan berurutan memancarkan angka yang menurun satu per satu',
      () async {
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
        await repository.getUnreadCount();

        final received = <int>[];
        final subscription = repository.onUnreadCountChanged.listen(
          (count) => received.add(count.total),
        );

        await repository.markRead(
          'a',
          category: NotificationCategory.pencapaian,
        );
        await repository.markRead(
          'b',
          category: NotificationCategory.pencapaian,
        );
        await Future<void>.delayed(Duration.zero);

        // Menurun mulus tanpa perlu ada yang memuat ulang.
        expect(received, [2, 1]);

        await subscription.cancel();
      },
    );

    test('tidak pernah memancarkan angka negatif', () async {
      // Server bisa mengembalikan angka yang lebih kecil daripada yang
      // diperkirakan salinan lokal, misalnya karena pengguna menandai baca di
      // perangkat lain. Lencana tidak boleh menampilkan angka negatif.
      final source = FakeNotificationRemoteDataSource(
        serverUnread: const NotificationUnreadCountModel(
          total: 0,
          byCategory: {NotificationCategory.pencapaian: 0},
        ),
      );
      final repository = NotificationRepositoryImpl(
        source,
        QurafyInMemoryCacheManager(),
      );
      await repository.getUnreadCount();

      await repository.markRead('a', category: NotificationCategory.pencapaian);

      expect(repository.cachedUnreadCount!.total, 0);
      expect(
        repository.cachedUnreadCount!.of(NotificationCategory.pencapaian),
        0,
      );
    });
  });
}
