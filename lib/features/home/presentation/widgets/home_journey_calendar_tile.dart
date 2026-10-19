import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../journey/presentation/widgets/journey_dummy_data.dart';
import '../../../prayer_time/presentation/bloc/prayer_time_bloc.dart';
import '../../../prayer_time/presentation/bloc/prayer_time_state.dart';
import 'home_card.dart';
import 'prayer_time_model.dart';

/// Pintasan Kalender Journey di dashboard Home.
///
/// Alih-alih baris teks + chevron, kartu ini memakai bentuk asli dari fiturnya:
/// **pekan berjalan**. Tujuh kolom Sen–Min, tiap kolom membawa jejak jadwal hari
/// itu (selesai / terlewat / jeda), dan hari ini ditandai pil `accentSoft`.
/// Satu baris di bawahnya merangkum apa yang jatuh pada hari terpilih, jadi
/// angka dan status yang biasanya perlu dibuka dulu sudah terbaca dari Home.
///
/// Dua hal yang sengaja tidak dilakukan: tidak memakai gradasi (aturan
/// "satu massa gelap per layar" sudah dipakai kartu Khatam) dan tidak
/// menduplikasi grid kalender penuh — cukup satu pekan, selebihnya ada di
/// halaman `/journey/calendar`.
class HomeJourneyCalendarTile extends StatefulWidget {
  final VoidCallback? onTap;

  const HomeJourneyCalendarTile({super.key, this.onTap});

  @override
  State<HomeJourneyCalendarTile> createState() =>
      _HomeJourneyCalendarTileState();
}

class _HomeJourneyCalendarTileState extends State<HomeJourneyCalendarTile> {
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = _dateOnly(DateTime.now());
  }

  @override
  void didUpdateWidget(covariant HomeJourneyCalendarTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Kartu bisa bertahan melewati tengah malam saat app ditinggal di
    // background. Bila tanggal berganti, tarik ulang ke hari ini.
    final today = _dateOnly(DateTime.now());
    if (!_isSameDay(_selectedDate, today) && !_isSameDay(_today, today)) {
      _selectedDate = today;
    }
  }

  DateTime get _today => _dateOnly(DateTime.now());

  void _selectDay(DateTime date) {
    if (_isSameDay(date, _selectedDate)) return;
    setState(() => _selectedDate = date);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final today = _today;
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final weekDays = List.generate(7, (i) => weekStart.add(Duration(days: i)));
    final todaySchedules = JourneyDummyData.schedulesFor(today.day);
    final selectedSchedules = _isSameDay(_selectedDate, today)
        ? todaySchedules
        : JourneyDummyData.schedulesFor(_selectedDate.day);

    return HomeCard(
      onTap: widget.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kalender Journey',
                      style: typography.body.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                        fontSize: 13.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1.0),
                    Text(
                      _weekLabel(weekStart),
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              _PrayerNote(activePrayer: _activePrayer(context)),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),

          // Pekan berjalan: satu kolom per hari.
          Row(
            children: [
              for (final date in weekDays)
                Expanded(
                  child: _HomeJourneyDayCell(
                    date: date,
                    isSelected: _isSameDay(date, _selectedDate),
                    isToday: _isSameDay(date, today),
                    status: _statusFor(date, today),
                    hasSchedules: JourneyDummyData.schedulesFor(date.day)
                        .isNotEmpty,
                    onTap: () => _selectDay(date),
                  ),
                ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),

          // Ringkasan hari terpilih — meniru nada kalimat agenda harian,
          // bukan daftar kartu di dalam kartu.
          _DaySummaryLine(
            isToday: _isSameDay(_selectedDate, today),
            schedules: selectedSchedules,
          ),
        ],
      ),
    );
  }

  /// Waktu sholat berikutnya, bila data sudah tersedia.
  ///
  /// Kartu tetap utuh saat `PrayerTimeBloc` belum loaded: baris ini yang
  /// disembunyikan, bukan seluruh kartu.
  ({PrayerType type, String time})? _activePrayer(BuildContext context) {
    final state = context.watch<PrayerTimeBloc>().state;
    if (state is! PrayerTimeLoaded) return null;
    final type = state.activePrayer;
    return (type: type, time: state.schedule.getFormattedTime(type));
  }

  /// Menyamakan status sel dengan grid kalender Journey: selesai, terlewat,
  /// jeda, atau belum tiba. Hari ini tidak diberi status — ia pembanding.
  ///
  /// Sementara seluruh sumber data masih dummy, `JourneyDummyData` yang
  /// menentukan. Saat Tahap 5 roadmap berjalan, pemetaan ini pindah ke sana.
  static JourneyDayState _statusFor(DateTime date, DateTime today) {
    if (_isSameDay(date, today)) return JourneyDayState.today;
    if (date.isAfter(today)) return JourneyDayState.upcoming;
    if (JourneyDummyData.isPausedDay(date.day)) return JourneyDayState.paused;
    if (JourneyDummyData.isCompletedDay(date.day)) {
      return JourneyDayState.completed;
    }
    return JourneyDayState.missed;
  }
}

