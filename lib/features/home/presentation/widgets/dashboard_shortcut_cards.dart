import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

/// Satu kebiasaan ringkas untuk ditampilkan di kartu dashboard.
class DashboardHabitItem {
  final String title;

  /// Kunci ikon Lucide (tanpa prefiks). Lihat `HabitIcon` di Habit Tracker.
  final IconData icon;
  final bool done;

  /// Teks pendek di bawah judul, mis. `3 dari 5 halaman`.
  final String meta;

  const DashboardHabitItem({
    required this.title,
    required this.icon,
    required this.done,
    this.meta = '',
  });
}

/// Dua pintasan persegi bersebelahan di dashboard: **Jadwal** dan **Habit**.
///
/// Bentuknya mengikuti kartu sholat fardhu di Habit Tracker — ikon di kepala,
/// judul kecil, satu nilai tebal, garis status di kaki — supaya cara bacanya
/// sama di seluruh aplikasi.
///
/// - Kartu **Jadwal** memuat grid tanggal bulan berjalan; hari ini ditandai
///   satu bulatan tinta, hari lain titik netral.
/// - Kartu **Habit** bisa diketuk untuk berganti isi: daftar kebiasaan hari ini
///   ↔ keadaan kosong (`Belum ada kebiasaan`). Status ini lokal ke kartu, jadi
///   dashboard tetap ringan tanpa perlu state global.
class DashboardShortcutCards extends StatefulWidget {
  final DateTime date;

  /// Kebiasaan hari ini. Kosong → kartu langsung menampilkan keadaan kosong.
  final List<DashboardHabitItem> habits;

  final VoidCallback onCalendarTap;
  final VoidCallback onHabitTap;

  const DashboardShortcutCards({
    super.key,
    required this.date,
    this.habits = const [],
    required this.onCalendarTap,
    required this.onHabitTap,
  });

  @override
  State<DashboardShortcutCards> createState() => _DashboardShortcutCardsState();
}

class _DashboardShortcutCardsState extends State<DashboardShortcutCards> {
  /// `true` → kartu Habit menampilkan daftar; `false` → keadaan kosong.
  late bool _showsHabits = widget.habits.isNotEmpty;

  void _toggleHabitView() {
    // Tidak ada kebiasaan sama sekali → ketukan membuka halaman Habit Tracker.
    if (widget.habits.isEmpty) {
      widget.onHabitTap();
      return;
    }
    setState(() => _showsHabits = !_showsHabits);
  }

  @override
  Widget build(BuildContext context) {
    const gap = QurafySpacing.space3;

    // Tinggi kartu dipatok satu nilai agar kalender dan Habit selalu rata.
    // Nilainya diturunkan dari kartu kalender (kepala hari + 6 baris tanggal),
    // sehingga daftar Habit tidak pernah memaksa kartu memanjang ke bawah.
    final cardHeight = _MonthGrid.cardHeight(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _ShortcutCard(
            onTap: widget.onCalendarTap,
            height: cardHeight,
            child: _CalendarCardContent(date: widget.date),
          ),
        ),
        const SizedBox(width: gap),
        Expanded(
          child: _ShortcutCard(
            onTap: _toggleHabitView,
            height: cardHeight,
            child: _HabitCardContent(
              habits: widget.habits,
              showsHabits: _showsHabits,
              onSeeAll: widget.onHabitTap,
            ),
          ),
        ),
      ],
    );
  }
}

/// Kerangka kartu: kepala (ikon + panah), isi, dan garis status di kaki.
class _ShortcutCard extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;

  /// Tinggi kartu. Diberikan eksplisit dari induk agar dua kartu bersebelahan
  /// selalu rata tanpa `IntrinsicHeight` — yang tidak bisa dipakai karena
  /// mengukur tinggi intrinsik dengan constraints tak terbatas, sehingga
  /// `Spacer`/`Expanded` di dalamnya gagal (isi tidak bisa mendorong kaki).
  final double height;

  const _ShortcutCard({
    required this.child,
    required this.onTap,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.0),
        child: Container(
          height: height,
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
          // Tinggi kartu sudah pasti, jadi isi bisa memakai flex (`Spacer`)
          // untuk mendorong elemen kaki ke dasar.
          child: child,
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

  static const List<String> _monthNames = [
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
              'Jadwal',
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
                _monthNames[date.month - 1],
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

  /// Inisial hari, urut Minggu → Sabtu. "A" dipakai untuk Ahad agar tidak
  /// bertabrakan dengan "S" milik Senin/Sabtu.
  static const List<String> _dayInitials = ['A', 'S', 'S', 'R', 'J', 'S', 'M'];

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
              _DayInitial(label: _dayInitials[i]),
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

  /// Membuka halaman Habit Tracker dari tautan "Lihat semua" di kaki kartu.
  final VoidCallback onSeeAll;

  const _HabitCardContent({
    required this.habits,
    required this.showsHabits,
    required this.onSeeAll,
  });

  /// Jumlah baris kebiasaan yang ditampilkan. Kartu ini tingginya dikunci oleh
  /// kartu kalender di sebelahnya (`IntrinsicHeight`), jadi daftar **tidak**
  /// pernah dimunculkan semua — sisanya diringkas di kaki kartu sebagai
  /// "+N lainnya" agar kartu tidak memanjang ke bawah.
  static const int _slotCount = 3;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final done = habits.where((h) => h.done).length;
    // Kartu menampilkan keadaan kosong bila memang belum ada kebiasaan ATAU
    // tampilan daftar sedang dimatikan lewat ketukan. Kedua kondisi harus
    // dihitung di sini supaya persen & bar progres ikut hilang, bukan hanya
    // daftarnya yang berganti.
    final showsEmpty = habits.isEmpty || !showsHabits;
    // Dijaga dari pembagian nol (0/0 = NaN → `round()` melempar error).
    final percent = habits.isEmpty ? 0 : ((done / habits.length) * 100).round();
    final visible = habits.take(_slotCount).toList();
    final hidden = habits.length - visible.length;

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
          padding: const EdgeInsets.only(top: 9.0),
          child: _HabitHeaderLabel(colors: colors, typo: typo),
        ),

        Text(
          '$percent% hari ini',
          style: typo.body.copyWith(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: colors.ink,
          ),
          maxLines: 1,
        ),
        const SizedBox(height: 7.0),
        _MiniProgress(progress: done / habits.length),
        const SizedBox(height: 10.0),

        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: Column(
            key: const ValueKey('habit-list'),
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < visible.length; i++) ...[
                if (i > 0) const SizedBox(height: 7.0),
                _HabitRow(habit: visible[i]),
              ],
            ],
          ),
        ),
        const Spacer(),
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
        'Habit',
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
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: colors.edgeSoft),
            if (clamped > 0)
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: clamped,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: _CardTint.checkmarkGradient(context),
                  ),
                ),
              ),
          ],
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
                    hidden > 0 ? '+$hidden lainnya' : 'Lihat semua',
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
                'Belum ada kebiasaan',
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
                'Yuk, mulai hari ini.',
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
                            'Tambah kebiasaan',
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
