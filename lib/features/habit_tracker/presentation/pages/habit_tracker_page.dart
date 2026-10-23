import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/habit.dart';
import '../widgets/habit_check_tile.dart';
import '../widgets/habit_progress_header.dart';
import '../widgets/prayer_checklist.dart';
import 'create_habit_page.dart';

/// Habit Tracker: layar untuk mencentang kebiasaan harian (sholat, ibadah, dan
/// kebiasaan pribadi) dengan desain modern, tenang, dan terstruktur.
class HabitTrackerPage extends StatefulWidget {
  const HabitTrackerPage({super.key});

  @override
  State<HabitTrackerPage> createState() => _HabitTrackerPageState();
}

class _HabitTrackerPageState extends State<HabitTrackerPage> {
  /// [emptyState] `true` = semua penanda selesai/riwayat dikosongkan.
  ///
  /// Dipakai saat pengujian tampilan: halaman dibuka dalam keadaan bersih
  /// (belum ada yang dicentang, belum ada strip riwayat) sehingga tiap
  /// interaksi bisa diuji dari nol. Set ke `false` untuk melihat data contoh.
  static const bool emptyState = true;

  /// Data contoh. Nilai riwayat di dalamnya tetap boleh ada; saat
  /// [emptyState] `true` semuanya dibersihkan oleh [_habits].
  static const List<Habit> _seedHabits = [
    Habit(
      id: 'subuh',
      title: 'Sholat Subuh',
      iconKey: 'sunrise',
      category: HabitCategory.prayer,
      isPrayer: true,
      scheduleLabel: '04:30',
    ),
    Habit(
      id: 'dzuhur',
      title: 'Sholat Dzuhur',
      iconKey: 'sun',
      category: HabitCategory.prayer,
      isPrayer: true,
      scheduleLabel: '12:00',
    ),
    Habit(
      id: 'ashar',
      title: 'Sholat Ashar',
      iconKey: 'cloudSun',
      category: HabitCategory.prayer,
      isPrayer: true,
      scheduleLabel: '15:15',
    ),
    Habit(
      id: 'maghrib',
      title: 'Sholat Maghrib',
      iconKey: 'sunset',
      category: HabitCategory.prayer,
      isPrayer: true,
      scheduleLabel: '17:45',
    ),
    Habit(
      id: 'isya',
      title: 'Sholat Isya',
      iconKey: 'moon',
      category: HabitCategory.prayer,
      isPrayer: true,
      scheduleLabel: '19:00',
    ),
    Habit(
      id: 'tilawah',
      title: 'Tilawah Al-Qur\'an',
      iconKey: 'bookOpen',
      category: HabitCategory.quran,
      mode: HabitMode.increment,
      scheduleLabel: 'Setelah Subuh',
      target: 5,
      targetUnit: 'halaman',
      isPinned: true,
    ),
    Habit(
      id: 'dzikir',
      title: 'Dzikir pagi & petang',
      iconKey: 'heart',
      category: HabitCategory.ibadah,
      scheduleLabel: 'Pagi & petang',
    ),
    Habit(
      id: 'olahraga',
      title: 'Olahraga 30 menit',
      iconKey: 'activity',
      category: HabitCategory.selfCare,
      mode: HabitMode.increment,
      scheduleLabel: 'Sore',
      target: 30,
      targetUnit: 'menit',
    ),
  ];

  /// Daftar habit aktif. Saat [emptyState] `true`, setiap habit dijamin tanpa
  /// riwayat: `completedDates` dan `progressPerDay` dikosongkan, sehingga
  /// halaman benar-benar dibuka dalam kondisi nol.
  late final List<Habit> _habits = [
    for (final habit in _seedHabits)
      emptyState
          ? habit.copyWith(completedDates: const {}, progressPerDay: const {})
          : habit,
  ];

