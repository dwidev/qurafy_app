import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../analytics/presentation/widgets/reading_bar_chart.dart';
import '../../../quran/domain/entities/position.dart';
import '../../domain/entities/khatam_archive_day.dart';
import '../../domain/entities/schedule_reflection.dart';

/// Satu titik pada grafik harian arsip khatam.
class KhatamDailyPoint {
  final int dayNumber;
  final DateTime date;
  final int minutesRead;
  final int sessionCount;
  final bool isCompleted;

  const KhatamDailyPoint({
    required this.dayNumber,
    required this.date,
    required this.minutesRead,
    required this.sessionCount,
    required this.isCompleted,
  });

  /// Menit dibaca per hari, **dijumlah dari `minutes` yang dikirim server**
  /// untuk tiap sesi.
  ///
  /// Klien tidak mengonversi detik ke menit sendiri. Sesi tanpa durasi
  /// (`omitempty`) menyumbang 0. Menjumlahkan `minutes` per sesi bisa berbeda
  /// <1 menit dari pembulatan total harian, tetapi setiap angka yang
  /// ditampilkan tetap berasal dari server — bukan definisi menit versi klien.
  factory KhatamDailyPoint.fromDay(KhatamArchiveDay day) {
    final minutes = day.sessions.fold<int>(
      0,
      (sum, session) => sum + (session.duration?.minutes ?? 0),
    );
    return KhatamDailyPoint(
      dayNumber: day.dayNumber,
      date: day.scheduledDate,
      minutesRead: minutes,
      sessionCount: day.sessions.length,
      isCompleted: day.status == 'completed' || day.status == 'done',
    );
  }
}

/// Grafik menit baca harian sepanjang perjalanan khatam.
///
/// Batangnya **memakai `ReadingBarChart` yang sama dengan halaman Statistik** —
/// gradasi hijau, label menit di atas tiap batang, nomor hari di bawah, garis
/// target putus-putus, dan baris total. Tidak ada gaya batang baru.
///
/// Perilakunya: grafiknya **digeser mendatar** dari hari pertama sampai hari
/// terakhir khatam. `ReadingBarChart` mengunci tinggi dan membagi lebarnya rata
/// per batang, jadi grafik dirender selebar isi (7 batang per layar) di dalam
/// kanvas yang bisa digeser — satu tarikan jari bisa melewati puluhan hari
/// tanpa mengubah bentuk batangnya.
///
/// **Ketuk batangnya langsung** → rincian hari itu (tanggal, total menit, dan
/// sesi bacaan) muncul tepat di bawah grafik. Ketuk sekali lagi pada batang
/// yang sama untuk menutupnya.
class KhatamDailyChart extends StatefulWidget {
  final List<KhatamArchiveDay> days;

  /// Banyak batang per selebar layar. Tujuh supaya bentuknya sama dengan
  /// grafik mingguan di halaman Statistik.
  final int barsPerScreen;

  /// Banyak hari per potongan grafik. Dua pekan: cukup panjang untuk
  /// digeser, cukup pendek untuk dirender cepat.
  final int daysPerPage;

  /// Target menit per hari. Bila diisi, `ReadingBarChart` menggambar garis
  /// putus-putus dan menandai batang yang mencapai target.
  final int? targetMinutes;

  const KhatamDailyChart({
    super.key,
    required this.days,
    this.barsPerScreen = 7,
    this.daysPerPage = 14,
    this.targetMinutes,
  });

  @override
  State<KhatamDailyChart> createState() => _KhatamDailyChartState();
}

class _KhatamDailyChartState extends State<KhatamDailyChart> {
  /// Indeks hari yang rinciannya terbuka; `null` = tertutup.
  int? _selectedIndex;

  /// Pengendali geser grafik. Dipakai untuk menggeser batang yang diketuk ke
  /// dalam pandangan saat batang itu berada di tepi.
  final ScrollController _chartController = ScrollController();

  @override
  void dispose() {
    _chartController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant KhatamDailyChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Panjang daftar berubah (arsip dimuat ulang) → seleksi lama bisa
    // menunjuk hari yang sudah tidak ada.
    if ((_selectedIndex ?? 0) >= widget.days.length) {
      _selectedIndex = null;
    }
  }

