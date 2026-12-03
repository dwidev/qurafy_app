import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/failure_copy.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/qf_habit_check_dot.dart';
import '../../../journey/domain/entities/calendar_month.dart';
import '../bloc/home_bloc.dart';

/// Satu kebiasaan ringkas untuk ditampilkan di kartu dashboard.
class DashboardHabitItem {
  final String title;

  /// Kunci ikon Lucide (tanpa prefiks). Lihat `HabitIcon` di core design system.
  final IconData icon;
  final bool done;

  /// Teks pendek di bawah judul, mis. `3 dari 5 halaman`.
  final String meta;

  /// Terisi hanya untuk sholat fardhu; dipakai quick action untuk menulis
  /// status ke server.
  final String? prayerKey;

  /// ID habit tersimpan (null untuk sholat). Dipakai quick action menulis
  /// entry §12.4.
  final String? habitId;

  /// Progres hari ini untuk habit increment.
  final int progress;

  const DashboardHabitItem({
    required this.title,
    required this.icon,
    required this.done,
    this.meta = '',
    this.prayerKey,
    this.habitId,
    this.progress = 0,
    this.isIncrement = false,
    this.target,
  });

  /// `true` bila habit dihitung per satuan, bukan ceklis biner.
  final bool isIncrement;
  final int? target;

  /// Nilai absolut yang dikirim saat item dicentang/dibatalkan dari quick
  /// action. Increment memakai target penuh agar langsung dianggap selesai.
  int get toggleValue => done ? 0 : (isIncrement ? (target ?? 1) : 1);

  DashboardHabitItem copyWith({
    String? title,
    IconData? icon,
    bool? done,
    String? meta,
  }) {
    return DashboardHabitItem(
      title: title ?? this.title,
      icon: icon ?? this.icon,
      done: done ?? this.done,
      meta: meta ?? this.meta,
      prayerKey: prayerKey,
      habitId: habitId,
      progress: progress,
      isIncrement: isIncrement,
      target: target,
    );
  }
}

/// Dua pintasan persegi bersebelahan di dashboard: **Jadwal** dan **Habit**.
///
/// Bentuknya mengikuti kartu sholat fardhu di Habit Tracker — ikon di kepala,
/// judul kecil, satu nilai tebal, garis status di kaki — supaya cara bacanya
/// sama di seluruh aplikasi.
///
/// - Kartu **Jadwal** memuat grid tanggal bulan berjalan; hari ini ditandai
///   satu bulatan tinta, hari lain titik netral. Tekan lama membuka intip
///   kalender.
/// - Kartu **Habit** murni menampilkan keadaan hari ini. Ketuk untuk membuka
///   Habit Tracker; tidak ada centang atau aksi tulis dari sini.
class DashboardShortcutCards extends StatefulWidget {
  final DateTime date;

  /// Kebiasaan hari ini. Kosong → kartu menampilkan ajakan menambah habit.
  final List<DashboardHabitItem> habits;

  /// Total seluruh habit (bukan hanya preview 5 baris) untuk persentase kartu.
  /// Null = pakai panjang [habits] (dipakai test/preview).
  final int? totalHabits;

  /// Jumlah habit selesai hari ini dari seluruh data.
  final int? doneHabits;

  final VoidCallback onCalendarTap;
  final VoidCallback onHabitTap;

  /// Dipanggil saat sholat dicentang dari quick action. Null = tidak bisa
  /// menulis (mis. di test), centang tetap lokal.
  final ValueChanged<DashboardHabitItem>? onPrayerToggle;

  /// Dipanggil saat habit non-sholat dicentang dari quick action.
  final void Function(DashboardHabitItem item, bool nextDone)? onHabitToggle;

  const DashboardShortcutCards({
    super.key,
    required this.date,
    this.habits = const [],
    this.totalHabits,
    this.doneHabits,
    required this.onCalendarTap,
    required this.onHabitTap,
    this.onPrayerToggle,
    this.onHabitToggle,
  });

  @override
  State<DashboardShortcutCards> createState() => _DashboardShortcutCardsState();
}

class _DashboardShortcutCardsState extends State<DashboardShortcutCards> {
  late List<DashboardHabitItem> _habits = List.of(widget.habits);
  final GlobalKey _habitCardKey = GlobalKey();
  final GlobalKey _calendarCardKey = GlobalKey();

  @override
  void didUpdateWidget(covariant DashboardShortcutCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.habits != widget.habits) {
      _habits = List.of(widget.habits);
    }
  }

  void _openCalendarQuickAction() {
    final renderBox =
        _calendarCardKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;
    final initialRect = Rect.fromLTWH(
      offset.dx,
      offset.dy,
      size.width,
      size.height,
    );

    HapticFeedback.mediumImpact();

    Navigator.of(context, rootNavigator: true).push<void>(
      _CalendarCardExpansionRoute(
        initialRect: initialRect,
        date: widget.date,
        onOpenCalendar: widget.onCalendarTap,
        onOpenPersonalPlan: () => context.go(AppRouter.planPath),
        onOpenGroup: () => context.go(AppRouter.khatamGroupListPath),
        homeBloc: context.read<HomeBloc>(),
      ),
    );
  }

  void _openHabitQuickAction() {
    if (_habits.isEmpty) return;

    final renderBox =
        _habitCardKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;
    final initialRect = Rect.fromLTWH(
      offset.dx,
      offset.dy,
      size.width,
      size.height,
    );

    HapticFeedback.mediumImpact();

    Navigator.of(context, rootNavigator: true).push<void>(
      _HabitCardExpansionRoute(
        initialRect: initialRect,
        habits: _habits,
        onHabitsChanged: (updated) =>
            setState(() => _habits = List.of(updated)),
        onOpenHabitTracker: widget.onHabitTap,
        onPrayerToggle: widget.onPrayerToggle,
        onHabitToggle: widget.onHabitToggle,
        totalCount: widget.totalHabits,
        doneCount: widget.doneHabits,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = QurafySpacing.space3;

    final cardHeight = _MonthGrid.cardHeight(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _ShortcutCard(
            key: _calendarCardKey,
            onTap: widget.onCalendarTap,
            onLongPress: _openCalendarQuickAction,
            height: cardHeight,
            child: _CalendarCardContent(date: widget.date),
          ),
        ),
        const SizedBox(width: gap),
        Expanded(
          child: _ShortcutCard(
            key: _habitCardKey,
            onTap: widget.onHabitTap,
            onLongPress: _habits.isNotEmpty ? _openHabitQuickAction : null,
            height: cardHeight,
            child: _HabitCardContent(
              habits: _habits,
              totalCount: widget.totalHabits,
              doneCount: widget.doneHabits,
              onSeeAll: widget.onHabitTap,
            ),
          ),
        ),
      ],
    );
  }
}

/// Kerangka kartu: kepala (ikon + panah), isi, dan garis status di kaki.
class _ShortcutCard extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final double height;

  const _ShortcutCard({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    required this.height,
  });

  @override
  State<_ShortcutCard> createState() => _ShortcutCardState();
}

