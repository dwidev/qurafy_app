import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/reading_bar_chart.dart';
import 'package:qurafy_app/features/weekly_recap/data/models/weekly_recap_model.dart';
import 'package:qurafy_app/features/weekly_recap/domain/entities/weekly_recap.dart';
import 'package:qurafy_app/features/weekly_recap/presentation/cubit/weekly_recap_cubit.dart';
import 'package:qurafy_app/features/weekly_recap/presentation/cubit/weekly_recap_state.dart';
import 'package:qurafy_app/features/weekly_recap/presentation/pages/weekly_recap_detail_page.dart';

/// Cubit palsu yang langsung memancarkan rekap tanpa menyentuh jaringan.
class _FakeCubit extends Cubit<WeeklyRecapState> implements WeeklyRecapCubit {
  _FakeCubit(this._recap) : super(WeeklyRecapInitial());

  final WeeklyRecap _recap;

  @override
  Future<void> load({required String weekStart}) async {
    emit(WeeklyRecapLoaded(_recap));
  }

  @override
  Future<void> dismiss(String weekStart) async {}

  @override
  Future<bool> isDismissed(String weekStart) async => false;
}

/// Rekap dengan menit tertentu per hari.
///
/// Angka harian ditempatkan di `schedules[]`, sesuai contract §8.3 — level
/// hari tidak lagi membawa `duration`/`pagesRead`.
WeeklyRecap _recapWithMinutes(List<int> minutes) {
  Map<String, dynamic> dur(int m) => {
    'seconds': m * 60,
    'minutes': m,
    'hours': (m / 60 * 10).round() / 10,
  };

  return WeeklyRecapModel.fromJson({
    'weekStart': '2026-09-28',
    'weekEnd': '2026-10-04',
    'weekLabel': '28 Sep - 4 Okt 2026',
    'isEmpty': false,
    'totalReading': {
      'seconds': minutes.fold<int>(0, (a, b) => a + b) * 60,
      'minutes': minutes.fold<int>(0, (a, b) => a + b),
      'hours': (minutes.fold<int>(0, (a, b) => a + b) / 60 * 10).round() / 10,
    },
    'totalPagesRead': 30,
    'activeDays': minutes.where((m) => m > 0).length,
    'targetMetDays': 4,
    'missedDays': 1,
    'pausedDays': 1,
    'dailyBreakdown': List.generate(7, (i) {
      return {
        'date': '2026-09-${28 + i}',
        'dayName': ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][i],
        'status': minutes[i] == 0 ? 'missed' : 'completed',
        'isTargetMet': minutes[i] > 0,
        // Hari tanpa bacaan tidak mengirim `schedules` (§8.3 omitempty).
        if (minutes[i] > 0)
          'schedules': [
            {
              'scope': 'personal',
              'duration': dur(minutes[i]),
              'pagesRead': 3,
              'sessionCount': 1,
            },
          ],
      };
    }),
  });
}

/// Rekap dengan segmen **personal dan grup terpisah** per hari.
///
/// `personal[i]` & `group[i]` adalah menit; bentuk payload mengikuti §8.3
/// (angka per hari hanya di `schedules[]`, total pekan tetap di level atas).
WeeklyRecap _recapMixed(List<int> personal, List<int> group) {
  int sum(List<int> xs) => xs.fold<int>(0, (a, b) => a + b);
  Map<String, dynamic> dur(int minutes) => {
    'seconds': minutes * 60,
    'minutes': minutes,
    'hours': (minutes / 60 * 10).round() / 10,
  };

  return WeeklyRecapModel.fromJson({
    'weekStart': '2026-09-28',
    'weekEnd': '2026-10-04',
    'weekLabel': '28 Sep - 4 Okt 2026',
    'isEmpty': false,
    'totalReading': dur(sum(personal) + sum(group)),
    'totalPersonalReading': dur(sum(personal)),
    'totalGroupReading': dur(sum(group)),
    'totalPagesRead': 30,
    // Halaman per segmen diturunkan dari menitnya, bukan angka tetap: kalau
    // `totalGroupPages` selalu 6, pekan personal murni tetap terdeteksi punya
    // grup dan kartu hero pecah jadi dua kolom.
    'totalPersonalPages': personal.where((m) => m > 0).length * 3,
    'totalGroupPages': group.where((m) => m > 0).length * 2,
    'activeDays': 5,
    'targetMetDays': 4,
    'missedDays': 1,
    'pausedDays': 1,
    'dailyBreakdown': List.generate(7, (i) {
      return {
        'date': '2026-09-${28 + i}',
        'dayName': ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][i],
        'status': (personal[i] + group[i]) == 0 ? 'missed' : 'completed',
        'isTargetMet': personal[i] > 0,
        'schedules': [
          if (personal[i] > 0)
            {
              'scope': 'personal',
              'duration': dur(personal[i]),
              'pagesRead': 3,
              'sessionCount': 1,
            },
          if (group[i] > 0)
            {
              'scope': 'group',
              'duration': dur(group[i]),
              'pagesRead': 2,
              'sessionCount': 1,
            },
        ],
      };
    }),
  });
}