  DateTime get _today => DateTime.now();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    final prayers = _habits.where((h) => h.isPrayer).toList();
    // Habit prioritas (pin) diurutkan di atas, sisanya mengikuti urutan input.
    final others = _habits.where((h) => !h.isPrayer).toList()
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        return 0;
      });

    final othersDone = others.where((h) => h.isDoneOn(_today)).length;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Habit Tracker',
              style: typo.heading.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.ink,
                fontSize: 19.0,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              'Konsistensi amalan & kebiasaan harian',
              style: typo.caption.copyWith(color: colors.muted, fontSize: 12.0),
            ),
          ],
        ),
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        actions: [
          IconButton(
            tooltip: 'Tambah kebiasaan',
            icon: Icon(LucideIcons.plus, color: colors.ink, size: 20.0),
            onPressed: _openCreate,
          ),
          const SizedBox(width: 4.0),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space4,
            QurafySpacing.space2,
            QurafySpacing.space4,
            QurafySpacing.space8,
          ),
          children: [
            // 1. Fokal point tunggal: Kartu gelap QfPlanSurface
            HabitProgressHeader(habits: _habits, date: _today),
            const SizedBox(height: QurafySpacing.space6),

            // 2. Section Sholat Fardhu
            PrayerChecklist(prayers: prayers, date: _today, onToggle: _toggle),
            const SizedBox(height: QurafySpacing.space6),

            // 3. Section Kebiasaan Harian
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Amalan & kebiasaan',
                  style: typo.heading.copyWith(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                    letterSpacing: -0.1,
                  ),
                ),
                Text(
                  '$othersDone dari ${others.length} selesai',
                  style: typo.caption.copyWith(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w500,
                    color: colors.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: QurafySpacing.space2),

            // Grouped Card: Semua habit berada dalam satu kartu terpadu.
            // Shadow dipasang di luar `ClipRRect` agar tidak ikut terpotong —
            // resepnya sama dengan kartu lain di app (blur 10, offset 0/2).
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.05),
                    blurRadius: 10.0,
                    offset: const Offset(0, 2),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.02),
                    blurRadius: 2.0,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(18.0),
                    border: Border.all(color: colors.edgeSoft, width: 1.0),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < others.length; i++) ...[
                        if (i > 0)
                          Divider(
                            height: 1.0,
                            thickness: 1.0,
                            indent: 48.0,
                            endIndent: 16.0,
                            color: colors.edgeSoft,
                          ),
                        HabitCheckTile(
                          habit: others[i],
                          date: _today,
                          onToggle: _toggle,
                          onIncrement: _increment,
                          onDecrement: _decrement,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: QurafySpacing.space3),

            // 4. Tombol Tambah Kebiasaan
            _AddHabitButton(onTap: _openCreate),
          ],
        ),
      ),
    );
  }

  void _toggle(Habit habit) {
    setState(() {
      final done = habit.isDoneOn(_today);
      final updated = Set<String>.from(habit.completedDates);
      final key = _dateKey(_today);
      if (done) {
        updated.remove(key);
      } else {
        updated.add(key);
      }
      final idx = _habits.indexWhere((h) => h.id == habit.id);
      if (idx != -1) _habits[idx] = habit.copyWith(completedDates: updated);
    });
  }

  void _increment(Habit habit) {
    setState(() {
      final updated = Map<String, int>.from(habit.progressPerDay);
      final key = _dateKey(_today);
      updated[key] = (updated[key] ?? 0) + 1;
      final idx = _habits.indexWhere((h) => h.id == habit.id);
      if (idx != -1) _habits[idx] = habit.copyWith(progressPerDay: updated);
    });
  }

  void _decrement(Habit habit) {
    setState(() {
      final updated = Map<String, int>.from(habit.progressPerDay);
      final key = _dateKey(_today);
      final current = updated[key] ?? 0;
      if (current <= 1) {
        updated.remove(key);
      } else {
        updated[key] = current - 1;
      }
      final idx = _habits.indexWhere((h) => h.id == habit.id);
      if (idx != -1) _habits[idx] = habit.copyWith(progressPerDay: updated);
    });
  }

  Future<void> _openCreate() async {
    final habit = await Navigator.of(
      context,
    ).push<Habit>(MaterialPageRoute(builder: (_) => const CreateHabitPage()));
    if (habit != null) {
      setState(() => _habits.add(habit));
    }
  }

  String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

/// Tombol menambah kebiasaan baru yang tenang dan menyatu dengan ritme halaman.
class _AddHabitButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AddHabitButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18.0),
        child: Ink(
          padding: const EdgeInsets.symmetric(vertical: 14.0),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(18.0),
            border: Border.all(color: colors.edgeSoft, width: 1.0),
            boxShadow: [
              // Resep shadow yang sama dengan kartu daftar kebiasaan.
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.05),
                blurRadius: 10.0,
                offset: const Offset(0, 2),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.02),
                blurRadius: 2.0,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.plus, color: colors.body, size: 15.0),
              const SizedBox(width: 6.0),
              Text(
                'Tambah kebiasaan',
                style: typo.body.copyWith(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                  color: colors.body,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