class _ShortcutCardState extends State<_ShortcutCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;

    return AnimatedScale(
      scale: _isPressed ? 0.96 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          borderRadius: BorderRadius.circular(16.0),
          child: Container(
            height: widget.height,
            padding: const EdgeInsets.fromLTRB(12.0, 12.0, 12.0, 11.0),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: colors.edgeSoft, width: 1.0),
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
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu Jadwal
// ---------------------------------------------------------------------------

class _CalendarCardContent extends StatelessWidget {
  final DateTime date;

  const _CalendarCardContent({required this.date});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final daysInMonth = DateTime(date.year, date.month + 1, 0).day;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _CardHeader(icon: LucideIcons.calendarDays),
        const SizedBox(height: 10.0),

        // Judul dan bulan berbagi satu baris: label kecil di kiri, nama bulan
        // tebal di kanan — menghemat tinggi kartu.
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              context.l10n.homeCardScheduleTitle,
              style: typo.caption.copyWith(
                fontSize: 11.0,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
                color: colors.muted,
              ),
              maxLines: 1,
            ),
            const SizedBox(width: 6.0),
            Flexible(
              child: Text(
                DateFormat.MMMM(Localizations.localeOf(context).toString())
                    .format(date),
                style: typo.body.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  color: colors.ink,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8.0),

        // Grid tanggal 7 kolom mulai Minggu. `firstWeekdayIndex` memakai
        // `weekday % 7` agar Minggu = 0.
        _MonthGrid(
          daysInMonth: daysInMonth,
          today: date.day,
          firstWeekdayIndex: DateTime(date.year, date.month, 1).weekday % 7,
        ),
      ],
    );
  }
}

/// Grid tanggal **tepat 7 kolom**, dimulai dari Minggu.
///
/// Tiap baris dibangun dengan `Row` + `Expanded`, bukan lebar sel manual:
/// lebar sel dihitung dari constraints baris itu sendiri sehingga selalu genap
/// 7 kolom — tidak pernah meluber dan tidak pernah patah jadi 6 kolom.
class _MonthGrid extends StatelessWidget {
  final int daysInMonth;
  final int today;

  /// Indeks hari pertama bulan, 0 = Minggu (dari `weekday % 7`).
  final int firstWeekdayIndex;

  const _MonthGrid({
    required this.daysInMonth,
    required this.today,
    required this.firstWeekdayIndex,
  });

  static const double _gap = 2.0;
  static const int _columns = 7;

  /// Tinggi tiap sel tanggal. Cukup untuk angka 8.5px dengan bulatan hari ini.
  static const double _cellHeight = 16.0;

  /// Jarak antara kepala hari dan baris tanggal pertama.
  static const double _headerGap = 3.0;

  /// Tinggi sel kepala hari (huruf kecil).
  static const double _headerHeight = 12.0;

  /// Tinggi petak tanggal maksimum: 6 baris — angka terbesar yang mungkin
  /// dibutuhkan satu bulan (31 hari yang mulai Sabtu).
  static const int _maxRows = 6;

  /// Tinggi kartu acuan (kalender & Habit), dihitung dari tinggi dasar di atas
  /// lalu ditambah proporsi untuk teks yang diperbesar pengguna.
  ///
  /// Dipatok eksplisit alih-alih memakai `IntrinsicHeight`: tinggi intrinsik
  /// memberi constraints tak terbatas ke isi, sehingga `Spacer` di kartu Habit
  /// tidak bisa dipakai untuk mendorong kaki ke dasar kartu.
  static double cardHeight(BuildContext context) {
    // Bagian tinggi yang ikut membesar bersama skala teks: kepala kartu,
    // baris judul, dan kepala hari pada grid tanggal.
    const textDriven = 22.0 + 19.0 + _headerHeight + _headerGap;
    // Bagian yang tetap (petak tanggal berukuran tetap + padding).
    const fixedPart =
        12.0 +
        8.0 +
        _maxRows * _cellHeight +
        (_maxRows - 1) * _gap +
        11.0 +
        8.0;

    final scale = MediaQuery.textScalerOf(context).scale(1.0);
    return fixedPart + textDriven * scale;
  }

  /// Inisial hari terlokalisasi, urut Minggu → Sabtu.
  List<String> _dayInitials(BuildContext context) {
    final l10n = context.l10n;
    return [
      l10n.coreWeekdayInitialSun,
      l10n.coreWeekdayInitialMon,
      l10n.coreWeekdayInitialTue,
      l10n.coreWeekdayInitialWed,
      l10n.coreWeekdayInitialThu,
      l10n.coreWeekdayInitialFri,
      l10n.coreWeekdayInitialSat,
    ];
  }

  @override
  Widget build(BuildContext context) {
    // Sel kosong di depan supaya tanggal 1 jatuh di kolom hari yang benar.
    final slots = <int?>[
      for (var i = 0; i < firstWeekdayIndex; i++) null,
      for (var day = 1; day <= daysInMonth; day++) day,
    ];
    // Bulatkan ke atas agar baris terakhir tetap utuh 7 kolom.
    final rowCount = (slots.length / _columns).ceil();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _GridRow(
          cellHeight: 12.0,
          children: [
            for (var i = 0; i < _columns; i++)
              _DayInitial(label: _dayInitials(context)[i]),
          ],
        ),
        const SizedBox(height: 3.0),
        for (var row = 0; row < rowCount; row++) ...[
          if (row > 0) const SizedBox(height: _gap),
          _GridRow(
            cellHeight: _cellHeight,
            children: [
              for (var col = 0; col < _columns; col++)
                _daySlot(
                  row * _columns + col < slots.length
                      ? slots[row * _columns + col]
                      : null,
                ),
            ],
          ),
        ],
      ],
    );
  }

  /// Satu sel: tanggal, atau ruang kosong bila di luar rentang.
  Widget _daySlot(int? day) {
    if (day == null) return const SizedBox.shrink();
    return _DayCell(day: day, isToday: day == today);
  }
}

/// Satu baris grid berisi tepat 7 sel bersebelahan dengan jarak seragam.
///
/// Lebar tiap sel dibagi rata lewat `Expanded`, jadi baris tidak mungkin patah
/// menjadi 6 kolom walau lebar kartu bukan kelipatan bulat.
class _GridRow extends StatelessWidget {
  final List<Widget> children;

  /// Tinggi sel. Dipatok eksplisit (bukan `AspectRatio`) karena baris ini hidup
  /// di dalam `IntrinsicHeight`, yang tidak bisa mengukur rasio aspek.
  final double cellHeight;

  const _GridRow({required this.children, required this.cellHeight});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: _MonthGrid._gap),
          Expanded(
            child: SizedBox(height: cellHeight, child: children[i]),
          ),
        ],
      ],
    );
  }
}

/// Inisial hari di kepala grid tanggal.
class _DayInitial extends StatelessWidget {
  final String label;