Future<void> _pump(WidgetTester tester, WeeklyRecap recap) async {
  final fake = _FakeCubit(recap);
  getIt.registerFactory<WeeklyRecapCubit>(() => fake);
  addTearDown(() => getIt.unregister<WeeklyRecapCubit>());

  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,

      theme: QurafyTheme.light,
      home: const WeeklyRecapDetailPage(weekStart: '2026-09-28'),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  _schedulesGroup();

  group('WeeklyRecapDetailPage grafik batang', () {
    testWidgets('menampilkan grafik batang menit tujuh hari', (tester) async {
      await _pump(tester, _recapWithMinutes([20, 30, 15, 0, 40, 10, 20]));

      final chart = tester.widget<ReadingBarChart>(
        find.byType(ReadingBarChart),
      );
      expect(chart.points, hasLength(7));
      expect(chart.points[0].dayLabel, 'Sen');
      expect(chart.points[0].minutesRead, 20);
      expect(chart.points[4].minutesRead, 40);
      expect(chart.points[3].minutesRead, 0);
    });

    testWidgets('tidak mengarang target menit yang tidak ada di kontrak', (
      tester,
    ) async {
      await _pump(tester, _recapWithMinutes([20, 30, 15, 0, 40, 10, 20]));

      final chart = tester.widget<ReadingBarChart>(
        find.byType(ReadingBarChart),
      );
      // §8.3 tidak mengirim target menit harian; garis target pun tidak ada.
      expect(chart.targetMinutes, isNull);
      // Pekan rekap sudah lewat, jadi tak ada hari yang ditandai "hari ini".
      expect(chart.points.every((p) => !p.isToday), isTrue);
    });
  });

  group('WeeklyRecapDetailPage personal vs grup', () {
    testWidgets('hari yang hanya dibaca grup menampilkan angkanya di header', (
      tester,
    ) async {
      // Regresi: header kartu harian dulu memakai menit & halaman **personal**
      // saja, sehingga hari yang hanya berisi Khatam Bareng tampil
      // "0 menit · 0 halaman" padahal blok jadwalnya di bawah menyebut angka
      // yang benar. Payload ini meniru respons nyata untuk hari seperti itu.
      final recap = WeeklyRecapModel.fromJson({
        'weekStart': '2026-10-24',
        'weekEnd': '2026-10-30',
        'weekLabel': '24 - 30 Okt 2026',
        'isEmpty': false,
        'totalReading': {'seconds': 61, 'minutes': 1, 'hours': 0},
        'totalGroupReading': {'seconds': 61, 'minutes': 1, 'hours': 0},
        'totalPersonalReading': {'seconds': 0, 'minutes': 0, 'hours': 0},
        'totalPagesRead': 3,
        'totalGroupPages': 3,
        'totalPersonalPages': 0,
        'activeDays': 1,
        'targetMetDays': 0,
        'missedDays': 6,
        'pausedDays': 0,
        'dailyBreakdown': [
          {
            'date': '2026-10-30',
            'dayName': 'Jum',
            'status': 'completed',
            'isTargetMet': false,
            'schedules': [
              {
                'scope': 'group',
                'planName': 'Khatam Bersama',
                'startPosition': {
                  'page': 455,
                  'surah': 38,
                  'verse': 29,
                  'juz': 23,
                  'surahNameId': 'Sad',
                  'surahNameArabic': 'ص',
                },
                'endPosition': {
                  'page': 457,
                  'surah': 38,
                  'verse': 78,
                  'juz': 23,
                  'surahNameId': 'Sad',
                  'surahNameArabic': 'ص',
                },
                'duration': {'seconds': 61, 'minutes': 1, 'hours': 0},
                'pagesRead': 3,
                'sessionCount': 1,
                'sessions': const <Map<String, dynamic>>[],
              },
            ],
          },
        ],
      });

      await _pump(tester, recap);

      // Header ringkas memakai total hari (personal + grup).
      expect(
        find.text('1 menit · 3 halaman · di bawah target'),
        findsOneWidget,
      );
      // Angka nol palsu tidak boleh muncul di header hari itu.
      expect(find.text('0 menit · 0 halaman'), findsNothing);
      // Blok jadwal grup tetap benar dan tetap tampil.
      expect(find.text('Khatam Bersama'), findsOneWidget);
      expect(find.text('1 menit · 3 halaman'), findsOneWidget);
    });

    testWidgets('menit grup diteruskan ke grafik sebagai batang bertumpuk', (
      tester,
    ) async {
      // Sen: 20 pribadi + 10 grup. Titik grafik tetap mencatat menit
      // **pribadi**; `ReadingBarChart` sendiri menambahkan `groupMinutes`.
      // Mengoper total akan menghitung grup dua kali.
      await _pump(
        tester,
        _recapMixed([20, 0, 0, 0, 0, 0, 0], [10, 0, 0, 0, 0, 0, 0]),
      );

      final chart = tester.widget<ReadingBarChart>(
        find.byType(ReadingBarChart),
      );
      expect(chart.points[0].minutesRead, 20, reason: 'titik = personal saja');
      expect(chart.groupMinutes, isNotNull);
      expect(chart.groupMinutes![0], 10, reason: 'segmen grup hari Senin');
    });

    testWidgets('pekan tanpa grup tidak mengirim segmen grup sama sekali', (
      tester,
    ) async {
      await _pump(
        tester,
        _recapMixed([20, 30, 15, 0, 40, 10, 20], [0, 0, 0, 0, 0, 0, 0]),
      );

      final chart = tester.widget<ReadingBarChart>(
        find.byType(ReadingBarChart),
      );
      // `null` — bukan deret nol — supaya grafik tidak menampilkan legenda
      // "Pribadi / Grup" pada pekan yang isinya personal semua.
      expect(chart.groupMinutes, isNull);
    });

    testWidgets('rincian hari yang diketuk memecah Pribadi dan Grup', (
      tester,
    ) async {
      await _pump(
        tester,
        _recapMixed([20, 0, 0, 0, 0, 0, 0], [10, 0, 0, 0, 0, 0, 0]),
      );

      // Grafik berada di bawah hero, jadi digulir dulu ke dalam viewport —
      // mengetuk widget yang masih di luar layar akan meleset dan membuat
      // test lulus tanpa benar-benar membuka rincian.
      await tester.scrollUntilVisible(find.text('Sen').first, 200.0);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sen').first);
      await tester.pumpAndSettle();

      // Rincian hari menampilkan dua kolom segmen, dengan angka dari server:
      // Sen = 20 menit pribadi + 10 menit grup.
      expect(find.text('Pribadi'), findsWidgets);
      expect(find.text('Grup'), findsWidgets);
      expect(find.text('20'), findsWidgets);
      expect(find.text('10'), findsWidgets);
    });

    testWidgets('hero menampilkan pecahan pekan bila ada bacaan grup', (
      tester,
    ) async {
      await _pump(
        tester,
        _recapMixed([20, 0, 0, 0, 0, 0, 0], [10, 0, 0, 0, 0, 0, 0]),
      );

      // Label segmen pekan muncul (bisa juga muncul di rincian hari, jadi
      // dihitung minimal ada).
      expect(find.text('Grup'), findsWidgets);
    });

    testWidgets('pekan personal murni tidak memecah hero jadi dua kolom', (
      tester,
    ) async {
      await _pump(
        tester,
        _recapMixed([20, 30, 15, 0, 40, 10, 20], [0, 0, 0, 0, 0, 0, 0]),
      );

      // Tanpa bacaan grup: tidak ada segmen grup di hero, tidak ada kolom
      // Pribadi/Grup di rincian hari, dan tidak ada legenda grafik.
      expect(find.text('Grup'), findsNothing);
      expect(find.text('Pribadi'), findsNothing);
    });
  });
}