  void _toggleSelection(int index) {
    setState(() {
      _selectedIndex = _selectedIndex == index ? null : index;
    });
    _revealBar(index);
  }

  /// Geser grafik supaya batang [index] berada di tengah pandangan, dengan
  /// animasi halus.
  ///
  /// Tanpa ini, mengetuk batang paling kanan hanya membuka rinciannya di bawah
  /// sementara batang itu sendiri menempel di tepi — sulit dilihat mana yang
  /// sedang aktif.
  void _revealBar(int index) {
    if (!mounted) return;
    // Tunggu satu frame: lebar viewport baru diketahui setelah layout.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_chartController.hasClients) return;

      final screenWidth = MediaQuery.sizeOf(context).width;
      final contentWidth = screenWidth - QurafySpacing.space8;
      final slotWidth = contentWidth / widget.barsPerScreen;
      const edgePadding = QurafySpacing.space4;

      final barLeft = edgePadding + index * slotWidth;
      final barRight = barLeft + slotWidth;

      final position = _chartController.position;

      // Selalu bawa batang yang diketuk ke TENGAH pandangan, bukan sekadar
      // menyisakan sedikit ruang di tepi — supaya setelah geser, batang itu
      // memang jadi fokus dan tetangganya tetap terlihat.
      final barCenter = (barLeft + barRight) / 2;
      final target = barCenter - position.viewportDimension / 2;

      // Sudah di tengah (toleransi 1px) → jangan geser sama sekali.
      if ((target - position.pixels).abs() < 1.0) return;

      _chartController.animateTo(
        target.clamp(position.minScrollExtent, position.maxScrollExtent),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (widget.days.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(QurafySpacing.space4),
        child: Text(
          'Belum ada aktivitas bacaan untuk digambarkan.',
          style: typography.caption.copyWith(color: colors.muted),
        ),
      );
    }

    final points = widget.days.map(KhatamDailyPoint.fromDay).toList();
    final selected = _selectedIndex;
    final totalMinutes = points.fold<int>(
      0,
      (sum, point) => sum + point.minutesRead,
    );
    final activeDays = points.where((p) => p.minutesRead > 0).length;

    // Radius & padding mengikuti kartu form (Habit Baru / Buat Rencana
    // Khatam): 20 dan 18, bukan 16 dan 16, supaya kedua kartu di halaman ini
    // terbaca sebagai satu keluarga.
    return QfSurfaceCard(
      radius: 20.0,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18.0, 18.0, 18.0, 0.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Aktivitas harian',
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w500,
                          fontSize: 15.0,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        'Geser grafik, ketuk batang untuk melihat sesinya.',
                        style: typography.body.copyWith(
                          color: colors.muted,
                          fontSize: 12.5,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$totalMinutes',
                      style: typography.fontVoice.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.bold,
                        fontSize: 22.0,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      'menit \u00b7 $activeDays hari',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),

          _buildScrollingChart(context, points),

          if (selected != null) ...[
            Divider(height: 1.0, color: colors.edgeSoft),
            _SelectedDayDetail(
              day: widget.days[selected],
              point: points[selected],
            ),
          ] else
            const SizedBox(height: QurafySpacing.space4),
        ],
      ),
    );
  }

  /// Grafik Statistik dipotong per **halaman hari** (default 14 hari) dan
  /// dirender selebar `barsPerScreen` batang per layar. Tiap halaman memakai
  /// `ReadingBarChart` tersendiri, jadi satu khatam 30 atau 40 hari tidak
  /// menyusun puluhan batang dalam satu frame — itu yang membuat layar terasa
  /// membeku saat pertama dibuka.
  Widget _buildScrollingChart(
    BuildContext context,
    List<KhatamDailyPoint> points,
  ) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    // Lebar isi kartu = lebar layar dikurangi padding kiri-kanan kartu.
    final contentWidth = screenWidth - QurafySpacing.space8;
    final slotWidth = contentWidth / widget.barsPerScreen;

    final pageSize = widget.daysPerPage;
    final pageCount = (points.length + pageSize - 1) ~/ pageSize;

    // Tinggi chart dihitung dari isi `ReadingBarChart` yang benar-benar
    // dipakai di sini, supaya tidak ada "BOTTOM OVERFLOWED".
    //
    // `ReadingBarChart` mengunci isinya di `SizedBox(height: 146)`, tetapi baris
    // label menit di dalamnya ternyata dirender 18px (bukan 14) sehingga isi
    // aslinya 148 — selisih 2px inilah yang dulu meluber. Angka di bawah sudah
    // diverifikasi lewat widget test: 178 masih overflow, 180 aman.
    //
    // Grafik dirender `flat` (tanpa padding kartu miliknya), jadi tingginya
    // cukup setinggi isi chart.
    const chartBodyHeight = 148.0;
    // Baris target: jarak 10 + satu baris teks 16.
    final targetRowHeight = widget.targetMinutes != null ? 26.0 : 0.0;
    final chartHeight = chartBodyHeight + targetRowHeight;

    return SizedBox(
      height: chartHeight,
      child: ScrollConfiguration(
        // Scrollbar horizontal tidak berguna di sini dan hanya menambah
        // lapisan layout.
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: ListView.builder(
          controller: _chartController,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
          itemCount: pageCount,
          itemBuilder: (context, pageIndex) {
            final from = pageIndex * pageSize;
            final to = (from + pageSize).clamp(0, points.length);
            final slice = points.sublist(from, to);

            // `key` per rentang hari, bukan per posisi di viewport.
            //
            // Tanpa ini `ListView.builder` mendaur ulang widget daur hidup
            // `ReadingBarChart` saat digeser: halaman baru memakai state
            // halaman lama, `didUpdateWidget` melihat `points` berbeda, lalu
            // menganimasikan ulang semua batang dari nol. Kejadian itu
            // terbaca sebagai batang hijau "aktif" yang muncul sendiri
            // padahal tidak ada yang diketuk.
            return SizedBox(
              key: ValueKey('khatam-chart-page-${slice.first.dayNumber}'),
              width: slotWidth * slice.length,
              child: ReadingBarChart(
                points: [
                  for (final point in slice)
                    DailyReadingPoint(
                      dayLabel: '${point.dayNumber}',
                      minutesRead: point.minutesRead,
                      isTargetMet:
                          widget.targetMinutes != null &&
                          point.minutesRead >= widget.targetMinutes!,
                    ),
                ],
                targetMinutes: widget.targetMinutes,
                showHeader: false,
                // Kartunya sudah disediakan `QfSurfaceCard` di atas; grafik
                // jangan menggambar kartu kedua di dalamnya.
                flat: true,
                // Hanya halaman yang memuat batang terpilih yang menerima
                // `selectedIndex`. Halaman lain sengaja `null` supaya tidak
                // meredupkan batangnya sendiri — dulu nilai ini berganti-ganti
                // antar halaman saat digeser dan membuat warna batang berkedip.
                selectedIndex:
                    _selectedIndex != null &&
                        _selectedIndex! >= from &&
                        _selectedIndex! < to
                    ? _selectedIndex! - from
                    : null,
                onBarTap: (indexInSlice) =>
                    _toggleSelection(from + indexInSlice),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Rincian hari terpilih.
///
/// Susunannya: satu baris identitas (badge hari + tanggal + total menit),
/// lalu rentang halaman hari itu, lalu daftar sesi yang masing-masing tampil
/// sebagai **timeline**: titik + garis waktu di kiri, isi di kanan. Timeline
/// dipilih karena yang ditampilkan memang urutan kejadian — bukan kumpulan
/// field — sehingga mata bisa menelusurinya dari atas ke bawah.
class _SelectedDayDetail extends StatelessWidget {
  const _SelectedDayDetail({required this.day, required this.point});

  final KhatamArchiveDay day;
  final KhatamDailyPoint point;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final date = DateFormat(
      'EEEE, d MMMM yyyy',
      'id_ID',
    ).format(day.scheduledDate);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space3,
        QurafySpacing.space4,
        QurafySpacing.space4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Identitas hari ────────────────────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DayBadge(dayNumber: day.dayNumber),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      date,
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                        height: 1.2,
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 1.0),
                    Text(
                      '${point.minutesRead} menit · ${point.sessionCount} sesi',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),

          // ── Rentang halaman hari itu ──────────────────────────────────
          // Selalu tampil: ini ringkasan jadwal hari tersebut.
          _DayRangeStrip(day: day),
          const SizedBox(height: QurafySpacing.space3),

          // ── Sesi sebagai timeline ────────────────────────────────────
          if (day.sessions.isEmpty)
            Text(
              'Tidak ada sesi membaca yang tercatat untuk hari ini.',
              style: typography.caption.copyWith(color: colors.muted),
            )
          else
            for (var i = 0; i < day.sessions.length; i++)
              // Refleksi menempel di level **hari**, jadi ia digambar di dalam
              // baris sesi terakhir: di situlah ia ditulis — begitu bacaan
              // hari itu selesai. Bila hari tidak punya sesi sama sekali,
              // refleksinya tetap ditampilkan di bawah (lihat blok setelah
              // daftar sesi).
              _SessionTimelineRow(
                session: day.sessions[i],
                isFirst: i == 0,
                isLast: i == day.sessions.length - 1,
                showJourney: day.sessions.length > 1,
                reflection: i == day.sessions.length - 1
                    ? day.reflection
                    : null,
              ),

          // Hari tanpa sesi tetapi punya refleksi: tampilkan tanpa timeline.
          if (day.sessions.isEmpty)
            if (day.reflection case final reflection?) ...[
              const SizedBox(height: QurafySpacing.space3),
              _ReflectionStrip(reflection: reflection),
            ],
        ],
      ),
    );
  }
}

/// Tadabbur satu hari: mood (plaintext) + penanda bahwa badan refleksi
/// tersimpan terenkripsi.
///
/// Badan refleksi **tidak** ditampilkan di sini — `encryptedContent` masih
/// ciphertext dan membukanya butuh kunci di sisi klien. Yang jujur ditampilkan
/// hanya mood dan keberadaan catatannya.
class _ReflectionStrip extends StatelessWidget {
  const _ReflectionStrip({required this.reflection});

  final ScheduleReflection reflection;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final time = reflection.createdAt == null
        ? null
        : DateFormat('HH:mm').format(reflection.createdAt!.toLocal());

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space3,
        vertical: 9.0,
      ),
      decoration: BoxDecoration(
        color: colors.edgeSoft.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
      ),
      child: Row(
        children: [
          Text(reflection.feelingEmoji, style: const TextStyle(fontSize: 15.0)),
          const SizedBox(width: QurafySpacing.space2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tadabbur',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 3.0),
                Text(
                  reflection.feelingLabel.isEmpty
                      ? 'Tanpa keterangan perasaan'
                      : reflection.feelingLabel,
                  style: typography.caption.copyWith(
                    color: colors.ink,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (time != null)
            Text(
              time,
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 10.5,
              ),
            ),
        ],
      ),
    );
  }
}

