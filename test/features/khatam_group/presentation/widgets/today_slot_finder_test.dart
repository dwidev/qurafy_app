import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_relay_slot.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/today_slot_finder.dart';

/// Slot terjadwal pada [date] dengan berbagai keadaan pemegang.
KhatamRelaySlot _slot({
  required String id,
  required DateTime date,
  RelayStatus status = RelayStatus.scheduled,
  String? holder,
  bool hidden = false,
  bool open = false,
}) => KhatamRelaySlot(
  id: id,
  dayNumber: 1,
  date: date,
  timeRange: '05:00 – 14:00',
  verseRange: 'Al-Baqarah 41 – 60',
  status: status,
  holderName: holder,
  isHidden: hidden,
  isOpenForRelay: open,
);

void main() {
  final now = DateTime(2026, 10, 6, 20, 0); // "hari ini"

  group('findTodayScheduled', () {
    test('porsi terbuka HARI INI (belum dipegang) → dikembalikan', () {
      final result = findTodayScheduled(
        [_slot(id: 'open', date: now, open: true)],
        'Kamu',
        now: now,
      );

      expect(result?.id, 'open');
    });

    test('porsi HARI INI dipegang orang lain → dikembalikan', () {
      final result = findTodayScheduled(
        [_slot(id: 'other', date: now, holder: 'Fajar')],
        'Kamu',
        now: now,
      );

      expect(result?.id, 'other');
    });

    test(
      'porsi HARI INI milik sendiri → diabaikan (ditangani _findMyTurn)',
      () {
        final result = findTodayScheduled(
          [_slot(id: 'mine', date: now, holder: 'Kamu')],
          'Kamu',
          now: now,
        );

        expect(result, isNull);
      },
    );

    test('porsi BESOK → diabaikan', () {
      final result = findTodayScheduled(
        [
          _slot(
            id: 'tomorrow',
            date: now.add(const Duration(days: 1)),
            open: true,
          ),
        ],
        'Kamu',
        now: now,
      );

      expect(result, isNull);
    });

    test(
      'porsi HARI INI berstatus running → diabaikan (ditangani otherRunning)',
      () {
        final result = findTodayScheduled(
          [
            _slot(
              id: 'running',
              date: now,
              status: RelayStatus.running,
              holder: 'Fajar',
            ),
          ],
          'Kamu',
          now: now,
        );

        expect(result, isNull);
      },
    );

    test('terbuka diprioritaskan atas yang dipegang orang lain', () {
      final result = findTodayScheduled(
        [
          _slot(id: 'other', date: now, holder: 'Fajar'),
          _slot(id: 'open', date: now, open: true),
        ],
        'Kamu',
        now: now,
      );

      expect(result?.id, 'open');
    });

    test(
      'pemegang tersembunyi tidak diklaim sebagai milikku → dikembalikan',
      () {
        final result = findTodayScheduled(
          [_slot(id: 'hidden', date: now, hidden: true)],
          'Kamu',
          now: now,
        );

        expect(result?.id, 'hidden');
      },
    );

    test('tak ada porsi hari ini → null', () {
      expect(findTodayScheduled(const [], 'Kamu', now: now), isNull);
    });
  });

  group('isSameDay', () {
    test('jam berbeda, hari sama → true', () {
      expect(
        isSameDay(DateTime(2026, 10, 6, 5), DateTime(2026, 10, 6, 22)),
        isTrue,
      );
    });

    test('hari berbeda → false', () {
      expect(isSameDay(DateTime(2026, 10, 6), DateTime(2026, 10, 7)), isFalse);
    });
  });
}