/// Rekap satu hari dengan **dua jadwal**: personal dan Khatam Bareng.
///
/// Bentuk payload mengikuti §8.3 setelah `schedules[]` diperkenalkan: plan,
/// rentang, sesi, dan refleksi tinggal di dalam tiap entri jadwal.
WeeklyRecap _recapWithSchedules() {
  Map<String, dynamic> dur(int minutes) => {
    'seconds': minutes * 60,
    'minutes': minutes,
    'hours': (minutes / 60 * 10).round() / 10,
  };

  Map<String, dynamic> pos(int page, int verse, String name) => {
    'page': page,
    'surah': 5,
    'verse': verse,
    'juz': 6,
    'surahNameId': name,
    'surahNameArabic': 'المائدة',
  };

  return WeeklyRecapModel.fromJson({
    'weekStart': '2026-09-28',
    'weekEnd': '2026-10-04',
    'weekLabel': '28 Sep - 4 Okt 2026',
    'isEmpty': false,
    'totalReading': dur(25),
    'totalPersonalReading': dur(20),
    'totalGroupReading': dur(5),
    'totalPagesRead': 30,
    'totalPersonalPages': 24,
    'totalGroupPages': 6,
    'activeDays': 1,
    'completedDays': 1,
    'targetMetDays': 1,
    'missedDays': 0,
    'pausedDays': 0,
    'dailyBreakdown': [
      {
        'date': '2026-09-28',
        'dayName': 'Sen',
        'status': 'completed',
        'duration': dur(20),
        'groupDuration': dur(5),
        'pagesRead': 24,
        'groupPagesRead': 6,
        'isTargetMet': true,
        'schedules': [
          {
            'scope': 'personal',
            'planName': 'Khatam Ramadhan #1',
            'dayNumber': 1,
            'totalDays': 30,
            'surahNameId': "Al-Ma'idah",
            'surahNameArabic': 'المائدة',
            'startPosition': pos(106, 1, "Al-Ma'idah"),
            'endPosition': pos(112, 40, "Al-Ma'idah"),
            'duration': dur(20),
            'pagesRead': 24,
            'sessionCount': 2,
            'reflection': {
              'feelingEmoji': '🤲',
              'feelingLabel': 'Tenang & Bersyukur',
            },
            'sessions': [
              {
                'sessionId': 's1',
                'scope': 'personal',
                'startedAt': '2026-09-28T05:10:00+07:00',
                'endedAt': '2026-09-28T05:20:00+07:00',
                'duration': dur(10),
                'startPosition': pos(106, 1, "Al-Ma'idah"),
                'endPosition': pos(109, 20, "Al-Ma'idah"),
              },
              {
                'sessionId': 's2',
                'scope': 'personal',
                'startedAt': '2026-09-28T12:05:00+07:00',
                'endedAt': '2026-09-28T12:15:00+07:00',
                'duration': dur(10),
                'startPosition': pos(109, 20, "Al-Ma'idah"),
                'endPosition': pos(112, 40, "Al-Ma'idah"),
              },
            ],
          },
          {
            'scope': 'group',
            'planName': 'Khatam Bareng Keluarga',
            // Tanpa `dayNumber`/`totalDays`: contract §8.3 menyatakan keduanya
            // hanya ada pada entri personal, dan nama surah hanya di posisi.
            'startPosition': pos(112, 41, "Al-Ma'idah"),
            'endPosition': pos(115, 60, "Al-Ma'idah"),
            'duration': dur(5),
            'pagesRead': 6,
            'sessionCount': 1,
            'sessions': [
              {
                'sessionId': 's3',
                'scope': 'group',
                'startedAt': '2026-09-28T20:05:00+07:00',
                'endedAt': '2026-09-28T20:10:00+07:00',
                'duration': dur(5),
                'startPosition': pos(112, 41, "Al-Ma'idah"),
                'endPosition': pos(115, 60, "Al-Ma'idah"),
              },
            ],
          },
        ],
      },
      for (int i = 1; i < 7; i++)
        {
          'date': '2026-09-${28 + i}',
          'dayName': ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][i],
          'status': 'upcoming',
          'duration': dur(0),
          'pagesRead': 0,
          'isTargetMet': false,
        },
    ],
  });
}

