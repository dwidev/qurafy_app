import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/notification/data/models/notification_unread_count_model.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_category.dart';

void main() {
  group('NotificationUnreadCountModel', () {
    test('membaca respons unread-count §5.4 (total + byCategory)', () {
      final model = NotificationUnreadCountModel.fromJson(const {
        'total': 12,
        'byCategory': {'reminder': 3, 'pencapaian': 4, 'hikmah': 5},
      });

      expect(model.total, 12);
      expect(model.of(NotificationCategory.reminder), 3);
      expect(model.of(NotificationCategory.pencapaian), 4);
      expect(model.of(NotificationCategory.hikmah), 5);
    });

    test('membaca seluruh lima kategori yang dikirim server §5.1', () {
      // Regresi "sudah ditandai semua tapi sisa 1": server menghitung `total`
      // dari lima kategori, dan aplikasi yang hanya mengenal tiga akan
      // membuang sisa notifikasi `recap`/`kelompok` dari `byCategory` —
      // sekaligus membuatnya tak terlihat di daftar, sehingga mustahil
      // ditandai terbaca.
      final model = NotificationUnreadCountModel.fromJson(const {
        'total': 5,
        'byCategory': {
          'reminder': 1,
          'pencapaian': 1,
          'hikmah': 1,
          'recap': 1,
          'kelompok': 1,
        },
      });

      expect(model.total, 5);
      expect(model.of(NotificationCategory.recap), 1);
      expect(model.of(NotificationCategory.kelompok), 1);

      // Jumlah per kategori harus menjumlah ke total: bila salah satunya
      // hilang, angkanya tidak akan pernah cocok.
      final sum = NotificationCategory.values.fold(
        0,
        (acc, category) => acc + model.of(category),
      );
      expect(sum, model.total);
    });

    test(
      'membaca respons read-all §5.3 (unreadCount), bukan menghitungnya nol',
      () {
        // Regresi: §5.3 memakai `unreadCount`, bukan `total`. Memakai parser
        // §5.4 di sini membuat `total` jatuh ke 0, sehingga setiap "Tandai
        // dibaca" mengosongkan lencana padahal server bilang masih ada sisa.
        final model = NotificationUnreadCountModel.fromMarkAllReadJson(const {
          'updatedCount': 7,
          'unreadCount': 3,
        });

        expect(model.total, 3);
      },
    );

    test('read-all tanpa rincian per kategori membiarkan byCategory kosong', () {
      final model = NotificationUnreadCountModel.fromMarkAllReadJson(const {
        'updatedCount': 7,
        'unreadCount': 3,
      });

      // Bukan diisi tebakan: angka per kategori yang salah lebih buruk daripada
      // angka yang belum ada, dan penyegaran berikutnya mengisinya benar.
      expect(model.byCategory, isEmpty);
    });

    test('read-all tanpa unreadCount tidak melempar', () {
      final model = NotificationUnreadCountModel.fromMarkAllReadJson(const {
        'updatedCount': 0,
      });

      expect(model.total, 0);
    });
  });

  group('NotificationCategory', () {
    test('mengenal seluruh kategori yang sah menurut kontrak §5.1', () {
      // Daftar ini harus sama persis dengan §5.1/§5.3 di api-contract. Bila
      // server menambah kategori baru, inilah tempat yang menangkapnya.
      const wireValues = [
        'reminder',
        'pencapaian',
        'hikmah',
        'recap',
        'kelompok',
      ];

      for (final wire in wireValues) {
        expect(
          NotificationCategory.tryParse(wire),
          isNotNull,
          reason: 'kategori "$wire" tidak dikenal aplikasi',
        );
      }

      expect(NotificationCategory.values.length, wireValues.length);
    });

    test('kategori tak dikenal tetap mengembalikan null, bukan melempar', () {
      // Kontraknya memang mengizinkan server menambah kategori; barisnya cukup
      // dilewati, jangan sampai seluruh daftar gagal dibaca.
      expect(NotificationCategory.tryParse('entah_apa'), isNull);
      expect(NotificationCategory.tryParse(null), isNull);
    });

    test('chip penyaring tetap tiga, tanpa recap dan kelompok', () {
      // Keduanya tampil di daftar dan bisa ditandai terbaca, tetapi tidak
      // diangkat menjadi penyaring tersendiri.
      expect(NotificationCategory.filterable, [
        NotificationCategory.reminder,
        NotificationCategory.pencapaian,
        NotificationCategory.hikmah,
      ]);
    });
  });
}
