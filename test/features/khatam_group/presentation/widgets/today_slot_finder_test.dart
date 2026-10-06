import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_relay_slot.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/today_slot_finder.dart';

/// Slot pada [date] dengan berbagai keadaan pemegang.
KhatamRelaySlot _slot({
  required String id,
  required DateTime date,
  RelayStatus status = RelayStatus.scheduled,
  String? holder,
  bool isMe = false,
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
  isMe: isMe,
  isHidden: hidden,
  isOpenForRelay: open,
);

void main() {
  final now = DateTime(2026, 10, 6, 20, 0); // "hari ini"

  group('findMyTodaySlot', () {
    test('porsi MILIKKU hari ini (scheduled) → dikembalikan', () {
      final result = findMyTodaySlot([
        _slot(id: 'mine', date: now, holder: 'Kamu', isMe: true),
      ], now: now);

      expect(result?.id, 'mine');
    });

    test('porsi MILIKKU hari ini (running) → dikembalikan', () {
      final result = findMyTodaySlot([
        _slot(
          id: 'mine-running',
          date: now,
          holder: 'Kamu',
          isMe: true,
          status: RelayStatus.running,
        ),
      ], now: now);

      expect(result?.id, 'mine-running');
    });

    test('porsi MILIKKU hari ini (missed) → tetap dikembalikan', () {
      final result = findMyTodaySlot([
        _slot(
          id: 'mine-missed',
          date: now,
          holder: 'Kamu',
          isMe: true,
          status: RelayStatus.missed,
        ),
      ], now: now);

      expect(result?.id, 'mine-missed');
    });

    test('porsi MILIKKU yang sudah done → diabaikan', () {
      final result = findMyTodaySlot([
        _slot(
          id: 'mine-done',
          date: now,
          holder: 'Kamu',
          isMe: true,
          status: RelayStatus.done,
        ),
      ], now: now);

      expect(result, isNull);
    });

    test('running diprioritaskan atas scheduled milikku di hari sama', () {
      final result = findMyTodaySlot([
        _slot(id: 'mine-scheduled', date: now, isMe: true),
        _slot(
          id: 'mine-running',
          date: now,
          isMe: true,
          status: RelayStatus.running,
        ),
      ], now: now);

      expect(result?.id, 'mine-running');
    });

    test('porsi MILIKKU BESOK → diabaikan', () {
      final result = findMyTodaySlot([
        _slot(
          id: 'mine-tomorrow',
          date: now.add(const Duration(days: 1)),
          isMe: true,
        ),
      ], now: now);

      expect(result, isNull);
    });

    test('porsi hari ini yang bukan milikku → diabaikan', () {
      final result = findMyTodaySlot([
        _slot(id: 'other', date: now, holder: 'Fajar'),
      ], now: now);

      expect(result, isNull);
    });

    test('tak ada porsi milikku → null', () {
      expect(findMyTodaySlot(const [], now: now), isNull);
    });

    test('dipilih dari titik isMe, bukan dari kecocokan nama', () {
      // Nama pemegang kebetulan sama, tetapi bukan porsiku → tetap diabaikan.
      final result = findMyTodaySlot([
        _slot(id: 'namesake', date: now, holder: 'Kamu'),
      ], now: now);

      expect(result, isNull);
    });
  });

  group('findTodayScheduled', () {
    test('porsi terbuka HARI INI (belum dipegang) → dikembalikan', () {
      final result = findTodayScheduled([
        _slot(id: 'open', date: now, open: true),
      ], now: now);

      expect(result?.id, 'open');
    });

    test('porsi HARI INI dipegang orang lain → dikembalikan', () {
      final result = findTodayScheduled([
        _slot(id: 'other', date: now, holder: 'Fajar'),
      ], now: now);

      expect(result?.id, 'other');
    });

    test('porsi HARI INI milikku → diabaikan (ditangani findMyTodaySlot)', () {
      final result = findTodayScheduled([
        _slot(id: 'mine', date: now, holder: 'Kamu', isMe: true),
      ], now: now);

      expect(result, isNull);
    });

    test('porsi BESOK → diabaikan', () {
      final result = findTodayScheduled([
        _slot(
          id: 'tomorrow',
          date: now.add(const Duration(days: 1)),
          open: true,
        ),
      ], now: now);

      expect(result, isNull);
    });

    test('porsi HARI INI berstatus running (bukan milikku) → diabaikan', () {
      final result = findTodayScheduled([
        _slot(
          id: 'running',
          date: now,
          status: RelayStatus.running,
          holder: 'Fajar',
        ),
      ], now: now);

      expect(result, isNull);
    });

    test('terbuka diprioritaskan atas yang dipegang orang lain', () {
      final result = findTodayScheduled([
        _slot(id: 'other', date: now, holder: 'Fajar'),
        _slot(id: 'open', date: now, open: true),
      ], now: now);

      expect(result?.id, 'open');
    });

    test(
      'pemegang tersembunyi tidak diklaim sebagai milikku → dikembalikan',
      () {
        final result = findTodayScheduled([
          _slot(id: 'hidden', date: now, hidden: true),
        ], now: now);

        expect(result?.id, 'hidden');
      },
    );

    test('tak ada porsi hari ini → null', () {
      expect(findTodayScheduled(const [], now: now), isNull);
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