/// Rekap yang `activeDays` servernya (5) sengaja tidak sama dengan jumlah hari
/// beraktivitas di `dailyBreakdown` (1). Dipakai membuktikan UI membaca angka
/// server, bukan menghitung ulang.
WeeklyRecap _recapWithMismatchedActiveDays() {
  Map<String, dynamic> dur(int minutes) => {
    'seconds': minutes * 60,
    'minutes': minutes,
    'hours': (minutes / 60 * 10).round() / 10,
  };

  return WeeklyRecapModel.fromJson({
    'weekStart': '2026-09-28',
    'weekEnd': '2026-10-04',
    'weekLabel': '28 Sep - 4 Okt 2026',
    'isEmpty': false,
    'totalReading': dur(30),
    'totalPagesRead': 30,
    'activeDays': 5,
    'completedDays': 4,
    'targetMetDays': 4,
    'missedDays': 1,
    'pausedDays': 1,
    'dailyBreakdown': List.generate(7, (i) {
      return {
        'date': '2026-09-${28 + i}',
        'dayName': ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][i],
        'status': i == 0 ? 'completed' : 'upcoming',
        'duration': dur(i == 0 ? 30 : 0),
        'pagesRead': i == 0 ? 3 : 0,
        'isTargetMet': i == 0,
      };
    }),
  });
}