/// Status satu hari pada pekan berjalan. Nama lokal supaya kartu Home tidak
/// perlu mengimpor enum kalender Analytics.
enum JourneyDayState { completed, missed, upcoming, today, paused }

class _HomeJourneyDayCell extends StatelessWidget {
  final DateTime date;
  final bool isSelected;
  final bool isToday;
  final JourneyDayState status;
  final bool hasSchedules;
  final VoidCallback onTap;

  const _HomeJourneyDayCell({
    required this.date,
    required this.isSelected,
    required this.isToday,
    required this.status,
    required this.hasSchedules,
    required this.onTap,
  });

  static const List<String> _dayInitials = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final isFilled = isToday || isSelected;
    final numberColor = isFilled
        ? colors.accentDeep
        : (status == JourneyDayState.upcoming ? colors.faint : colors.ink);
    final initialColor = isFilled
        ? colors.accentDeep
        : (status == JourneyDayState.upcoming ? colors.faint : colors.muted);

    return Semantics(
      selected: isSelected,
      button: true,
      label: _semanticLabel(date),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        child: Padding(
          // Ruang ketuk vertikal: 18 (label) + 4 + 30 (tanggal) + 4 + 5 (titik)
          // = 61dp, di atas ambang 44dp yang nyaman untuk jempol.
          padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _dayInitials[date.weekday - 1],
                style: typography.caption.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: initialColor,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: QurafySpacing.space1),
              Container(
                height: 30.0,
                width: 30.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isFilled ? colors.accentSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: Text(
                  '${date.day}',
                  style: typography.body.copyWith(
                    fontSize: 13.5,
                    fontWeight: isFilled ? FontWeight.w700 : FontWeight.w500,
                    color: numberColor,
                    height: 1.0,
                  ),
                ),
              ),
              const SizedBox(height: QurafySpacing.space1),
              SizedBox(
                height: 5.0,
                child: _buildMarker(colors, isHighlighted: isFilled),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Penanda di bawah angka. Bentuknya berbeda per status, bukan hanya
  /// warnanya — supaya tetap terbaca tanpa membedakan hijau dan abu.
  Widget _buildMarker(QurafyColors colors, {required bool isHighlighted}) {
    switch (status) {
      case JourneyDayState.completed:
        return Container(
          width: 16.0,
          height: 3.0,
          decoration: BoxDecoration(
            color: colors.accent,
            borderRadius: BorderRadius.circular(2.0),
          ),
        );
      case JourneyDayState.missed:
        return Container(
          width: 16.0,
          height: 3.0,
          decoration: BoxDecoration(
            color: colors.faint,
            borderRadius: BorderRadius.circular(2.0),
          ),
        );
      case JourneyDayState.paused:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _dot(colors.edge),
            const SizedBox(width: 2.0),
            _dot(colors.edge),
          ],
        );
      case JourneyDayState.today:
      case JourneyDayState.upcoming:
        if (!hasSchedules) return const SizedBox.shrink();
        return _dot(isHighlighted ? colors.accent : colors.faint);
    }
  }