  const _DayInitial({required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Text(
      label,
      textAlign: TextAlign.center,
      style: typo.caption.copyWith(
        fontSize: 8.0,
        height: 1.0,
        fontWeight: FontWeight.w600,
        color: colors.faint,
      ),
    );
  }
}

/// Hijau aksen kartu pintasan — satu tempat untuk semua "sesuatu yang selesai".
///
/// Bulatan hari ini, isi bar progres, titik status kebiasaan, dan garis pada
/// gradient memakai pasangan hijau yang sama. Sebelumnya pasangan itu disalin
/// sebagai hex di empat tempat, jadi mengubah satu gradasi berarti berburu ke
/// seluruh berkas. Sekarang semuanya membaca [QurafyColors] lewat sini.
///
/// Dipilih dari token, bukan hex, karena tiap token sudah punya wujud berbeda
/// per mode (terang: `accent` → `accentDeep`; gelap: `accent` → `chart`).
abstract final class _CardTint {
  /// Gradient aksen standar kartu: `accent` (terang) → `accentDeep` (pekat).
  ///
  /// Di mode gelap arah kanalnya dibalik agar tetap terbaca terang-ke-pekat:
  /// `accent` → `chart`. Urutan itu bukan selera — memakai `accentDeep` sebagai
  /// stop akhir di gelap menghasilkan gradasi yang memudar ke atas, sehingga
  /// puncaknya menyatu dengan latar.
  static LinearGradient checkmarkGradient(
    BuildContext context, {
    Alignment begin = Alignment.centerLeft,
    Alignment end = Alignment.centerRight,
  }) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;
    return LinearGradient(
      begin: begin,
      end: end,
      colors: isDark
          ? [colors.accent, colors.chart]
          : [colors.accent, colors.accentDeep],
    );
  }
}

class _DayCell extends StatelessWidget {
  final int day;
  final bool isToday;

  const _DayCell({required this.day, required this.isToday});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Hari aktif memakai gradient hijau, senada dengan checkmark habit
        // yang selesai — bukan blok `ink` hitam. Warna diambil dari token
        // (bukan hex) supaya tetap benar saat mode gelap.
        gradient: isToday
            ? _CardTint.checkmarkGradient(context, begin: Alignment.topLeft)
            : null,
      ),
      child: Center(
        child: Text(
          '$day',
          style: typo.caption.copyWith(
            fontSize: 8.5,
            height: 1.0,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
            // Di mode gelap gradientnya hijau terang, jadi `onAccent` (hijau
            // hampir hitam) yang terbaca; di mode terang gradientnya hijau
            // pekat, jadi `onAccent` (putih) yang terbaca. `onAccent` memang
            // pasangan resmi `accent` di kedua mode — bukan putih yang
            // ditambal manual.
            color: isToday ? colors.onAccent : colors.muted,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu Habit
// ---------------------------------------------------------------------------

class _HabitCardContent extends StatelessWidget {
  final List<DashboardHabitItem> habits;
  final bool showsHabits;
  final int? totalCount;
  final int? doneCount;

  /// Membuka halaman Habit Tracker dari tautan "Lihat semua" di kaki kartu.
  final VoidCallback onSeeAll;

  const _HabitCardContent({
    required this.habits,
    this.showsHabits = true,
    this.totalCount,
    this.doneCount,
    required this.onSeeAll,
  });

  /// Jumlah baris kebiasaan yang ditampilkan. Kartu ini tingginya dikunci oleh
  /// kartu kalender di sebelahnya (`IntrinsicHeight`), jadi daftar **tidak**
  /// pernah dimunculkan semua — sisanya diringkas di kaki kartu sebagai
  /// "+N lainnya" agar kartu tidak memanjang ke bawah.
  static const int _slotCount = 5;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final total = totalCount ?? habits.length;
    final done = doneCount ?? habits.where((h) => h.done).length;
    final showsEmpty = habits.isEmpty || !showsHabits;
    // Dijaga dari pembagian nol (0/0 = NaN → `round()` melempar error).
    final percent = total == 0 ? 0 : ((done / total) * 100).round();
    final visible = habits.take(_slotCount).toList();
    final hidden = total - visible.length;

    // Saat kosong, kartu jadi satu komposisi terpusat penuh. Label "Habit"
    // sengaja tidak ditampilkan: judul di blok ajakan sudah menyebut "kebiasaan",
    // dan menghapus label membuat blok benar-benar berada di tengah kartu —
    // bukan hanya di tengah sisa ruang di bawah label. Header ikon dipertahankan
    // agar tetap sejajar dengan kartu Jadwal.
    if (showsEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.max,
        children: [
          _CardHeader(icon: LucideIcons.checkCheck),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _HabitEmptyState(
                key: const ValueKey('habit-empty'),
                onTap: onSeeAll,
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      // Kolom mengisi tinggi kartu (diberikan `_ShortcutCard`), jadi `Spacer`
      // di atas kaki mendorong tautan "Lihat semua" rata ke dasar kartu.
      mainAxisSize: MainAxisSize.max,
      children: [
        _CardHeader(icon: LucideIcons.checkCheck),
        Padding(
          padding: const EdgeInsets.only(top: 6.0),
          child: _HabitHeaderLabel(colors: colors, typo: typo),
        ),

        Text(
          context.l10n.homeHabitPercentToday(percent),
          style: typo.body.copyWith(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: colors.ink,
          ),
          maxLines: 1,
        ),
        const SizedBox(height: 7.0),
        _MiniProgress(progress: total == 0 ? 0 : done / total),
        const SizedBox(height: 7.0),

        // Daftar bisa bergulir di dalam sisa tinggi kartu: pada skala teks
        // sistem yang besar, lima baris tidak lagi memuat dan harus tetap
        // terbaca tanpa memotong kaki kartu.
        Flexible(
          child: SingleChildScrollView(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: Column(
                key: const ValueKey('habit-list'),
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < visible.length; i++) ...[
                    if (i > 0) const SizedBox(height: 5.0),
                    _HabitRow(habit: visible[i]),
                  ],
                ],
              ),
            ),
          ),
        ),
        _HabitCardFooter(hidden: hidden, onTap: onSeeAll),
      ],
    );
  }
}

/// Label kecil "Habit" di bawah header kartu, dipakai kedua kondisi.
class _HabitHeaderLabel extends StatelessWidget {
  final QurafyColors colors;
  final QurafyTypography typo;

  const _HabitHeaderLabel({required this.colors, required this.typo});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 1.0),
      child: Text(
        context.l10n.homeCardHabitTitle,
        style: typo.caption.copyWith(
          fontSize: 11.0,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.2,
          color: colors.muted,
        ),
        maxLines: 1,
      ),
    );
  }
}

/// Bar progres 3px di kartu Habit — hijau mengisi sepanjang capaian hari ini.
///
/// Perubahan capaian (mis. mencentang habit di quick action) mengisi bar dari
/// nilai sekarang ke nilai baru, bukan melompat. Nilai awal saat pertama
/// dibangun tetap `0`, jadi tidak ada lompatan balik saat rebuild.
class _MiniProgress extends StatelessWidget {
  final double progress;