/// Rekap dua jadwal: personal berisi, dan grup **kosong** (0 menit,
/// 0 halaman, tanpa sesi). Dipakai memastikan blok kosong tidak dirender.
WeeklyRecap _recapWithEmptyGroupSchedule() => _recapTwoSchedules(
  groupDuration: 0,
  groupPages: 0,
  groupSessions: 0,
  groupSessionCount: 0,
);

/// Rekap dua jadwal dengan grup yang halamannya terbaca tetapi durasinya tidak
/// tercatat (`seconds == 0`, contract §8.3).
WeeklyRecap _recapWithUntimedGroup() => _recapTwoSchedules(
  groupDuration: 0,
  groupPages: 6,
  groupSessions: 1,
  groupSessionCount: 1,
);

WeeklyRecap _recapTwoSchedules({
  required int groupDuration,
  required int groupPages,
  required int groupSessions,
  required int groupSessionCount,
}) {
  Map<String, dynamic> dur(int minutes) => {
    'seconds': minutes * 60,
    'minutes': minutes,
    'hours': (minutes / 60 * 10).round() / 10,
  };
  Map<String, dynamic> pos(int page, int verse) => {
    'page': page,
    'surah': 5,
    'verse': verse,
    'juz': 6,
    'surahNameId': "Al-Ma'idah",
    'surahNameArabic': 'المائدة',
  };

  return WeeklyRecapModel.fromJson({
    'weekStart': '2026-09-28',
    'weekEnd': '2026-10-04',
    'weekLabel': '28 Sep - 4 Okt 2026',
    'isEmpty': false,
    'totalReading': dur(20 + groupDuration),
    'totalPersonalReading': dur(20),
    'totalGroupReading': dur(groupDuration),
    'totalPagesRead': 24 + groupPages,
    'activeDays': 1,
    'completedDays': 1,
    'targetMetDays': 1,
    'missedDays': 0,
    'pausedDays': 0,
    'dailyBreakdown': [
      {
        'date': '2026-09-28',
        'dayName': 'Sen',
        'status': 'completed',
        'duration': dur(20),
        if (groupDuration > 0) 'groupDuration': dur(groupDuration),
        'pagesRead': 24,
        if (groupPages > 0) 'groupPagesRead': groupPages,
        'isTargetMet': true,
        'schedules': [
          {
            'scope': 'personal',
            'planName': 'Khatam Ramadhan #1',
            'dayNumber': 1,
            'totalDays': 30,
            'duration': dur(20),
            'pagesRead': 24,
            'sessionCount': 1,
          },
          {
            'scope': 'group',
            'planName': 'Khatam Bareng Keluarga',
            'duration': dur(groupDuration),
            'pagesRead': groupPages,
            'sessionCount': groupSessionCount,
            if (groupSessions > 0)
              'sessions': [
                for (int j = 0; j < groupSessions; j++)
                  {
                    'sessionId': 'g$j',
                    'scope': 'group',
                    'startedAt': '2026-09-28T20:0$j:00+07:00',
                    'endedAt': '2026-09-28T20:1$j:00+07:00',
                    'duration': {'seconds': 0, 'minutes': 0, 'hours': 0.0},
                    'startPosition': pos(112, 41),
                    'endPosition': pos(115, 60),
                  },
              ],
          },
        ],
      },
      for (int i = 1; i < 7; i++)
        {
          'date': '2026-09-${28 + i}',
          'dayName': ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][i],
          'status': 'upcoming',
          'duration': dur(0),
          'pagesRead': 0,
          'isTargetMet': false,
        },
    ],
  });
}

