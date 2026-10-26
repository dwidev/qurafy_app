import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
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

WeeklyRecap _recapWithMinutes(List<int> minutes) {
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
        'duration': {
          'seconds': minutes[i] * 60,
          'minutes': minutes[i],
          'hours': (minutes[i] / 60 * 10).round() / 10,
        },
        'pagesRead': 3,
        'isTargetMet': minutes[i] > 0,
      };
    }),
  });
}

/// Rekap dengan segmen **personal dan grup terpisah** per hari.
///
/// `personal[i]` & `group[i]` adalah menit; bentuk payload mengikuti §8.3
/// (termasuk `totalPersonalReading` / `totalGroupReading` sepekan).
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
      final hasGroup = group[i] > 0;
      return {
        'date': '2026-09-${28 + i}',
        'dayName': ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][i],
        'status': (personal[i] + group[i]) == 0 ? 'missed' : 'completed',
        'duration': dur(personal[i]),
        if (hasGroup) 'groupDuration': dur(group[i]),
        'pagesRead': personal[i] > 0 ? 3 : 0,
        if (hasGroup) 'groupPagesRead': 2,
        'isTargetMet': personal[i] > 0,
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
      theme: QurafyTheme.light,
      home: const WeeklyRecapDetailPage(weekStart: '2026-09-28'),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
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