  const _MiniProgress({required this.progress});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final clamped = progress.clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(2.0),
      child: SizedBox(
        height: 3.0,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: clamped),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: colors.edgeSoft),
                if (value > 0)
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: value,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: _CardTint.checkmarkGradient(context),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Kaki kartu Habit: tautan menuju halaman penuh, plus sisa kebiasaan.
class _HabitCardFooter extends StatelessWidget {
  final int hidden;
  final VoidCallback onTap;

  const _HabitCardFooter({required this.hidden, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.0),
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    hidden > 0
                        ? context.l10n.homeHabitMoreCount(hidden)
                        : context.l10n.homeHabitSeeAll,
                    style: typo.caption.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: colors.body,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 2.0),
                Icon(LucideIcons.chevronRight, size: 11.0, color: colors.faint),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Satu baris kebiasaan di kartu: titik status, ikon, judul.
class _HabitRow extends StatelessWidget {
  final DashboardHabitItem habit;

  const _HabitRow({required this.habit});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Row(
      children: [
        // Titik status: terisi gradient saat selesai, outline saat belum.
        Container(
          width: 7.0,
          height: 7.0,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: habit.done ? _CardTint.checkmarkGradient(context) : null,
            border: habit.done ? null : Border.all(color: colors.edge),
          ),
        ),
        const SizedBox(width: 7.0),
        Icon(
          habit.icon,
          size: 12.0,
          color: habit.done ? colors.ink : colors.muted,
        ),
        const SizedBox(width: 6.0),
        Expanded(
          child: Text(
            habit.title,
            style: typo.caption.copyWith(
              fontSize: 11.5,
              height: 1.2,
              fontWeight: FontWeight.w500,
              color: habit.done ? colors.faint : colors.body,
              decoration: habit.done ? TextDecoration.lineThrough : null,
              decorationColor: colors.faint,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Keadaan kosong kartu Habit: satu komposisi terpusat yang lapang.
///
/// Susunannya ikon ber-gradient -> judul -> kalimat pendukung -> tautan aksi.
/// Semua di tengah, tanpa kotak/pill yang menambah bobot visual.
class _HabitEmptyState extends StatelessWidget {
  /// Membuka halaman Habit Tracker untuk menambah kebiasaan.
  final VoidCallback onTap;

  const _HabitEmptyState({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;
    // Hijau aksen untuk teks tautan & ikon di blok ini. Dulu dua hex
    // (#86EFAC gelap / #15803D terang) — keduanya persis `accent` per mode,
    // yang dibekukan sebagai angka. `accent` sudah otomatis jadi hijau terang
    // di gelap dan hijau tua di terang, jadi tidak perlu cabang brightness.
    final accent = colors.accent;

    return Center(
      child: SingleChildScrollView(
        // Kartu punya tinggi terpatok (dihitung dari isi kalender). Pada skala
        // teks besar isi blok ini bisa melebihi ruang itu, jadi ia digulir di
        // dalam selnya alih-alih meluber keluar kartu.
        child: Padding(
          // Padding horizontal menjaga teks tidak menyentuh tepi kartu saat
          // skala teks sistem diperbesar.
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Ikon dalam lingkaran ber-gradient halus: memberi titik fokus
              // tanpa blok warna pekat.
              Container(
                width: 42.0,
                height: 42.0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accent.withValues(alpha: isDark ? 0.18 : 0.13),
                      accent.withValues(alpha: isDark ? 0.04 : 0.02),
                    ],
                  ),
                ),
                child: Icon(LucideIcons.sprout, size: 19.0, color: accent),
              ),
              const SizedBox(height: 10.0),

              // Ukuran teks di sini sebelumnya 11.5 / 8 / 9.5 px — terlalu
              // kecil untuk dibaca sekali lirik pada kartu dashboard. Naik ke
              // 13.5 / 11.5 / 12 dengan hierarki tetap: judul paling tegas,
              // keterangan paling tenang.
              Text(
                context.l10n.homeHabitEmptyTitle,
                textAlign: TextAlign.center,
                style: typo.body.copyWith(
                  fontSize: 13.5,
                  height: 1.2,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.1,
                  color: colors.ink,
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 3.0),
              Text(
                context.l10n.homeHabitEmptySubtitle,
                textAlign: TextAlign.center,
                style: typo.caption.copyWith(
                  fontSize: 11.5,
                  height: 1.25,
                  color: colors.muted,
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 10.0),

              // Tautan aksi: teks + chevron, tanpa kotak -> bobot paling ringan.
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(999.0),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 5.0,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            context.l10n.homeHabitAddCta,
                            style: typo.caption.copyWith(
                              fontSize: 12.0,
                              height: 1.2,
                              fontWeight: FontWeight.w500,
                              color: accent,
                            ),
                            maxLines: 2,
                          ),
                        ),
                        const SizedBox(width: 3.0),
                        Icon(
                          LucideIcons.chevronRight,
                          size: 13.5,
                          color: accent,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kepala kartu: ikon tipis di kiri, panah kecil di kanan.
class _CardHeader extends StatelessWidget {
  final IconData icon;

  const _CardHeader({required this.icon});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        Icon(icon, size: 15.0, color: colors.muted),
        const Spacer(),
        Icon(LucideIcons.arrowUpRight, size: 13.0, color: colors.faint),
      ],
    );
  }
}

/// Rute transisi kustom untuk membesarkan kartu kalender dari koordinat
/// aslinya menuju tengah layar dengan latar belakang blur transparan.
class _CalendarCardExpansionRoute extends PageRoute<void> {
  final Rect initialRect;
  final DateTime date;
  final VoidCallback onOpenCalendar;
  final VoidCallback onOpenPersonalPlan;
  final VoidCallback onOpenGroup;
  final HomeBloc homeBloc;

  _CalendarCardExpansionRoute({
    required this.initialRect,
    required this.date,
    required this.onOpenCalendar,
    required this.onOpenPersonalPlan,
    required this.onOpenGroup,
    required this.homeBloc,
  });

  @override
  bool get opaque => false;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'CalendarCardExpansion';

  @override
  Color? get barrierColor => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 320);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 240);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return BlocProvider<HomeBloc>.value(
      value: homeBloc,
      child: _CalendarCardExpansionView(
        animation: animation,
        initialRect: initialRect,
        date: date,
        onOpenCalendar: onOpenCalendar,
        onOpenPersonalPlan: onOpenPersonalPlan,
        onOpenGroup: onOpenGroup,
      ),
    );
  }
}

/// Tampilan intip kalender bulan berjalan (Monthly Progress Peek) yang membesar
/// dari posisi kartu kalender di dashboard secara mulus tanpa flickering,
/// serta memungkinkan pengguna mengetuk tanggal untuk melihat rincian jadwal tilawah.
class _CalendarCardExpansionView extends StatefulWidget {
  final Animation<double> animation;
  final Rect initialRect;
  final DateTime date;
  final VoidCallback onOpenCalendar;
  final VoidCallback onOpenPersonalPlan;
  final VoidCallback onOpenGroup;

  const _CalendarCardExpansionView({
    required this.animation,
    required this.initialRect,
    required this.date,
    required this.onOpenCalendar,
    required this.onOpenPersonalPlan,
    required this.onOpenGroup,
  });

  @override
  State<_CalendarCardExpansionView> createState() =>
      _CalendarCardExpansionViewState();
}

class _CalendarCardExpansionViewState
    extends State<_CalendarCardExpansionView> {
  late int _selectedDay = widget.date.day;

  @override
  void initState() {
    super.initState();
    _requestMonth();
    _requestDay(_selectedDate);
  }

  DateTime get _selectedDate =>
      DateTime(widget.date.year, widget.date.month, _selectedDay);

  String _monthKey(DateTime month) =>
      '${month.year}-${month.month.toString().padLeft(2, '0')}';

  String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  void _requestMonth() {
    final state = context.read<HomeBloc>().state;
    if (state is HomeLoaded && state.calendarMonth != null) return;
    context.read<HomeBloc>().add(
      LoadHomeCalendarMonthEvent(_monthKey(widget.date)),
    );
  }

  void _requestDay(DateTime date) {
    final key = _dateKey(date);
    final state = context.read<HomeBloc>().state;
    if (state is HomeLoaded && state.calendarDays.containsKey(key)) return;
    context.read<HomeBloc>().add(LoadHomeCalendarDayEvent(key));
  }

  void _selectDay(int day) {
    if (_selectedDay == day) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedDay = day);
    _requestDay(_selectedDate);
  }

  /// Tutup intip lalu buka halaman tujuan jadwal yang belum selesai.
  void _openSchedule({required bool isGroup}) {
    Navigator.of(context).pop();
    Future.delayed(Duration(milliseconds: 500), () {
      if (isGroup) {
        widget.onOpenGroup();
      } else {
        widget.onOpenPersonalPlan();
      }
    });
  }

  /// Sistem plan yang punya jadwal pada [day] — habit sengaja tidak dihitung.
  Set<CalendarSystem> _planSystemsForDay(CalendarMonth? month, int day) {
    if (month == null) return const {};

    for (final mark in month.days) {
      if (mark.date.day != day ||
          mark.date.month != widget.date.month ||
          mark.date.year != widget.date.year) {
        continue;
      }
      return {
        for (final schedule in mark.schedules)
          if (schedule.system != CalendarSystem.habit) schedule.system,
      };
    }
    return const {};
  }

  /// Jadwal hari terpilih dari endpoint agenda, hanya personal plan dan grup.
  List<CalendarDaySchedule> _planSchedulesForDay(CalendarDay? day) {
    if (day == null) return const [];
    return [
      for (final schedule in day.schedules)
        if (schedule.system != CalendarSystem.habit) schedule,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    final mediaQuery = MediaQuery.of(context);
    final screenSize = mediaQuery.size;
    final topPadding = mediaQuery.padding.top;
    final bottomPadding = mediaQuery.padding.bottom;

    final daysInMonth = DateTime(
      widget.date.year,
      widget.date.month + 1,
      0,
    ).day;
    final firstWeekdayIndex =
        DateTime(widget.date.year, widget.date.month, 1).weekday % 7;

    final targetWidth = (screenSize.width - 32.0).clamp(300.0, 360.0);
    const estimatedHeight = 490.0;
    final targetHeight = estimatedHeight.clamp(
      360.0,
      screenSize.height - topPadding - bottomPadding - 24.0,
    );

    final targetLeft = (screenSize.width - targetWidth) / 2.0;
    final targetTop = ((screenSize.height - targetHeight) / 2.0).clamp(
      topPadding + 16.0,
      screenSize.height - bottomPadding - targetHeight - 16.0,
    );

    final targetRect = Rect.fromLTWH(
      targetLeft,
      targetTop,
      targetWidth,
      targetHeight,
    );

    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        final loaded = state is HomeLoaded ? state : null;
        final month = loaded?.calendarMonth;
        final dayKey = _dateKey(_selectedDate);
        final day = loaded?.calendarDays[dayKey];
        final isLoading = loaded?.isCalendarLoading ?? false;
        final rawError = loaded?.calendarError;
        final error = rawError == null
            ? null
            : localizedFailureMessage(
                context,
                code: loaded?.calendarErrorCode,
                message: rawError,
              );

        return AnimatedBuilder(
          animation: widget.animation,
          builder: (context, _) {
            final animValue = widget.animation.value;
            final expansionProgress = Curves.easeOutCubic.transform(animValue);
            final blur = 8.0 * expansionProgress;
            final scrimOpacity = 0.45 * expansionProgress;

            final rect =
                Rect.lerp(widget.initialRect, targetRect, expansionProgress) ??
                targetRect;

            final compactOpacity = (1.0 - (animValue / 0.22)).clamp(0.0, 1.0);
            final expandedOpacity = ((animValue - 0.12) / 0.28).clamp(0.0, 1.0);

            return Stack(
              children: [
                Positioned.fill(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: scrimOpacity),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(context).pop(),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
                Positioned.fromRect(
                  rect: rect,
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(
                          16.0 + 4.0 * expansionProgress,
                        ),
                        border: Border.all(color: colors.edgeSoft, width: 1.0),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark
                                  ? 0.40
                                  : (0.06 + 0.12 * expansionProgress),
                            ),
                            blurRadius: 10.0 + 14.0 * expansionProgress,
                            offset: Offset(0, 2.0 + 6.0 * expansionProgress),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (compactOpacity > 0.0)
                            Opacity(
                              opacity: compactOpacity,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  12.0,
                                  12.0,
                                  12.0,
                                  11.0,
                                ),
                                child: _CalendarCardContent(date: widget.date),
                              ),
                            ),
                          if (expandedOpacity > 0.0)
                            Opacity(
                              opacity: expandedOpacity,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16.0,
                                  16.0,
                                  16.0,
                                  14.0,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _buildHeader(context, colors, typo),
                                    const SizedBox(height: 12.0),
                                    Expanded(
                                      child: SingleChildScrollView(
                                        physics: const ClampingScrollPhysics(),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _buildExpandedGrid(
                                              colors: colors,
                                              typo: typo,
                                              daysInMonth: daysInMonth,
                                              firstWeekdayIndex:
                                                  firstWeekdayIndex,
                                              animValue: animValue,
                                              month: month,
                                            ),
                                            const SizedBox(height: 14.0),
                                            _buildSelectedDayScheduleSection(
                                              colors,
                                              typo,
                                              day: day,
                                              isLoading: isLoading,
                                              error: error,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10.0),
                                    Divider(
                                      height: 1.0,
                                      color: colors.edgeSoft,
                                    ),
                                    const SizedBox(height: 10.0),
                                    _buildFooter(context, colors, typo),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildHeader(
    BuildContext context,
    QurafyColors colors,
    QurafyTypography typo,
  ) {
    final selectedDate = DateTime(
      widget.date.year,
      widget.date.month,
      _selectedDay,
    );
    final locale = Localizations.localeOf(context).toString();
    final dayName = DateFormat.EEEE(locale).format(selectedDate);
    final monthName = DateFormat.MMMM(
      Localizations.localeOf(context).toString(),
    ).format(widget.date);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$monthName ${widget.date.year}',
                style: typo.body.copyWith(
                  fontSize: 15.0,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  color: colors.ink,
                ),
                maxLines: 1,
              ),
              const SizedBox(height: 1.0),
              Text(
                '$dayName, $_selectedDay $monthName',
                style: typo.caption.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                  color: colors.muted,
                ),
                maxLines: 1,
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(LucideIcons.x, size: 16.0, color: colors.muted),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32.0, minHeight: 32.0),
          visualDensity: VisualDensity.compact,
          tooltip: context.l10n.commonClose,
        ),
      ],
    );
  }

  Widget _buildSelectedDayScheduleSection(
    QurafyColors colors,
    QurafyTypography typo, {
    required CalendarDay? day,
    required bool isLoading,
    required String? error,
  }) {
    final key = _dateKey(_selectedDate);
    final schedules = _planSchedulesForDay(day).map(_toScheduleItem).toList();
    final isTodaySelected = _selectedDay == widget.date.day;
    final monthName = DateFormat.MMMM(
      Localizations.localeOf(context).toString(),
    ).format(widget.date);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isTodaySelected
                  ? context.l10n.homeCalendarTodaySchedule
                  : context.l10n.homeCalendarDateSchedule(
                      _selectedDay,
                      monthName,
                    ),
              style: typo.caption.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: colors.muted,
                letterSpacing: 0.1,
              ),
            ),
            Text(
              context.l10n.homeCalendarTargetCount(schedules.length),
              style: typo.caption.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w400,
                color: colors.faint,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8.0),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: Column(
            key: ValueKey<String>(key),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (schedules.isEmpty)
                _buildEmptySchedule(
                  colors,
                  typo,
                  isLoading: isLoading,
                  error: error,
                )
              else
                for (var i = 0; i < schedules.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8.0),
                  _buildScheduleCard(colors, typo, schedules[i]),
                ],
            ],
          ),
        ),
      ],
    );
  }

  /// Satu baris tenang saat belum ada jadwal, sedang memuat, atau gagal.
  Widget _buildEmptySchedule(
    QurafyColors colors,
    QurafyTypography typo, {
    required bool isLoading,
    required String? error,
  }) {
    if (isLoading) {
      return Row(
        children: [
          SizedBox(
            width: 12.0,
            height: 12.0,
            child: CircularProgressIndicator(
              strokeWidth: 1.6,
              color: colors.accent,
            ),
          ),
          const SizedBox(width: 8.0),
          Text(
            context.l10n.homeCalendarLoading,
            style: typo.caption.copyWith(fontSize: 11.5, color: colors.muted),
          ),
        ],
      );
    }

    return Text(
      error ?? context.l10n.homeCalendarEmpty,
      style: typo.caption.copyWith(fontSize: 11.5, color: colors.muted),
    );
  }

  _CalendarDayScheduleItem _toScheduleItem(CalendarDaySchedule schedule) {
    final isGroup = schedule.system == CalendarSystem.group;
    final details = [
      schedule.sourceName,
      schedule.subtitle,
    ].where((text) => text.isNotEmpty).join(' — ');

    return _CalendarDayScheduleItem(
      category: isGroup
          ? context.l10n.homeCalendarCategoryGroup
          : context.l10n.homeCalendarCategoryPersonal,
      title: schedule.title,
      pageRange: details,
      duration: schedule.estimatedReading,
      isCompleted: schedule.status == 'completed' || schedule.status == 'done',
      isGroup: isGroup,
    );
  }

  Widget _buildScheduleCard(
    QurafyColors colors,
    QurafyTypography typo,
    _CalendarDayScheduleItem item,
  ) {
    final isGroup = item.isGroup;
    final details = [
      item.pageRange,
      item.duration,
    ].where((text) => text.isNotEmpty).join(' • ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        // Jadwal yang sudah selesai hanya informasi; yang belum selesai bisa
        // diketuk untuk lanjut ke halaman plan/grup terkait.
        onTap: item.isCompleted
            ? null
            : () => _openSchedule(isGroup: item.isGroup),
        borderRadius: BorderRadius.circular(12.0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 9.5),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [colors.edgeSoft.withValues(alpha: 0.70), colors.surface],
            ),
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: Row(
            children: [
              Container(
                width: 32.0,
                height: 32.0,
                decoration: BoxDecoration(
                  color: colors.surface.withValues(alpha: 0.85),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  isGroup ? LucideIcons.users : LucideIcons.bookOpen,
                  size: 14.0,
                  color: isGroup ? colors.accentDeep : colors.accent,
                ),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: typo.body.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.1,
                        color: colors.ink,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1.5),
                    Text(
                      item.category,
                      style: typo.caption.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: isGroup ? colors.accentDeep : colors.accent,
                      ),
                    ),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 2.0),
                      Text(
                        details,
                        style: typo.caption.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w400,
                          color: colors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8.0),
              if (item.isCompleted)
                Icon(LucideIcons.checkCheck, size: 16.0, color: colors.accent)
              else
                Icon(LucideIcons.chevronRight, size: 14.0, color: colors.faint),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedGrid({
    required QurafyColors colors,
    required QurafyTypography typo,
    required int daysInMonth,
    required int firstWeekdayIndex,
    required double animValue,
    required CalendarMonth? month,
  }) {
    final slots = <int?>[
      for (var i = 0; i < firstWeekdayIndex; i++) null,
      for (var day = 1; day <= daysInMonth; day++) day,
    ];
    final rowCount = (slots.length / 7).ceil();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Center(
                  child: Text(
                    DateFormat.E(Localizations.localeOf(context).toString())
                        .format(DateTime(2024, 1, 7 + i)),
                    style: typo.caption.copyWith(
                      fontSize: 11.0,
                      fontWeight: FontWeight.w400,
                      color: i == 0 ? colors.muted : colors.faint,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6.0),
        for (var row = 0; row < rowCount; row++) ...[
          if (row > 0) const SizedBox(height: 4.0),
          _buildGridRow(
            colors: colors,
            typo: typo,
            row: row,
            slots: slots,
            animValue: animValue,
            month: month,
          ),
        ],
      ],
    );
  }

  Widget _buildGridRow({
    required QurafyColors colors,
    required QurafyTypography typo,
    required int row,
    required List<int?> slots,
    required double animValue,
    required CalendarMonth? month,
  }) {
    final start = (0.16 + (row * 0.05)).clamp(0.0, 0.60);
    final end = (start + 0.30).clamp(0.0, 1.0);
    final progress = ((animValue - start) / (end - start)).clamp(0.0, 1.0);
    final curved = Curves.easeOutCubic.transform(progress);
    final slideDx = 14.0 * (1.0 - curved);
    final opacity = ((animValue - start) / 0.16).clamp(0.0, 1.0);

    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(slideDx, 0.0),
        child: Row(
          children: [
            for (var col = 0; col < 7; col++)
              Expanded(
                child: Center(
                  child: _buildDayCell(
                    colors: colors,
                    typo: typo,
                    month: month,
                    day: (row * 7 + col < slots.length)
                        ? slots[row * 7 + col]
                        : null,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayCell({
    required QurafyColors colors,
    required QurafyTypography typo,
    required CalendarMonth? month,
    required int? day,
  }) {
    if (day == null) {
      return const SizedBox(width: 28.0, height: 28.0);
    }

    final isSelected = day == _selectedDay;
    final isToday = day == widget.date.day;
    final isPast = day < widget.date.day;
    final systems = _planSystemsForDay(month, day);
    final hasPersonal = systems.contains(CalendarSystem.personalPlan);
    final hasGroup = systems.contains(CalendarSystem.group);

    return InkWell(
      onTap: () => _selectDay(day),
      borderRadius: BorderRadius.circular(14.0),
      child: Container(
        width: 28.0,
        height: 28.0,
        decoration: BoxDecoration(
          color: isSelected
              ? (isToday ? colors.accent : colors.ink)
              : Colors.transparent,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$day',
              style: typo.caption.copyWith(
                fontSize: 11.5,
                fontWeight: isSelected
                    ? FontWeight.w600
                    : (isToday ? FontWeight.w500 : FontWeight.w400),
                color: isSelected
                    ? colors.onAccent
                    : (isToday
                          ? colors.accent
                          : (isPast ? colors.ink : colors.faint)),
              ),
            ),
            if (!isSelected && (hasPersonal || hasGroup)) ...[
              const SizedBox(height: 1.0),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasPersonal) _planDot(colors.accent),
                  if (hasPersonal && hasGroup) const SizedBox(width: 2.0),
                  if (hasGroup) _planDot(colors.accentDeep),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _planDot(Color color) {
    return Container(
      width: 2.5,
      height: 2.5,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _buildFooter(
    BuildContext context,
    QurafyColors colors,
    QurafyTypography typo,
  ) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        widget.onOpenCalendar();
      },
      borderRadius: BorderRadius.circular(6.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              context.l10n.homeCalendarOpenFull,
              style: typo.caption.copyWith(
                fontSize: 12.0,
                fontWeight: FontWeight.w500,
                color: colors.accent,
              ),
            ),
            const SizedBox(width: 4.0),
            Icon(LucideIcons.arrowUpRight, size: 13.0, color: colors.accent),
          ],
        ),
      ),
    );
  }
}

/// DTO pembawa ringkasan target satu jadwal tilawah (Personal atau Grup).
class _CalendarDayScheduleItem {
  final String category;
  final String title;
  final String pageRange;
  final String duration;
  final bool isCompleted;
  final bool isGroup;

  const _CalendarDayScheduleItem({
    required this.category,
    required this.title,
    required this.pageRange,
    required this.duration,
    required this.isCompleted,
    this.isGroup = false,
  });
}

/// Rute transisi membesar (expansion route): kartu Habit itu sendiri yang
/// membesar dari posisi aslinya di layar seperti interaksi Quick Action pada iOS,
/// bukan memunculkan dialog baru yang terpisah.
class _HabitCardExpansionRoute extends PageRoute<void> {
  final Rect initialRect;
  final List<DashboardHabitItem> habits;
  final ValueChanged<List<DashboardHabitItem>> onHabitsChanged;
  final VoidCallback onOpenHabitTracker;
  final ValueChanged<DashboardHabitItem>? onPrayerToggle;
  final void Function(DashboardHabitItem item, bool nextDone)? onHabitToggle;
  final int? totalCount;
  final int? doneCount;

  _HabitCardExpansionRoute({
    required this.initialRect,
    required this.habits,
    required this.onHabitsChanged,
    required this.onOpenHabitTracker,
    this.onPrayerToggle,
    this.onHabitToggle,
    this.totalCount,
    this.doneCount,
  });

  @override
  bool get opaque => false;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'HabitCardExpansion';

  @override
  Color? get barrierColor => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 320);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 240);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _HabitCardExpansionView(
      animation: animation,
      initialRect: initialRect,
      initialHabits: habits,
      showsHabits: true,
      onHabitsChanged: onHabitsChanged,
      onOpenHabitTracker: onOpenHabitTracker,
      onPrayerToggle: onPrayerToggle,
      onHabitToggle: onHabitToggle,
      totalCount: totalCount,
      doneCount: doneCount,
    );
  }
}

/// Tampilan kartu Habit yang membesar dari posisi aslinya dengan latar kabur.
class _HabitCardExpansionView extends StatefulWidget {
  final Animation<double> animation;
  final Rect initialRect;
  final List<DashboardHabitItem> initialHabits;
  final bool showsHabits;
  final ValueChanged<List<DashboardHabitItem>> onHabitsChanged;
  final VoidCallback onOpenHabitTracker;
  final ValueChanged<DashboardHabitItem>? onPrayerToggle;
  final void Function(DashboardHabitItem item, bool nextDone)? onHabitToggle;
  final int? totalCount;
  final int? doneCount;

  const _HabitCardExpansionView({
    required this.animation,
    required this.initialRect,
    required this.initialHabits,
    required this.showsHabits,
    required this.onHabitsChanged,
    required this.onOpenHabitTracker,
    this.onPrayerToggle,
    this.onHabitToggle,
    this.totalCount,
    this.doneCount,
  });

  @override
  State<_HabitCardExpansionView> createState() =>
      _HabitCardExpansionViewState();
}

class _HabitCardExpansionViewState extends State<_HabitCardExpansionView> {
  late final List<DashboardHabitItem> _habits = List.of(widget.initialHabits);

  void _toggle(int index) {
    HapticFeedback.selectionClick();
    final item = _habits[index];
    final nextDone = !item.done;
    setState(() => _habits[index] = item.copyWith(done: nextDone));
    widget.onHabitsChanged(_habits);
    if (item.prayerKey != null) {
      widget.onPrayerToggle?.call(item);
    } else if (item.habitId != null) {
      widget.onHabitToggle?.call(item, nextDone);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    final mediaQuery = MediaQuery.of(context);
    final screenSize = mediaQuery.size;
    final topPadding = mediaQuery.padding.top;
    final bottomPadding = mediaQuery.padding.bottom;

    final baseDone =
        widget.doneCount ?? widget.initialHabits.where((h) => h.done).length;
    final toggledDone =
        _habits.where((h) => h.done).length -
        widget.initialHabits.where((h) => h.done).length;
    final total = widget.totalCount ?? _habits.length;
    final doneCount = (baseDone + toggledDone).clamp(0, total);
    final percent = total == 0 ? 0 : ((doneCount / total) * 100).round();

    final targetWidth = (screenSize.width - 32.0).clamp(280.0, 360.0);
    final estimatedHeight =
        130.0 + (_habits.length * 48.0).clamp(0.0, 220.0) + 60.0;
    final targetHeight = estimatedHeight.clamp(
      240.0,
      screenSize.height - topPadding - bottomPadding - 32.0,
    );

    final targetLeft = (screenSize.width - targetWidth) / 2.0;
    final targetTop = ((screenSize.height - targetHeight) / 2.0).clamp(
      topPadding + 16.0,
      screenSize.height - bottomPadding - targetHeight - 16.0,
    );

    final targetRect = Rect.fromLTWH(
      targetLeft,
      targetTop,
      targetWidth,
      targetHeight,
    );

    return AnimatedBuilder(
      animation: widget.animation,
      builder: (context, _) {
        final animValue = widget.animation.value;
        final expansionProgress = Curves.easeOutCubic.transform(animValue);
        final blur = 8.0 * expansionProgress;
        final scrimOpacity = 0.45 * expansionProgress;

        final rect =
            Rect.lerp(widget.initialRect, targetRect, expansionProgress) ??
            targetRect;

        final compactOpacity = (1.0 - (animValue / 0.22)).clamp(0.0, 1.0);
        final expandedOpacity = ((animValue - 0.12) / 0.28).clamp(0.0, 1.0);

        return Stack(
          children: [
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: scrimOpacity),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(context).pop(),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: rect,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(
                      16.0 + 4.0 * expansionProgress,
                    ),
                    border: Border.all(color: colors.edgeSoft, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark
                              ? 0.40
                              : (0.06 + 0.12 * expansionProgress),
                        ),
                        blurRadius: 10.0 + 14.0 * expansionProgress,
                        offset: Offset(0, 2.0 + 6.0 * expansionProgress),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (compactOpacity > 0.0)
                        Opacity(
                          opacity: compactOpacity,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              12.0,
                              12.0,
                              12.0,
                              11.0,
                            ),
                            child: _HabitCardContent(
                              habits: _habits,
                              showsHabits: widget.showsHabits,
                              totalCount: total,
                              doneCount: doneCount,
                              onSeeAll: () {},
                            ),
                          ),
                        ),
                      if (expandedOpacity > 0.0)
                        Opacity(
                          opacity: expandedOpacity,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              16.0,
                              16.0,
                              16.0,
                              14.0,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildHeader(
                                  colors,
                                  typo,
                                  total,
                                  doneCount,
                                  percent,
                                ),
                                const SizedBox(height: 12.0),
                                _MiniProgress(
                                  progress: total == 0
                                      ? 0.0
                                      : doneCount / total,
                                ),
                                const SizedBox(height: 14.0),
                                Expanded(
                                  child: SingleChildScrollView(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        for (
                                          var i = 0;
                                          i < _habits.length;
                                          i++
                                        ) ...[
                                          if (i > 0)
                                            const SizedBox(height: 6.0),
                                          _buildCascadingHabitTile(
                                            index: i,
                                            animValue: animValue,
                                            habit: _habits[i],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14.0),
                                Divider(height: 1.0, color: colors.edgeSoft),
                                const SizedBox(height: 10.0),
                                _buildFooter(colors, typo),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCascadingHabitTile({
    required int index,
    required double animValue,
    required DashboardHabitItem habit,
  }) {
    final start = (0.18 + (index * 0.08)).clamp(0.0, 0.60);
    final end = (start + 0.32).clamp(0.0, 1.0);

    final progress = ((animValue - start) / (end - start)).clamp(0.0, 1.0);
    final curved = Curves.easeOutCubic.transform(progress);
    final slideDx = 18.0 * (1.0 - curved);
    final opacity = ((animValue - start) / 0.16).clamp(0.0, 1.0);

    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(slideDx, 0.0),
        child: _QuickActionHabitTile(
          habit: habit,
          onToggle: () => _toggle(index),
        ),
      ),
    );
  }

  Widget _buildHeader(
    QurafyColors colors,
    QurafyTypography typo,
    int total,
    int doneCount,
    int percent,
  ) {
    return Row(
      children: [
        Container(
          width: 32.0,
          height: 32.0,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.accentSoft,
          ),
          child: Icon(LucideIcons.checkCheck, size: 16.0, color: colors.accent),
        ),
        const SizedBox(width: 10.0),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.homeHabitQuickActionTitle,
                style: typo.body.copyWith(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  color: colors.ink,
                ),
                maxLines: 1,
              ),
              const SizedBox(height: 1.0),
              Text(
                context.l10n.homeHabitCompletedSummary(
                  doneCount,
                  total,
                  percent,
                ),
                style: typo.caption.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: colors.muted,
                ),
                maxLines: 1,
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(LucideIcons.x, size: 16.0, color: colors.muted),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32.0, minHeight: 32.0),
          visualDensity: VisualDensity.compact,
          tooltip: context.l10n.commonClose,
        ),
      ],
    );
  }

  Widget _buildFooter(QurafyColors colors, QurafyTypography typo) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: InkWell(
            onTap: () {
              Navigator.of(context).pop();
              widget.onOpenHabitTracker();
            },
            borderRadius: BorderRadius.circular(6.0),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 4.0,
                vertical: 4.0,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      context.l10n.homeHabitOpenTracker,
                      style: typo.caption.copyWith(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: colors.body,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4.0),
                  Icon(
                    LucideIcons.arrowUpRight,
                    size: 13.0,
                    color: colors.faint,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8.0),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(
              horizontal: 12.0,
              vertical: 6.0,
            ),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            context.l10n.homeHabitDoneBadge,
            style: typo.caption.copyWith(
              fontSize: 12.0,
              fontWeight: FontWeight.w600,
              color: colors.accent,
            ),
          ),
        ),
      ],
    );
  }
}

