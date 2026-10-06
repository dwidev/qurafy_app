import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_relay_board.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_relay_slot.dart';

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

  group('KhatamRelayBoard.myTodaySlot', () {
    test('porsi MILIKKU hari ini (scheduled) → dikembalikan', () {
      final board = KhatamRelayBoard([
        _slot(id: 'mine', date: now, holder: 'Kamu', isMe: true),
      ]);

      expect(board.myTodaySlot(now: now)?.id, 'mine');
    });

    test('porsi MILIKKU hari ini (running) → dikembalikan', () {
      final board = KhatamRelayBoard([
        _slot(
          id: 'mine-running',
          date: now,
          holder: 'Kamu',
          isMe: true,
          status: RelayStatus.running,
        ),
      ]);

      expect(board.myTodaySlot(now: now)?.id, 'mine-running');
    });

    test('porsi MILIKKU hari ini (missed) → tetap dikembalikan', () {
      final board = KhatamRelayBoard([
        _slot(
          id: 'mine-missed',
          date: now,
          holder: 'Kamu',
          isMe: true,
          status: RelayStatus.missed,
        ),
      ]);

      expect(board.myTodaySlot(now: now)?.id, 'mine-missed');
    });

    test('porsi MILIKKU yang sudah done → diabaikan', () {
      final board = KhatamRelayBoard([
        _slot(
          id: 'mine-done',
          date: now,
          holder: 'Kamu',
          isMe: true,
          status: RelayStatus.done,
        ),
      ]);

      expect(board.myTodaySlot(now: now), isNull);
    });

    test('running diprioritaskan atas scheduled milikku di hari sama', () {
      final board = KhatamRelayBoard([
        _slot(id: 'mine-scheduled', date: now, isMe: true),
        _slot(
          id: 'mine-running',
          date: now,
          isMe: true,
          status: RelayStatus.running,
        ),
      ]);

      expect(board.myTodaySlot(now: now)?.id, 'mine-running');
    });

    test('porsi MILIKKU BESOK → diabaikan', () {
      final board = KhatamRelayBoard([
        _slot(
          id: 'mine-tomorrow',
          date: now.add(const Duration(days: 1)),
          isMe: true,
        ),
      ]);

      expect(board.myTodaySlot(now: now), isNull);
    });

    test('porsi hari ini yang bukan milikku → diabaikan', () {
      final board = KhatamRelayBoard([
        _slot(id: 'other', date: now, holder: 'Fajar'),
      ]);

      expect(board.myTodaySlot(now: now), isNull);
    });

    test('tak ada porsi milikku → null', () {
      expect(const KhatamRelayBoard.empty().myTodaySlot(now: now), isNull);
    });

    test('dipilih dari titik isMe, bukan dari kecocokan nama', () {
      final board = KhatamRelayBoard([
        _slot(id: 'namesake', date: now, holder: 'Kamu'),
      ]);

      expect(board.myTodaySlot(now: now), isNull);
    });
  });

  group('KhatamRelayBoard.todaySlotForOthers', () {
    test('porsi terbuka HARI INI (belum dipegang) → dikembalikan', () {
      final board = KhatamRelayBoard([
        _slot(id: 'open', date: now, open: true),
      ]);

      expect(board.todaySlotForOthers(now: now)?.id, 'open');
    });

    test('porsi HARI INI dipegang orang lain → dikembalikan', () {
      final board = KhatamRelayBoard([
        _slot(id: 'other', date: now, holder: 'Fajar'),
      ]);

      expect(board.todaySlotForOthers(now: now)?.id, 'other');
    });

    test('porsi HARI INI milikku → diabaikan (ditangani myTodaySlot)', () {
      final board = KhatamRelayBoard([
        _slot(id: 'mine', date: now, holder: 'Kamu', isMe: true),
      ]);

      expect(board.todaySlotForOthers(now: now), isNull);
    });

    test('porsi BESOK → diabaikan', () {
      final board = KhatamRelayBoard([
        _slot(id: 'tomorrow', date: now.add(const Duration(days: 1)), open: true),
      ]);

      expect(board.todaySlotForOthers(now: now), isNull);
    });

    test('porsi HARI INI berstatus running (bukan milikku) → diabaikan', () {
      final board = KhatamRelayBoard([
        _slot(
          id: 'running',
          date: now,
          status: RelayStatus.running,
          holder: 'Fajar',
        ),
      ]);

      expect(board.todaySlotForOthers(now: now), isNull);
    });

    test('terbuka diprioritaskan atas yang dipegang orang lain', () {
      final board = KhatamRelayBoard([
        _slot(id: 'other', date: now, holder: 'Fajar'),
        _slot(id: 'open', date: now, open: true),
      ]);

      expect(board.todaySlotForOthers(now: now)?.id, 'open');
    });

    test('pemegang tersembunyi tidak diklaim sebagai milikku → dikembalikan', () {
      final board = KhatamRelayBoard([
        _slot(id: 'hidden', date: now, hidden: true),
      ]);

      expect(board.todaySlotForOthers(now: now)?.id, 'hidden');
    });

    test('tak ada porsi hari ini → null', () {
      expect(const KhatamRelayBoard.empty().todaySlotForOthers(now: now), isNull);
    });
  });

  group('KhatamRelayBoard.upcomingAfter / listedUpcoming', () {
    test('hanya porsi scheduled SETELAH hari ini', () {
      final board = KhatamRelayBoard([
        _slot(id: 'today', date: now),
        _slot(
          id: 'tomorrow',
          date: now.add(const Duration(days: 1)),
        ),
        _slot(
          id: 'dayafter',
          date: now.add(const Duration(days: 2)),
        ),
        _slot(
          id: 'past',
          date: now.subtract(const Duration(days: 1)),
        ),
      ]);

      final ids = board.upcomingAfter(now: now).map((s) => s.id).toList();
      expect(ids, ['tomorrow', 'dayafter']);
    });

    test('porsi mendatang yang terbuka disembunyikan dari deret', () {
      final tomorrow = now.add(const Duration(days: 1));
      final board = KhatamRelayBoard([
        _slot(id: 'held', date: tomorrow, holder: 'Fajar'),
        _slot(id: 'open', date: tomorrow, open: true),
      ]);

      final ids = board.listedUpcoming(now: now).map((s) => s.id).toList();
      expect(ids, ['held']);
    });

    test('porsi mendatang berstatus running bukan "scheduled" → tidak masuk', () {
      final tomorrow = now.add(const Duration(days: 1));
      final board = KhatamRelayBoard([
        _slot(id: 'running', date: tomorrow, status: RelayStatus.running),
      ]);

      expect(board.upcomingAfter(now: now), isEmpty);
    });
  });

  group('KhatamRelayBoard agregat', () {
    test('total, openCount, doneCount', () {
      final board = KhatamRelayBoard([
        _slot(id: 'a', date: now, open: true),
        _slot(id: 'b', date: now, status: RelayStatus.done),
        _slot(id: 'c', date: now, status: RelayStatus.done),
      ]);

      expect(board.total, 3);
      expect(board.openCount, 1);
      expect(board.doneCount, 2);
    });

    test('groupedByDay mengelompokkan per hari, urut kemunculan', () {
      final board = KhatamRelayBoard([
        _slot(id: 'd1-a', date: now),
        _slot(id: 'd1-b', date: now.add(const Duration(hours: 3))),
        _slot(id: 'd2', date: now.add(const Duration(days: 1))),
      ]);

      final days = board.groupedByDay();
      expect(days.length, 2);
      expect(days.first.slots.map((s) => s.id), ['d1-a', 'd1-b']);
      expect(days.last.slots.map((s) => s.id), ['d2']);
    });

    test('holderOf menemukan anggota dari nama pemegang', () {
      final slot = _slot(id: 's', date: now, holder: 'Fajar');
      const members = [
        KhatamGroupMember(
          id: 'm',
          name: 'Fajar',
          isHost: false,
          hasConsent: true,
        ),
      ];

      expect(KhatamRelayBoard.holderOf(slot, members)?.id, 'm');
    });

    test('holderOf → null saat tersembunyi / tanpa nama / nama tak cocok', () {
      const members = [
        KhatamGroupMember(
          id: 'm',
          name: 'Fajar',
          isHost: false,
          hasConsent: true,
        ),
      ];

      expect(
        KhatamRelayBoard.holderOf(_slot(id: 's', date: now, hidden: true), members),
        isNull,
      );
      expect(KhatamRelayBoard.holderOf(_slot(id: 's', date: now), members), isNull);
      expect(
        KhatamRelayBoard.holderOf(
          _slot(id: 's', date: now, holder: 'Siapa'),
          members,
        ),
        isNull,
      );
    });
  });

  group('KhatamRelaySlot aturan hari & label', () {
    test('isToday / isTomorrow abaikan jam', () {
      final slot = _slot(id: 's', date: DateTime(2026, 10, 6, 5));

      expect(slot.isToday(now: now), isTrue);
      expect(slot.isTomorrow(now: now), isFalse);
      expect(
        slot.isTomorrow(now: DateTime(2026, 10, 5, 23)),
        isTrue,
      );
    });

    test('readActionLabel per status', () {
      expect(
        _slot(id: 's', date: now, status: RelayStatus.scheduled).readActionLabel,
        'Mulai baca',
      );
      expect(
        _slot(id: 's', date: now, status: RelayStatus.running).readActionLabel,
        'Lanjut baca',
      );
      expect(
        _slot(id: 's', date: now, status: RelayStatus.missed).readActionLabel,
        'Baca sekarang',
      );
      expect(
        _slot(id: 's', date: now, status: RelayStatus.done).readActionLabel,
        'Baca lagi hari ini',
      );
    });

    test('isUpcomingAfter hanya untuk scheduled setelah hari itu', () {
      final tomorrow = now.add(const Duration(days: 1));
      expect(
        _slot(id: 's', date: tomorrow, status: RelayStatus.scheduled)
            .isUpcomingAfter(now),
        isTrue,
      );
      expect(
        _slot(id: 's', date: tomorrow, status: RelayStatus.running)
            .isUpcomingAfter(now),
        isFalse,
      );
      expect(_slot(id: 's', date: now).isUpcomingAfter(now), isFalse);
    });
  });
}