/// Badge hari: kotak kecil berisi "HARI" + nomor besar.
///
/// Sengaja netral abu-abu, bukan hijau aksen. Panel ini sudah punya penanda
/// hijau di tempat yang lebih penting — batang grafik dan baris sesi — dan
/// menambah satu blok hijau lagi di sini membuat halaman terasa ramai aksen.
class _DayBadge extends StatelessWidget {
  const _DayBadge({required this.dayNumber});

  final int dayNumber;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: 42.0,
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(10.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'HARI',
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 2.0),
          Text(
            '$dayNumber',
            style: typography.heading.copyWith(
              color: colors.body,
              fontSize: 17.0,
              fontWeight: FontWeight.w700,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

/// Rentang halaman satu hari, disajikan sebagai dua ujung yang dihubungkan
/// tanda panah: "Hal. 12 — Al-Baqarah: 45  →  Hal. 18 — Al-Baqarah: 51".
class _DayRangeStrip extends StatelessWidget {
  const _DayRangeStrip({required this.day});

  final KhatamArchiveDay day;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final start = _PositionSummary.of(day.startPosition);
    final end = day.endPosition == null
        ? null
        : _PositionSummary.of(day.endPosition!);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space3,
        vertical: 8.0,
      ),
      decoration: BoxDecoration(
        color: colors.edgeSoft.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
      ),
      child: Row(
        children: [
          Expanded(
            child: _RangeEnd(label: 'Dari', summary: start),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space2,
            ),
            child: Icon(
              LucideIcons.arrowRight,
              size: 14.0,
              color: colors.faint,
            ),
          ),
          Expanded(
            child: end == null
                ? Text(
                    'Tidak tercatat',
                    textAlign: TextAlign.end,
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 11.0,
                    ),
                  )
                : _RangeEnd(label: 'Sampai', summary: end, alignEnd: true),
          ),
        ],
      ),
    );
  }
}