/// Baris item kebiasaan interaktif di dalam dialog aksi cepat.
class _QuickActionHabitTile extends StatelessWidget {
  final DashboardHabitItem habit;
  final VoidCallback onToggle;

  const _QuickActionHabitTile({required this.habit, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(10.0),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 7.0),
          child: Row(
            children: [
              Container(
                width: 32.0,
                height: 32.0,
                decoration: BoxDecoration(
                  color: colors.paper,
                  borderRadius: BorderRadius.circular(8.0),
                  border: Border.all(color: colors.edgeSoft, width: 0.8),
                ),
                child: Icon(
                  habit.icon,
                  size: 15.0,
                  color: habit.done ? colors.faint : colors.body,
                ),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.title,
                      style: typo.body.copyWith(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w600,
                        color: habit.done ? colors.faint : colors.ink,
                        decoration: habit.done
                            ? TextDecoration.lineThrough
                            : null,
                        decorationColor: colors.faint,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (habit.meta.isNotEmpty)
                      Text(
                        habit.meta,
                        style: typo.caption.copyWith(
                          fontSize: 11.0,
                          color: colors.muted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8.0),
              QfHabitCheckDot(
                done: habit.done,
                size: 24.0,
                progress: habit.isIncrement && (habit.target ?? 0) > 0
                    ? habit.progress / habit.target!
                    : 0.0,
                animate: true,
                onPressed: onToggle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
