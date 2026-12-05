import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/data/models/khatam_archive_detail_model.dart';
import 'package:qurafy_app/features/khatam/data/models/khatam_archive_share_summary_model.dart';

void main() {
  // §3.18 sebelumnya memakai `totalReadingSeconds` (integer). Contract kini
  // memakai objek durasi yang sama dengan endpoint lain.
  group('KhatamArchiveShareSummaryModel', () {
    Map<String, dynamic> shareJson() => {
      'startDate': '2026-09-06',
      'completedAt': '2026-10-06T12:30:00Z',
      'totalDays': 30,
      'totalReading': {'seconds': 45000, 'minutes': 750, 'hours': 12.5},
      'pagesRead': 604,
      'startingSurah': {'number': 1, 'name': 'Al-Fatihah'},
    };

    test('mem-parse totalReading sebagai objek durasi', () {
      final summary = KhatamArchiveShareSummaryModel.fromJson(shareJson());

      expect(summary.totalReading.seconds, 45000);
      expect(summary.totalReading.minutes, 750);
      expect(summary.totalReading.hours, 12.5);
      // Tanggal tetap tanggal kalender, tanpa geser zona waktu.
      expect(summary.startDate, DateTime(2026, 9, 6));
      expect(summary.totalDays, 30);
      expect(summary.pagesRead, 604);
    });

    test('tanggal rusak atau kosong jatuh ke epoch tanpa melempar', () {
      for (final raw in <Object?>[null, '', 'bukan-tanggal', 123]) {
        final json = shareJson()
          ..['startDate'] = raw
          ..['completedAt'] = raw;
        final summary = KhatamArchiveShareSummaryModel.fromJson(json);

        expect(summary.startDate, DateTime(1970, 1, 1), reason: '$raw');
        expect(
          summary.completedAt.isAtSameMomentAs(
            DateTime.fromMillisecondsSinceEpoch(0),
          ),
          isTrue,
          reason: '$raw',
        );
        expect(summary.totalDays, 30, reason: '$raw');
      }
    });

    test('totalReading hilang → nol, bukan crash', () {
      final json = shareJson()..remove('totalReading');
      final summary = KhatamArchiveShareSummaryModel.fromJson(json);

      expect(summary.totalReading.seconds, 0);
      expect(summary.totalReading.minutes, 0);
    });
  });

  group('KhatamArchiveDetailModel', () {
    /// Payload persis seperti contoh di `docs/api-contract.md` §3.16, termasuk
    /// `reflection` di level hari, `prayerWindow` di tiap sesi,
    /// `prayerDistribution`, dan `totals`.
    Map<String, dynamic> contractJson() => {
      'code': '200',
      'message': 'success',
      'data': {
        'archive': {
          'planId': 'f8c3b2a1-1234-5678-90ab-cdef12345678',
          'title': 'Khatam Ramadhan',
          'startPosition': {
            'page': 1,
            'surah': 1,
            'verse': 1,
            'juz': 1,
            'surahNameId': 'Al-Fatihah',
            'surahNameArabic': 'الفاتحة',
          },
          'startSource': 'manual',
          'startDate': '2026-09-06',
          'completedAt': '2026-10-06T12:30:00Z',
          'totalDays': 30,
          'totalReading': {'seconds': 45000, 'minutes': 750, 'hours': 12.5},
          'pagesRead': 604,
          'startingSurah': {'number': 1, 'name': 'Al-Fatihah'},
          'adjustmentCount': null,
        },
        'readingHistory': {
          'days': [
            {
              'scheduleId': 's1234567-1234-5678-90ab-cdef12345678',
              'dayNumber': 1,
              'scheduledDate': '2026-09-06',
              'startPosition': {
                'page': 1,
                'surah': 1,
                'verse': 1,
                'juz': 1,
                'surahNameId': 'Al-Fatihah',
                'surahNameArabic': 'الفاتحة',
              },
              'endPosition': {
                'page': 21,
                'surah': 2,
                'verse': 141,
                'juz': 1,
                'surahNameId': 'Al-Baqarah',
                'surahNameArabic': 'البقرة',
              },
              'status': 'completed',
              'reflection': {
                'id': 'r1234567-1234-5678-90ab-cdef12345678',
                'scheduleId': 's1234567-1234-5678-90ab-cdef12345678',
                'planId': 'f8c3b2a1-1234-5678-90ab-cdef12345678',
                'userId': 'u1234567-1234-5678-90ab-cdef12345678',
                'feelingEmoji': '😊',
                'feelingLabel': 'Tenang',
                'encryptedContent': 'base64-ciphertext...',
                'encryptionIv': 'base64-iv...',
                'createdAt': '2026-09-06T08:45:00Z',
                'updatedAt': '2026-09-06T08:45:00Z',
              },
              'sessions': [
                {
                  'sessionId': 'ses-1234567-1234-5678-90ab-cdef12345678',
                  'sessionNumber': 1,
                  'startPosition': {
                    'page': 1,
                    'surah': 1,
                    'verse': 1,
                    'juz': 1,
                    'surahNameId': 'Al-Fatihah',
                    'surahNameArabic': 'الفاتحة',
                  },
                  'endPosition': {
                    'page': 4,
                    'surah': 2,
                    'verse': 25,
                    'juz': 1,
                    'surahNameId': 'Al-Baqarah',
                    'surahNameArabic': 'البقرة',
                  },
                  'startedAt': '2026-09-06T08:30:00Z',
                  'endedAt': '2026-09-06T08:40:00Z',
                  'duration': {'seconds': 600, 'minutes': 10, 'hours': 0.2},
                  'prayerWindow': 'subuh',
                },
              ],
            },
            // Hari tanpa refleksi: field `reflection` dihilangkan server.
            {
              'scheduleId': 's2234567-1234-5678-90ab-cdef12345678',
              'dayNumber': 2,
              'scheduledDate': '2026-09-07',
              'startPosition': {
                'page': 22,
                'surah': 2,
                'verse': 142,
                'juz': 2,
                'surahNameId': 'Al-Baqarah',
                'surahNameArabic': 'البقرة',
              },
              'endPosition': {
                'page': 42,
                'surah': 3,
                'verse': 91,
                'juz': 3,
                'surahNameId': "Ali 'Imran",
                'surahNameArabic': 'آل عمران',
              },
              'status': null,
              'sessions': <dynamic>[],
            },
          ],
        },
        'prayerDistribution': {
          'subuh': {
            'key': 'subuh',
            'label': "Ba'da Subuh",
            'sessions': 12,
            'seconds': 5400,
            'pages': 180,
            'sessionsPct': 40,
            'secondsPct': 38,
          },
          'dzuhur': {
            'key': 'dzuhur',
            'label': 'Dzuhur / Siang',
            'sessions': 8,
            'seconds': 4200,
            'pages': 140,
            'sessionsPct': 26,
            'secondsPct': 29,
          },
          'isya': {
            'key': 'isya',
            'label': 'Isya / Malam',
            'sessions': 10,
            'seconds': 4800,
            'pages': 152,
            'sessionsPct': 33,
            'secondsPct': 33,
          },
        },
        'totals': {
          'days': 30,
          'completedDays': 28,
          'missedDays': 2,
          'unrecordedDays': 0,
          'sessions': 30,
          'totalReading': {'seconds': 14400, 'minutes': 240, 'hours': 4.0},
          'pagesRead': 472,
          'reflections': 18,
          'avgSession': {'seconds': 480, 'minutes': 8, 'hours': 0.1},
          'longestSession': {'seconds': 1500, 'minutes': 25, 'hours': 0.4},
          'mostReadWindow': 'subuh',
        },
      },
    };

    test('mem-parse totals sebagai objek durasi', () {
      final detail = KhatamArchiveDetailModel.fromJson(
        contractJson()['data'] as Map<String, dynamic>,
      );

      final totals = detail.totals!;
      // Angka diambil dari `seconds` server, bukan dihitung ulang di klien.
      expect(totals.totalReading.seconds, 14400);
      expect(totals.totalReading.minutes, 240);
      expect(totals.avgSession.seconds, 480);
      expect(totals.avgSession.minutes, 8);
      expect(totals.longestSession.seconds, 1500);
      expect(totals.longestSession.minutes, 25);
    });

    test('avgSession dan longestSession hilang → durasi nol, bukan crash', () {
      // Keduanya `omitempty` di contract: plan tanpa sesi tidak mengirimnya.
      final json = contractJson()['data'] as Map<String, dynamic>;
      final totalsJson =
          Map<String, dynamic>.from(json['totals'] as Map<String, dynamic>)
            ..remove('avgSession')
            ..remove('longestSession');
      json['totals'] = totalsJson;

      final totals = KhatamArchiveDetailModel.fromJson(json).totals!;
      expect(totals.avgSession.seconds, 0);
      expect(totals.longestSession.seconds, 0);
      expect(totals.totalReading.seconds, 14400);
    });

    test('mem-parse reflection di level hari, bukan di sesi', () {
      final detail = KhatamArchiveDetailModel.fromJson(
        contractJson()['data'] as Map<String, dynamic>,
      );

      final firstDay = detail.readingDays.first;
      expect(firstDay.reflection, isNotNull);
      expect(firstDay.reflection!.feelingEmoji, '😊');
      expect(firstDay.reflection!.feelingLabel, 'Tenang');
      // Ciphertext dikirim apa adanya, tidak didekripsi.
      expect(firstDay.reflection!.encryptedContent, 'base64-ciphertext...');
      expect(firstDay.reflection!.encryptionIv, 'base64-iv...');
      expect(firstDay.hasReflection, isTrue);

      // Sesi tidak membawa refleksi sendiri.
      expect(firstDay.sessions.single.prayerWindow, 'subuh');
    });

    test('hari tanpa refleksi menghasilkan reflection null', () {
      final detail = KhatamArchiveDetailModel.fromJson(
        contractJson()['data'] as Map<String, dynamic>,
      );

      final secondDay = detail.readingDays[1];
      expect(secondDay.reflection, isNull);
      expect(secondDay.hasReflection, isFalse);
      expect(secondDay.sessions, isEmpty);
    });

    test('mem-parse prayerDistribution dari objek ber-key window', () {
      final detail = KhatamArchiveDetailModel.fromJson(
        contractJson()['data'] as Map<String, dynamic>,
      );

      expect(detail.prayerDistribution, hasLength(3));
      final subuh = detail.prayerDistribution.firstWhere(
        (w) => w.key == 'subuh',
      );
      expect(subuh.label, "Ba'da Subuh");
      expect(subuh.sessions, 12);
      expect(subuh.sessionsPct, 40);
      expect(subuh.secondsPct, 38);
    });

    test('mem-parse totals termasuk jumlah refleksi', () {
      final detail = KhatamArchiveDetailModel.fromJson(
        contractJson()['data'] as Map<String, dynamic>,
      );

      final totals = detail.totals;
      expect(totals, isNotNull);
      expect(totals!.days, 30);
      expect(totals.completedDays, 28);
      expect(totals.reflections, 18);
      expect(totals.mostReadWindow, 'subuh');
      // `totals.reflections` yang dipakai, bukan hitungan klien.
      expect(detail.reflectionCount, 18);
    });

    test('payload lama tanpa field baru tetap bisa diparse', () {
      final json = contractJson()['data'] as Map<String, dynamic>;
      // Simulasi respons versi lama: tanpa prayerDistribution dan totals.
      final legacy = {
        'archive': json['archive'],
        'readingHistory': {
          'days': [
            {
              'scheduleId': 's1',
              'dayNumber': 1,
              'scheduledDate': '2026-09-06',
              'startPosition': {
                'page': 1,
                'surah': 1,
                'verse': 1,
                'juz': 1,
                'surahNameId': 'Al-Fatihah',
                'surahNameArabic': 'الفاتحة',
              },
              'endPosition': null,
              'status': null,
              'sessions': <dynamic>[],
            },
          ],
        },
      };

      final detail = KhatamArchiveDetailModel.fromJson(legacy);

      expect(detail.prayerDistribution, isEmpty);
      expect(detail.totals, isNull);
      expect(detail.readingDays.single.reflection, isNull);
      // Fallback: hitung dari hari yang punya refleksi.
      expect(detail.reflectionCount, 0);
    });

    test('tanggal hari dan sesi rusak tidak menjatuhkan parse', () {
      final json = contractJson()['data'] as Map<String, dynamic>;
      final history = json['readingHistory'] as Map<String, dynamic>;
      final days = history['days'] as List<dynamic>;
      final firstDay = days.first as Map<String, dynamic>;
      firstDay['scheduledDate'] = 'bukan-tanggal';
      final session =
          (firstDay['sessions'] as List<dynamic>).single
              as Map<String, dynamic>;
      session['startedAt'] = '';
      session['endedAt'] = 'bukan-tanggal';

      final detail = KhatamArchiveDetailModel.fromJson(json);

      expect(detail.readingDays.first.scheduledDate, DateTime(1970, 1, 1));
      final parsedSession = detail.readingDays.first.sessions.single;
      expect(
        parsedSession.startedAt.isAtSameMomentAs(
          DateTime.fromMillisecondsSinceEpoch(0),
        ),
        isTrue,
      );
      // `endedAt` rusak diperlakukan seperti sesi yang belum berakhir.
      expect(parsedSession.endedAt, isNull);
      expect(detail.readingDays, hasLength(2));
    });
  });
}