/// Satu ujung rentang: label kecil di atas, lalu surah:ayat + halaman.
class _RangeEnd extends StatelessWidget {
  const _RangeEnd({
    required this.label,
    required this.summary,
    this.alignEnd = false,
  });

  final String label;
  final _PositionSummary summary;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
            height: 1.0,
          ),
        ),
        const SizedBox(height: 3.0),
        Text(
          summary.surahVerse,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: typography.caption.copyWith(
            color: colors.ink,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (summary.page > 0) ...[
          const SizedBox(height: 1.0),
          Text(
            summary.pageOnly,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 10.5,
            ),
          ),
        ],
      ],
    );
  }
}

/// Satu sesi dalam bentuk baris timeline.
///
/// Kolom kiri: titik (penanda awal) dan garis penghubung ke sesi berikutnya.
/// Kolom kanan: jam, durasi, lalu posisi mulai & selesai. Garis tidak
/// digambar pada sesi terakhir supaya timeline terasa selesai di situ.
class _SessionTimelineRow extends StatelessWidget {
  const _SessionTimelineRow({
    required this.session,
    required this.isFirst,
    required this.isLast,
    this.reflection,
    this.showJourney = true,
  });

  final KhatamArchiveSession session;
  final bool isFirst;
  final bool isLast;

