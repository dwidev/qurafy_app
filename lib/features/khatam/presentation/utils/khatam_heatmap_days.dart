import '../../../../core/widgets/qf_consistency_heatmap.dart';
import '../../domain/entities/khatam_overview.dart';

/// Membangun sel kalender jejak tilawah dari `consistency` + tanggal haid.
///
/// Status server `haid` dihormati bila sudah dikirim backend; sebagai
/// fallback, tanggal haid yang hilang dari `consistency` (mis. jadwal di
/// rentang haid dihapus saat "Selesai haid") tetap ditambahkan sebagai
/// `QfHeatmapDayStatus.haid` selama masih dalam rentang plan.
List<QfHeatmapDay> buildKhatamHeatmapDays({
  required List<KhatamConsistencyDay> consistency,
  required Set<String> completedDateKeys,
  required Set<String> haidDateKeys,
  required DateTime rangeStart,
  required DateTime rangeEnd,
  required int totalDays,
  required int daysDone,
  required DateTime today,
}) {
  final todayKey = _dateKey(today);

  if (consistency.isEmpty) {
    return List.generate(
      totalDays,
      (i) => QfHeatmapDay(
        status: i < daysDone
            ? QfHeatmapDayStatus.completed
            : QfHeatmapDayStatus.upcoming,
        isToday: i == daysDone,
        dayNumber: i + 1,
      ),
    );
  }

  final days = <String, QfHeatmapDay>{};
  final orderedDates = <String>[];

  for (var i = 0; i < consistency.length; i++) {
    final c = consistency[i];
    QfHeatmapDayStatus status;
    if (completedDateKeys.contains(c.date)) {
      status = QfHeatmapDayStatus.completed;
    } else if (haidDateKeys.contains(c.date)) {
      status = QfHeatmapDayStatus.haid;
    } else {
      switch (c.status) {
        case 'completed':
          status = QfHeatmapDayStatus.completed;
        case 'missed':
          status = QfHeatmapDayStatus.missed;
        case 'paused':
          status = QfHeatmapDayStatus.paused;
        case 'haid':
          status = QfHeatmapDayStatus.haid;
        default:
          status = QfHeatmapDayStatus.upcoming;
      }
    }

    if (!days.containsKey(c.date)) orderedDates.add(c.date);
    days[c.date] = QfHeatmapDay(
      status: status,
      isToday: c.date == todayKey,
      date: DateTime.tryParse(c.date),
      dayNumber: i + 1,
    );
  }

  // Fallback: tanggal haid dalam rentang plan yang tidak dikirim di
  // `consistency` (karena jadwalnya sudah dihapus backend) tetap tampil.
  for (final key in haidDateKeys) {
    final date = DateTime.tryParse(key);
    if (date == null || days.containsKey(key)) continue;
    if (date.isBefore(_dateOnly(rangeStart)) ||
        date.isAfter(_dateOnly(rangeEnd))) {
      continue;
    }
    orderedDates.add(key);
    days[key] = QfHeatmapDay(
      status: QfHeatmapDayStatus.haid,
      isToday: key == todayKey,
      date: date,
    );
  }

  orderedDates.sort();
  return [for (var i = 0; i < orderedDates.length; i++) days[orderedDates[i]]!];
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String _dateKey(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';