/// Rekap yang catatan refleksinya sudah didekripsi (ada `note`).
///
/// `note` diisi langsung di entity, tidak lewat JSON: `note` adalah hasil
/// dekripsi sisi klien dan sengaja tidak ikut `toJson()` (yang hanya
/// menyimpan bentuk wire). Inilah objek yang benar-benar sampai ke UI.
WeeklyRecap _recapWithDecryptedNote() {
  final base = _recapWithSchedules();
  final day = base.dailyBreakdown.first;
  final personal = day.personalSchedule!;
  return WeeklyRecapModel(
    weekStart: base.weekStart,
    weekEnd: base.weekEnd,
    weekLabel: base.weekLabel,
    isEmpty: base.isEmpty,
    totalReading: base.totalReading,
    totalPersonalReading: base.totalPersonalReading,
    totalGroupReading: base.totalGroupReading,
    totalPagesRead: base.totalPagesRead,
    totalPersonalPages: base.totalPersonalPages,
    totalGroupPages: base.totalGroupPages,
    activeDays: base.activeDays,
    completedDays: base.completedDays,
    targetMetDays: base.targetMetDays,
    missedDays: base.missedDays,
    pausedDays: base.pausedDays,
    dailyBreakdown: [
      day.copyWith(
        schedules: [
          for (final schedule in day.schedules)
            identical(schedule, personal)
                ? schedule.copyWith(
                    reflection: personal.reflection!.copyWith(
                      note:
                          'Alhamdulillah hari ini terasa lebih ringan. Bacaan '
                          "Al-Ma'idah bagian awal banyak bercerita tentang "
                          'nikmat yang sering terlupa.',
                    ),
                  )
                : schedule,
        ],
      ),
      ...base.dailyBreakdown.skip(1),
    ],
  );
}

