import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_analytics.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_relay_slot.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/relay_slot_member.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/verse_position.dart';

/// Fixture posisi surah/ayat ringkas — cukup untuk menguji pemetaan tanpa I/O.
/// [juz] dan [page] kini wajib non-nullable di [Position]; bila tak diisi
/// digunakan nilai default yang masuk akal.
VersePosition _pos(
  int surah,
  int verse,
  String name, {
  int? juz,
  int? page,
}) => VersePosition(
  surah: surah,
  verse: verse,
  surahNameId: name,
  surahNameArabic: 'ع',
  juz: juz ?? 1,
  page: page ?? 1,
);

void main() {
  group('VersePosition', () {
    test('membawa surah, ayat, nama ID/Arab, juz & halaman', () {
      const position = VersePosition(
        surah: 2,
        verse: 41,
        surahNameId: 'Al-Baqarah',
        surahNameArabic: 'البقرة',
        juz: 1,
        page: 7,
      );

      expect(position.surah, 2);
      expect(position.verse, 41);
      expect(position.surahNameId, 'Al-Baqarah');
      expect(position.surahNameArabic, 'البقرة');
      expect(position.juz, 1);
      expect(position.page, 7);
    });

    test('dua posisi dengan nilai sama dianggap setara (Equatable)', () {
      expect(
        _pos(2, 41, 'Al-Baqarah', juz: 1),
        equals(_pos(2, 41, 'Al-Baqarah', juz: 1)),
      );
      expect(
        _pos(2, 41, 'Al-Baqarah', juz: 1),
        isNot(equals(_pos(2, 42, 'Al-Baqarah', juz: 1))),
      );
    });
  });

  group('KhatamRelaySlot.holderLabel — empat keadaan', () {
    KhatamRelaySlot slotWith({
      String? holder,
      bool isHidden = false,
      bool isOpenForRelay = false,
      RelayStatus status = RelayStatus.scheduled,
    }) => KhatamRelaySlot(
      id: 'slot-1',
      dayNumber: 1,
      date: DateTime(2026, 9, 1),
      timeRange: '05:00 – 14:00',
      verseRange: 'Al-Baqarah 21 – 40',
      start: _pos(2, 21, 'Al-Baqarah'),
      end: _pos(2, 40, 'Al-Baqarah'),
      status: status,
      member: holder == null ? null : RelaySlotMember(id: 'u-1', name: holder),
      isHidden: isHidden,
      isOpenForRelay: isOpenForRelay,
    );

    test('ada pemegang → tampilkan namanya', () {
      expect(slotWith(holder: 'Aisyah').holderLabel, 'Aisyah');
    });

    test('belum dipegang → "Belum dipegang"', () {
      expect(slotWith().holderLabel, 'Belum dipegang');
    });

    test('tersembunyi → "Tersembunyi" (tak bocorkan nama)', () {
      expect(
        slotWith(holder: 'Aisyah', isHidden: true).holderLabel,
        'Tersembunyi',
      );
    });

    test('terbuka untuk relay → tetap "Belum dipegang"', () {
      expect(slotWith(isOpenForRelay: true).holderLabel, 'Belum dipegang');
    });

    test('porsi done dengan pemegang (anggota keluar) → nama tetap tampil', () {
      // §3.20.0: porsi `done` yang pemegangnya sudah keluar selalu menampilkan
      // identitas kontributornya (host & non-host), bukan "Tersembunyi".
      expect(
        slotWith(holder: 'Aisyah', status: RelayStatus.done).holderLabel,
        'Aisyah',
      );
      expect(
        slotWith(holder: 'Aisyah', status: RelayStatus.done).isDone,
        isTrue,
      );
    });

    test('RelayStatus.fromWire memetakan nilai wire & jatuh ke scheduled', () {
      expect(RelayStatus.fromWire('taken'), RelayStatus.taken);
      expect(RelayStatus.fromWire('done'), RelayStatus.done);
      expect(RelayStatus.fromWire('missed'), RelayStatus.missed);
      expect(RelayStatus.fromWire('scheduled'), RelayStatus.scheduled);
      expect(RelayStatus.fromWire('aneh'), RelayStatus.scheduled);
      expect(RelayStatus.fromWire(null), RelayStatus.scheduled);
    });

    test('KhatamReadingStatus.fromWire tanpa `open` → jatuh ke scheduled', () {
      expect(KhatamReadingStatus.fromWire('done'), KhatamReadingStatus.done);
      expect(KhatamReadingStatus.fromWire('taken'), KhatamReadingStatus.taken);
      expect(
        KhatamReadingStatus.fromWire('scheduled'),
        KhatamReadingStatus.scheduled,
      );
      expect(KhatamReadingStatus.fromWire('missed'), KhatamReadingStatus.missed);
      // Nilai `open` (payload lama) & nilai tak dikenal → scheduled.
      expect(
        KhatamReadingStatus.fromWire('open'),
        KhatamReadingStatus.scheduled,
      );
      expect(
        KhatamReadingStatus.fromWire('aneh'),
        KhatamReadingStatus.scheduled,
      );
      expect(KhatamReadingStatus.fromWire(null), KhatamReadingStatus.scheduled);
    });
  });

  group('KhatamGroupAnalytics.surahsTouched — lintas surah', () {
    KhatamReadingDetail reading(int startSurah, int endSurah) {
      return KhatamReadingDetail(
        id: 'r-$startSurah-$endSurah',
        verseRange: 'x',
        start: _pos(startSurah, 1, 'S$startSurah'),
        end: _pos(endSurah, 10, 'S$endSurah'),
        status: KhatamReadingStatus.done,
        date: DateTime(2026, 9, 1),
      );
    }

    KhatamMemberDetail detailOf(
      String id,
      bool hasConsent,
      List<KhatamReadingDetail> readings,
    ) => KhatamMemberDetail(
      member: KhatamGroupMember(
        id: id,
        name: id,
        isHost: false,
        hasConsent: hasConsent,
      ),
      readings: readings,
      portionsDone: 0,
      portionsTaken: 0,
      versesRead: 0,
    );

    KhatamGroupAnalytics analyticsOf(List<KhatamMemberDetail> details) =>
        KhatamGroupAnalytics(
          progress: const [],
          slots: const KhatamSlotBreakdown(
            done: 0,
            taken: 0,
            scheduled: 0,
            missed: 0,
            open: 0,
          ),
          contributions: const [],
          memberDetails: details,
          currentStreak: 0,
          longestStreak: 0,
          averagePortionsPerDay: 0,
          rangeStart: DateTime(2026, 9, 1),
          rangeEnd: DateTime(2026, 9, 2),
        );

    test('menyentuh kedua ujung saat rentang menyeberang surah', () {
      // Al-Baqarah (2) → Ali Imran (3): dua surah tersentuh.
      final analytics = analyticsOf([
        detailOf('a', true, [reading(2, 3)]),
      ]);
      expect(analytics.surahsTouched, [2, 3]);
    });

    test('satu surah dalam rentang hanya menandai satu surah', () {
      final analytics = analyticsOf([
        detailOf('a', true, [reading(2, 2)]),
      ]);
      expect(analytics.surahsTouched, [2]);
    });

    test('unik & urut menaik lintas anggota', () {
      final analytics = analyticsOf([
        detailOf('a', true, [reading(3, 3)]),
        detailOf('b', true, [reading(2, 2)]),
        detailOf('c', true, [reading(2, 3)]),
      ]);
      final list = analytics.surahsTouched;
      expect(list, equals([...list]..sort()));
      expect(list.toSet().length, list.length);
      expect(list, [2, 3]);
    });

    test(
      'anggota tanpa consent membawa bacaan kosong → tak menyentuh apa pun',
      () {
        final analytics = analyticsOf([
          detailOf('hidden', false, const []),
          detailOf('shown', true, [reading(2, 2)]),
        ]);
        expect(analytics.surahsTouched, [2]);
      },
    );

    test('totalVersesRead menjumlahkan lintas anggota', () {
      KhatamMemberDetail withVerses(int verses) => KhatamMemberDetail(
        member: const KhatamGroupMember(
          id: 'm',
          name: 'm',
          isHost: false,
          hasConsent: true,
        ),
        readings: const [],
        portionsDone: 0,
        portionsTaken: 0,
        versesRead: verses,
      );

      final analytics = analyticsOf([withVerses(10), withVerses(5)]);
      expect(analytics.totalVersesRead, 15);
    });
  });

  group('KhatamGroupAnalytics.dailyCompletion — penyelesaian per hari', () {
    KhatamReadingDetail reading(
      DateTime date, {
      KhatamReadingStatus status = KhatamReadingStatus.done,
      String id = 'r',
    }) => KhatamReadingDetail(
      id: id,
      verseRange: 'x',
      status: status,
      date: date,
    );

    KhatamMemberDetail detail(String id, List<KhatamReadingDetail> readings) =>
        KhatamMemberDetail(
          member: KhatamGroupMember(
            id: id,
            name: id,
            isHost: false,
            hasConsent: true,
          ),
          readings: readings,
          portionsDone: 0,
          portionsTaken: 0,
          versesRead: 0,
        );

    KhatamGroupAnalytics analyticsOf(List<KhatamMemberDetail> details) =>
        KhatamGroupAnalytics(
          progress: const [],
          slots: const KhatamSlotBreakdown(
            done: 0,
            taken: 0,
            scheduled: 0,
            missed: 0,
            open: 0,
          ),
          contributions: const [],
          memberDetails: details,
          currentStreak: 0,
          longestStreak: 0,
          averagePortionsPerDay: 0,
          rangeStart: DateTime(2026, 9, 1),
          rangeEnd: DateTime(2026, 9, 3),
        );

    test('menghitung rasio tuntas per hari, urut menaik', () {
      final analytics = analyticsOf([
        detail('a', [
          reading(DateTime(2026, 9, 2), id: 'a1'),
          reading(
            DateTime(2026, 9, 2),
            status: KhatamReadingStatus.missed,
            id: 'a2',
          ),
          reading(DateTime(2026, 9, 1), id: 'a3'),
        ]),
      ]);

      final daily = analytics.dailyCompletion;
      expect(daily.map((d) => d.date).toList(), [
        DateTime(2026, 9, 1),
        DateTime(2026, 9, 2),
      ]);
      expect(daily.map((d) => d.percent).toList(), [100, 50]);
    });

    test('menggabungkan bacaan lintas anggota pada hari yang sama', () {
      final analytics = analyticsOf([
        detail('a', [reading(DateTime(2026, 9, 1), id: 'a1')]),
        detail('b', [
          reading(
            DateTime(2026, 9, 1),
            status: KhatamReadingStatus.taken,
            id: 'b1',
          ),
        ]),
      ]);

      expect(analytics.dailyCompletion.single.percent, 50);
    });

    test('jam pada date dinormalkan → satu ember per hari', () {
      final analytics = analyticsOf([
        detail('a', [
          reading(DateTime(2026, 9, 1, 5), id: 'a1'),
          reading(DateTime(2026, 9, 1, 22), id: 'a2'),
        ]),
      ]);

      expect(analytics.dailyCompletion.length, 1);
      expect(analytics.dailyCompletion.single.date, DateTime(2026, 9, 1));
      expect(analytics.dailyCompletion.single.percent, 100);
    });

    test('hari tanpa bacaan tak dimunculkan (bukan 0)', () {
      final analytics = analyticsOf([
        detail('a', [
          reading(DateTime(2026, 9, 1), id: 'a1'),
          reading(DateTime(2026, 9, 3), id: 'a3'),
        ]),
      ]);

      final days = analytics.dailyCompletion.map((d) => d.date).toList();
      expect(days, [DateTime(2026, 9, 1), DateTime(2026, 9, 3)]);
      expect(days.contains(DateTime(2026, 9, 2)), isFalse);
    });

    test('tanpa bacaan sama sekali → seri kosong', () {
      expect(analyticsOf([detail('a', const [])]).dailyCompletion, isEmpty);
    });

    test('anggota tanpa consent (readings kosong) tak mengotori seri', () {
      final analytics = analyticsOf([
        detail('hidden', const []),
        detail('shown', [reading(DateTime(2026, 9, 1), id: 's1')]),
      ]);

      expect(analytics.dailyCompletion.length, 1);
      expect(analytics.dailyCompletion.single.percent, 100);
    });
  });

  group('KhatamGroup.daysRemaining', () {
    KhatamGroup groupWith(DateTime target) => KhatamGroup(
      id: 'g',
      name: 'Grup',
      mode: KhatamGroupMode.estafet,
      targetDate: target,
      memberCount: 1,
      collectiveProgressPercent: 0,
    );

    test('nol untuk hari ini (jam dinormalkan)', () {
      final now = DateTime.now();
      expect(
        groupWith(DateTime(now.year, now.month, now.day, 23, 59)).daysRemaining,
        0,
      );
    });

    test('menghitung sisa hari ke depan', () {
      final now = DateTime.now();
      final future = now.add(const Duration(days: 5));
      expect(groupWith(future).daysRemaining, 5);
    });

    test('tidak pernah negatif untuk tanggal lampau', () {
      final past = DateTime.now().subtract(const Duration(days: 40));
      expect(groupWith(past).daysRemaining, 0);
    });
  });

  group('KhatamGroup.startsInFuture', () {
    KhatamGroup groupWith({DateTime? startDate, bool isStarted = false}) =>
        KhatamGroup(
          id: 'g',
          name: 'Grup',
          mode: KhatamGroupMode.estafet,
          targetDate: DateTime.now().add(const Duration(days: 30)),
          startDate: startDate,
          memberCount: 1,
          collectiveProgressPercent: 0,
          isStarted: isStarted,
        );

    test('true bila startDate di hari depan & belum mulai', () {
      final future = DateTime.now().add(const Duration(days: 3));
      expect(groupWith(startDate: future).startsInFuture, isTrue);
    });

    test('false bila startDate hari ini (jam dinormalkan)', () {
      final now = DateTime.now();
      expect(
        groupWith(startDate: DateTime(now.year, now.month, now.day, 23, 59))
            .startsInFuture,
        isFalse,
      );
    });

    test('false bila tak ada startDate', () {
      expect(groupWith().startsInFuture, isFalse);
    });

    test('false bila grup sudah mulai meski startDate di depan', () {
      final future = DateTime.now().add(const Duration(days: 3));
      expect(
        groupWith(startDate: future, isStarted: true).startsInFuture,
        isFalse,
      );
    });
  });

  group('KhatamGroupMember.visibleProgress', () {
    test('tanpa consent → null (UI "Tersembunyi")', () {
      const member = KhatamGroupMember(
        id: 'm',
        name: 'M',
        isHost: false,
        hasConsent: false,
        progressPercent: 80,
      );
      expect(member.visibleProgress(), isNull);
    });

    test('dengan consent → membawa angka apa adanya', () {
      const member = KhatamGroupMember(
        id: 'm',
        name: 'M',
        isHost: false,
        hasConsent: true,
        progressPercent: 80,
      );
      expect(member.visibleProgress(), 80);
    });

    test('tanpa consent TETAPI penonton host → angka tetap tampil', () {
      const member = KhatamGroupMember(
        id: 'm',
        name: 'M',
        isHost: false,
        hasConsent: false,
        progressPercent: 80,
      );
      expect(member.visibleProgress(viewerIsHost: true), 80);
    });

    test('host + server kirim null → 0, bukan blur', () {
      const member = KhatamGroupMember(
        id: 'm',
        name: 'M',
        isHost: false,
        hasConsent: false,
      );
      expect(member.visibleProgress(viewerIsHost: true), 0);
    });

    test('non-host dengan consent + server kirim null → 0', () {
      const member = KhatamGroupMember(
        id: 'm',
        name: 'M',
        isHost: false,
        hasConsent: true,
      );
      expect(member.visibleProgress(), 0);
    });

    test('non-host tanpa consent → tetap null walau ada angka', () {
      const member = KhatamGroupMember(
        id: 'm',
        name: 'M',
        isHost: false,
        hasConsent: false,
        progressPercent: 80,
      );
      expect(member.visibleProgress(viewerIsHost: false), isNull);
    });

    // Consent menyembunyikan progres dari ORANG LAIN, bukan dari diri sendiri.
    test('diri sendiri (isMe) tanpa consent → tetap angka', () {
      const member = KhatamGroupMember(
        id: 'm',
        name: 'M',
        isHost: false,
        isMe: true,
        hasConsent: false,
        progressPercent: 80,
      );
      expect(member.visibleProgress(viewerIsHost: false), 80);
    });
  });

  group('KhatamGroupMode.fromWire', () {
    test('mendukung estafet & bersama, jatuh ke estafet untuk nilai lain', () {
      expect(KhatamGroupMode.fromWire('bersama'), KhatamGroupMode.bersama);
      expect(KhatamGroupMode.fromWire('estafet'), KhatamGroupMode.estafet);
      expect(KhatamGroupMode.fromWire('aneh'), KhatamGroupMode.estafet);
      expect(KhatamGroupMode.fromWire(null), KhatamGroupMode.estafet);
    });
  });
}
