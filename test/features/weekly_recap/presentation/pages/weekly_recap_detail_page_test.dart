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
}