void _schedulesGroup() {
  group('WeeklyRecapDetailPage daftar jadwal', () {
    testWidgets('hari dengan personal + grup menampilkan dua blok jadwal', (
      tester,
    ) async {
      await _pump(tester, _recapWithSchedules());

      // Kedua nama jadwal tampil, masing-masing dengan identitasnya sendiri.
      expect(find.text('Khatam Ramadhan #1'), findsOneWidget);
      expect(find.text('Khatam Bareng Keluarga'), findsOneWidget);

      // Progres hari dibaca dari entri jadwalnya, bukan dari level hari.
      // Hanya entri personal yang punya label ini: contract §8.3 menyatakan
      // `dayNumber`/`totalDays` hanya milik entri personal, jadi entri grup
      // tidak boleh menampilkan "Hari N dari M".
      expect(find.text('Hari 1 dari 30'), findsOneWidget);
      expect(find.text('Hari 3 dari 30'), findsNothing);

      // Penanda scope (chip kecil berfont 9.5) hanya muncul pada blok grup,
      // bukan pada blok personal. Label "Grup" di hero dan kolom angka harian
      // berukuran lain, jadi disaring lewat ukuran font.
      final scopeTags = find.byWidgetPredicate(
        (w) => w is Text && w.data == 'Grup' && w.style?.fontSize == 9.5,
      );
      expect(scopeTags, findsOneWidget);
    });

    testWidgets('blok grup tidak ikut memakai judul plan personal', (
      tester,
    ) async {
      await _pump(tester, _recapWithSchedules());

      // Judul plan personal harus tepat satu — kalau identitas plan dipinjamkan
      // ke level hari, teks ini muncul di kedua blok.
      expect(find.text('Khatam Ramadhan #1'), findsOneWidget);
    });

    testWidgets('hari aktif memakai angka server, bukan hitungan klien', (
      tester,
    ) async {
      // `activeDays` server sengaja dibuat berbeda dari jumlah hari yang
      // benar-benar beraktivitas di `dailyBreakdown` (di sini 1). Kalau UI
      // menghitung sendiri, yang muncul "1 dari 7"; yang benar "5 dari 7".
      await _pump(tester, _recapWithMismatchedActiveDays());

      expect(find.text('5 hari'), findsWidgets);
      expect(find.text('1 hari'), findsNothing);
    });

    testWidgets('sesi rinci hanya dibuka untuk jadwal dengan >1 sesi', (
      tester,
    ) async {
      await _pump(tester, _recapWithSchedules());

      // Blok personal punya 2 sesi → ringkasan "2 sesi" tampil.
      expect(find.textContaining('2 sesi'), findsWidgets);
      // Sesi grup tunggal tidak menambah baris ringkasan.
      expect(find.textContaining('1 sesi'), findsNothing);
    });
  });

  group('WeeklyRecapDetailPage jadwal tanpa angka', () {
    testWidgets('entri tanpa bacaan tetap tampil agar hari bisa dilabeli', (
      tester,
    ) async {
      await _pump(tester, _recapWithEmptyGroupSchedule());

      // Contract §8.3: entri personal dikirim **meski belum ada bacaan** justru
      // supaya app bisa melabeli hari `missed`/`upcoming` dengan nama plan,
      // nomor hari, dan rentang surah. Menyaringnya menghilangkan konteks itu.
      expect(find.text('Khatam Ramadhan #1'), findsOneWidget);
      expect(find.text('Khatam Bareng Keluarga'), findsOneWidget);
    });

    testWidgets('entri dengan halaman tetapi durasi 0 menampilkan angkanya', (
      tester,
    ) async {
      await _pump(tester, _recapWithUntimedGroup());

      expect(find.text('Khatam Bareng Keluarga'), findsOneWidget);
      expect(find.text('0 menit · 6 halaman'), findsOneWidget);
    });
  });

  group('WeeklyRecapDetailPage kotak refleksi', () {
    testWidgets('refleksi tampil dalam kotak berjudul Catatan Refleksi', (
      tester,
    ) async {
      await _pump(tester, _recapWithSchedules());

      // Judul memberi konteks bahwa isi di bawahnya catatan pribadi, bukan
      // angka bacaan.
      expect(find.text('Catatan Refleksi'), findsOneWidget);
      expect(find.text('Tenang & Bersyukur'), findsOneWidget);
    });

    testWidgets('catatan hasil dekripsi ikut tampil di dalam kotak', (
      tester,
    ) async {
      await _pump(tester, _recapWithDecryptedNote());

      expect(find.text('Catatan Refleksi'), findsOneWidget);
      expect(
        find.textContaining('Alhamdulillah hari ini terasa lebih ringan'),
        findsOneWidget,
      );
    });

    testWidgets('judul tetap tampil walau catatan gagal didekripsi', (
      tester,
    ) async {
      // Payload punya ciphertext (mood saja), tanpa `note`. Kotak harus tetap
      // ada supaya pengguna melihat perasaannya, bukan kotak kosong.
      await _pump(tester, _recapWithSchedules());

      expect(find.text('Catatan Refleksi'), findsOneWidget);
      expect(find.text('Tenang & Bersyukur'), findsOneWidget);
    });

    testWidgets('kotak refleksi bergradasi horizontal, bukan blok berwarna', (
      tester,
    ) async {
      await _pump(tester, _recapWithSchedules());

      // Kotak dibedakan lewat gradasi, bukan latar hijau: warna solid akan
      // bersaing dengan chip status dan angka menit di atasnya.
      final gradient = tester
          .widgetList<Container>(find.byType(Container))
          .map((c) => c.decoration)
          .whereType<BoxDecoration>()
          .map((d) => d.gradient)
          .whereType<LinearGradient>()
          .firstWhere(
            (g) =>
                g.begin == Alignment.centerLeft &&
                g.end == Alignment.centerRight,
          );

      // Memudar ke kanan: berangkat dari `edgeSoft`, berakhir di permukaan
      // kartu sehingga sisi kanan menyatu.
      expect(gradient.colors, hasLength(2));
      expect(gradient.colors.last.a, 1.0);
      expect(find.text('Catatan Refleksi'), findsOneWidget);
    });
  });
}
