import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/notification/data/models/notification_item_model.dart';
import 'package:qurafy_app/features/notification/data/models/notification_page_result_model.dart';
import 'package:qurafy_app/features/notification/data/models/notification_preferences_model.dart';
import 'package:qurafy_app/features/notification/data/models/notification_unread_count_model.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_category.dart';

void main() {
  group('Notification Models Deserialization', () {
    test(
      'NotificationItemModel parses valid json according to api-contract §5.1',
      () {
        final json = {
          'id': '6f1c9d2e-1234-5678-90ab-cdef12345678',
          'category': 'pencapaian',
          'kind': 'khatam_completed',
          'title': 'Khatam!',
          'body': 'Kamu menyelesaikan seluruh jadwal rencanamu.',
          'payload': {
            'category': 'pencapaian',
            'planId': 'f8c3b2a1-1234-5678-90ab-cdef12345678',
          },
          'isRead': false,
          'createdAt': '2026-09-29T13:04:11Z',
          'readAt': null,
        };

        final model = NotificationItemModel.tryFromJson(json);
        expect(model, isNotNull);
        expect(model!.id, '6f1c9d2e-1234-5678-90ab-cdef12345678');
        expect(model.category, NotificationCategory.pencapaian);
        expect(model.kind, 'khatam_completed');
        expect(model.isRead, isFalse);
        expect(model.readAt, isNull);
        expect(model.payload['planId'], 'f8c3b2a1-1234-5678-90ab-cdef12345678');
      },
    );

    test('NotificationItemModel parses kategori recap dan kelompok §5.1', () {
      // Regresi "sisa 1 setelah tandai semua": notifikasi kedua kategori ini
      // dulu dibuang `tryFromJson`, sehingga dihitung server tetapi tidak
      // pernah tampil di daftar — dan yang tak terlihat tak bisa ditandai baca.
      for (final wire in ['recap', 'kelompok']) {
        final model = NotificationItemModel.tryFromJson({
          'id': 'n-$wire',
          'category': wire,
          'kind': wire == 'recap' ? 'weekly_recap' : 'group_activity',
          'title': 'Judul',
          'body': 'Isi',
          'payload': const <String, dynamic>{},
          'isRead': false,
          'createdAt': '2026-09-29T13:04:11Z',
        });

        expect(
          model,
          isNotNull,
          reason: 'kategori "$wire" dibuang saat parsing',
        );
        expect(model!.category.wireValue, wire);
        expect(model.isRead, isFalse);
      }
    });

    test('NotificationPageResultModel parses paginated response §5.1', () {
      final json = {
        'code': '200',
        'message': 'success',
        'data': [
          {
            'id': '6f1c9d2e-1234-5678-90ab-cdef12345678',
            'category': 'pencapaian',
            'kind': 'khatam_completed',
            'title': 'Khatam!',
            'body': 'Kamu menyelesaikan seluruh jadwal rencanamu.',
            'payload': {},
            'isRead': false,
            'createdAt': '2026-09-29T13:04:11Z',
          },
        ],
        'pagination': {
          'page': 1,
          'limit': 10,
          'totalItems': 42,
          'totalPages': 5,
          'hasNextPage': true,
        },
      };

      final pageResult = NotificationPageResultModel.fromJson(json);
      expect(pageResult.items.length, 1);
      expect(pageResult.page, 1);
      expect(pageResult.limit, 10);
      expect(pageResult.totalItems, 42);
      expect(pageResult.totalPages, 5);
      expect(pageResult.hasNextPage, isTrue);
    });

    test('NotificationUnreadCountModel parses count §5.4', () {
      final json = {
        'total': 12,
        'byCategory': {'reminder': 3, 'pencapaian': 4, 'hikmah': 5},
      };

      final model = NotificationUnreadCountModel.fromJson(json);
      expect(model.total, 12);
      expect(model.of(NotificationCategory.reminder), 3);
      expect(model.of(NotificationCategory.pencapaian), 4);
      expect(model.of(NotificationCategory.hikmah), 5);
    });

    test('NotificationPreferencesModel parses preferences §5.5', () {
      final json = {
        'hikmahEnabled': true,
        'hikmahEffectiveSendTime': '05:00',
        'pencapaianEnabled': true,
        'groupEnabled': false,
        'quietHours': {
          'enabled': true,
          'startMinutes': 1320,
          'endMinutes': 270,
          'startTime': '22:00',
          'endTime': '04:30',
        },
      };

      final model = NotificationPreferencesModel.fromJson(json);
      expect(model.hikmahEnabled, isTrue);
      expect(model.hikmahEffectiveSendTime, '05:00');
      expect(model.hikmahShifted, isFalse);
      expect(model.pencapaianEnabled, isTrue);
      expect(model.groupEnabled, isFalse);
      expect(model.quietHoursEnabled, isTrue);
      expect(model.quietHoursStartTime, '22:00');
      expect(model.quietHoursEndTime, '04:30');
    });

    test('NotificationPreferencesModel groupEnabled default true §5.5', () {
      // `groupEnabled` berdefault `true` (BR-NOTIF-14): server lama yang belum
      // mengirim field ini tidak boleh membuat sakelar terlihat mati.
      final model = NotificationPreferencesModel.fromJson(const {
        'hikmahEnabled': true,
        'pencapaianEnabled': true,
      });
      expect(model.groupEnabled, isTrue);
    });
  });
}