  /// Tadabbur hari ini — ditampilkan di dalam baris sesi terakhir hari itu.
  final ScheduleReflection? reflection;

  /// Tampilkan baris "Hal. 12 · Al-Baqarah: 45 → Hal. 18 · Al-Baqarah: 51".
  /// Dimatikan saat hari itu hanya punya satu sesi (rentangnya sudah sama
  /// dengan jadwal), supaya panel tidak mengulang informasi yang sama.
  final bool showJourney;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final startTime = DateFormat('HH:mm').format(session.startedAt.toLocal());
    final endTime = session.endedAt == null
        ? null
        : DateFormat('HH:mm').format(session.endedAt!.toLocal());
    // Server sudah membulatkan menit; klien hanya menampilkan. Sesi tanpa
    // durasi (`omitempty`) dibedakan dari sesi berdurasi nol.
    final sessionDuration = session.duration;
    final duration = sessionDuration == null
        ? 'durasi tidak tercatat'
        : '${sessionDuration.minutes} menit';

    final start = _PositionSummary.of(session.startPosition);
    final end = session.endPosition == null
        ? null
        : _PositionSummary.of(session.endPosition!);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Rel timeline ──────────────────────────────────────────
          SizedBox(
            width: 16.0,
            child: Column(
              children: [
                const SizedBox(height: 5.0),
                Container(
                  width: 7.0,
                  height: 7.0,
                  decoration: BoxDecoration(
                    color: isFirst ? colors.accent : colors.faint,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.0,
                      margin: const EdgeInsets.symmetric(vertical: 3.0),
                      color: colors.edgeSoft,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),

          // ── Isi sesi ──────────────────────────────────────────────
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0.0 : 14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Baris tunggal: jam · durasi · window ──────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        endTime == null ? startTime : '$startTime – $endTime',
                        style: typography.caption.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.0,
                        ),
                      ),
                      if (session.prayerWindow case final window?) ...[
                        const SizedBox(width: 5.0),
                        Text(
                          '·',
                          style: typography.caption.copyWith(
                            color: colors.faint,
                            fontSize: 12.0,
                          ),
                        ),
                        const SizedBox(width: 5.0),
                        Text(
                          _prayerWindowLabel(window),
                          style: typography.caption.copyWith(
                            // Netral, bukan hijau: hijau di panel ini sudah
                            // dipakai batang grafik. Window sholat cukup
                            // keterangan biasa.
                            color: colors.muted,
                            fontWeight: FontWeight.w600,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                      const SizedBox(width: QurafySpacing.space2),
                      Expanded(
                        child: Text(
                          duration,
                          textAlign: TextAlign.end,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 11.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  // Rentang surah per sesi hanya perlu saat ada beberapa
                  // sesi. Dengan satu sesi isinya sama persis dengan pill
                  // "Dari → Sampai" di atas, jadi cukup ditulis sekali.
                  if (showJourney) ...[
                    const SizedBox(height: 3.0),
                    _SessionJourneyLine(start: start, end: end),
                  ],
                  if (reflection case final reflection?) ...[
                    const SizedBox(height: 6.0),
                    _ReflectionStrip(reflection: reflection),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Label pendek window sholat: "Subuh", "Isya", dan seterusnya.
///
/// Ditulis sebagai teks biasa di dalam baris jam, bukan badge berwarna: panel
/// ini sudah punya cukup penanda, dan chip membuat satu baris terasa ramai.
String _prayerWindowLabel(String window) {
  const labels = <String, String>{
    'subuh': 'Subuh',
    'dhuha': 'Dhuha',
    'dzuhur': 'Dzuhur',
    'ashar': 'Ashar',
    'maghrib': 'Maghrib',
    'isya': 'Isya',
    'night': 'Malam',
  };
  return labels[window] ?? window;
}

/// Baris posisi satu sesi: "Hal. 12 · Al-Baqarah: 45 → Hal. 18 · Al-Baqarah: 51".
///
/// Ditulis mengalir (bukan dua kolom label) karena isinya pendek dan yang
/// penting adalah arah perpindahannya.
class _SessionJourneyLine extends StatelessWidget {
  const _SessionJourneyLine({required this.start, required this.end});

  final _PositionSummary start;
  final _PositionSummary? end;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final bodyStyle = typography.caption.copyWith(
      color: colors.body,
      fontSize: 11.5,
      height: 1.35,
    );
    final mutedStyle = typography.caption.copyWith(
      color: colors.faint,
      fontSize: 11.5,
      height: 1.35,
    );

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: start.short, style: bodyStyle),
          if (end == null)
            TextSpan(text: ' → tidak tercatat', style: mutedStyle)
          else ...[
            TextSpan(text: '  →  ', style: mutedStyle),
            TextSpan(text: end!.short, style: bodyStyle),
          ],
        ],
      ),
    );
  }
}

/// Ringkasan sebuah [Position] siap tampil: surah, ayat, juz, halaman.
///
/// Satu tempat untuk membaca field posisi, supaya semua bagian rincian
/// menampilkan gabungan yang sama.
class _PositionSummary {
  final int page;
  final int surah;
  final int verse;
  final int juz;
  final String surahNameId;
  final String surahNameArabic;

  const _PositionSummary({
    required this.page,
    required this.surah,
    required this.verse,
    required this.juz,
    required this.surahNameId,
    required this.surahNameArabic,
  });

  factory _PositionSummary.of(Position position) => _PositionSummary(
    page: position.page,
    surah: position.surah,
    verse: position.verse,
    juz: position.juz,
    surahNameId: position.surahNameId,
    surahNameArabic: position.surahNameArabic,
  );

  bool get hasSurah => surahNameId.isNotEmpty || surah > 0;

  /// Nama surah terlengkap yang tersedia: nama latin, lalu nomor surah, lalu
  /// nama Arab sebagai upaya terakhir.
  String get surahLabel {
    if (surahNameId.isNotEmpty) return surahNameId;
    if (surah > 0) return 'Surah $surah';
    if (surahNameArabic.isNotEmpty) return surahNameArabic;
    return 'Surah tidak tercatat';
  }

  /// Nama surah + ayat, mis. "Al-Baqarah: 45".
  String get surahVerse {
    if (verse > 0) return '$surahLabel: $verse';
    return surahLabel;
  }

  /// Halaman saja, mis. "Hal. 12 · Juz 3".
  String get pageOnly {
    final parts = <String>[];
    if (page > 0) parts.add('Hal. $page');
    if (juz > 0) parts.add('Juz $juz');
    return parts.join(' · ');
  }

  /// Satu baris pendek untuk rentang: "Hal. 12 · Al-Baqarah: 45".
  String get short {
    final parts = <String>[];
    if (page > 0) parts.add('Hal. $page');
    if (hasSurah) parts.add(surahVerse);
    return parts.isEmpty ? 'Posisi tidak tercatat' : parts.join(' · ');
  }
}