  static Widget _dot(Color color) {
    return Container(
      width: 4.0,
      height: 4.0,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  static String _semanticLabel(DateTime date) {
    const dayNames = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const monthNames = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${dayNames[date.weekday - 1]}, ${date.day} ${monthNames[date.month - 1]}';
  }
}

/// Satu baris ringkasan untuk hari yang sedang dipilih.
class _DaySummaryLine extends StatelessWidget {
  final bool isToday;
  final List<JourneyDayScheduleItem> schedules;

  const _DaySummaryLine({required this.isToday, required this.schedules});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (schedules.isEmpty) {
      return Row(
        children: [
          Icon(LucideIcons.minus, size: 13.0, color: colors.faint),
          const SizedBox(width: 6.0),
          Expanded(
            child: Text(
              isToday ? 'Tidak ada jadwal hari ini' : 'Tidak ada jadwal',
              style: typography.caption.copyWith(
                fontSize: 11.5,
                color: colors.muted,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }

    final first = schedules.first;
    final rest = schedules.length - 1;
    final isDone = schedules.every((s) => s.isCompleted);
    final markerColor = isDone ? colors.accent : colors.ink;

    return Row(
      children: [
        Icon(_iconFor(first.type), size: 13.0, color: markerColor),
        const SizedBox(width: 6.0),
        Expanded(
          child: Text(
            _summaryText(first, rest),
            style: typography.caption.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: isDone ? colors.accentDeep : colors.body,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: QurafySpacing.space1),
        Icon(LucideIcons.chevronRight, size: 14.0, color: colors.faint),
      ],
    );
  }

  static String _summaryText(JourneyDayScheduleItem first, int rest) {
    final base = first.type == JourneyScheduleType.personal
        ? 'Bacaan hal. ${first.label.replaceAll('Hal. ', '')}'
        : first.label;
    if (rest == 0) return base;
    return '$base · +$rest lain';
  }

  static IconData _iconFor(JourneyScheduleType type) {
    switch (type) {
      case JourneyScheduleType.personal:
        return LucideIcons.bookOpen;
      case JourneyScheduleType.group:
        return LucideIcons.users;
      case JourneyScheduleType.habit:
        return LucideIcons.repeat;
    }
  }
}

/// Waktu sholat berikutnya, sebagai konteks tenang di kanan header kartu.
class _PrayerNote extends StatelessWidget {
  final ({PrayerType type, String time})? activePrayer;

  const _PrayerNote({required this.activePrayer});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final data = activePrayer;
    if (data == null) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          prayerDisplayData[data.type]!.icon,
          size: 13.0,
          color: colors.faint,
        ),
        const SizedBox(width: 4.0),
        Text(
          PrayerSchedule.getPrayerName(data.type),
          style: typography.caption.copyWith(
            fontSize: 11.0,
            color: colors.muted,
          ),
        ),
        const SizedBox(width: 4.0),
        Text(
          data.time,
          style: typography.caption.copyWith(
            fontSize: 11.0,
            fontWeight: FontWeight.w600,
            color: colors.body,
          ),
        ),
      ],
    );
  }
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _weekLabel(DateTime weekStart) {
  const monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agt',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final weekEnd = weekStart.add(const Duration(days: 6));
  if (weekStart.month == weekEnd.month) {
    return '${weekStart.day}–${weekEnd.day} ${monthNames[weekEnd.month - 1]}';
  }
  return '${weekStart.day} ${monthNames[weekStart.month - 1]} – '
      '${weekEnd.day} ${monthNames[weekEnd.month - 1]}';
}
