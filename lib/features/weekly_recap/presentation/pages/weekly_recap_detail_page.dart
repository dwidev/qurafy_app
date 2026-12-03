import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/failure_copy.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/reading_duration.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/inputs/qf_field_surface.dart';
import '../../../../core/widgets/chips/qf_chip.dart';
import '../../../../core/widgets/inputs/qf_number_badge.dart';
import '../../../../core/widgets/qf_skeleton.dart';
import '../../../analytics/presentation/widgets/analytics_section_card.dart';
import '../../../analytics/presentation/widgets/reading_bar_chart.dart';
import '../../domain/entities/weekly_recap.dart';
import '../../domain/entities/weekly_recap_helpers.dart';
import '../cubit/weekly_recap_cubit.dart';
import '../cubit/weekly_recap_state.dart';

/// Label progres hari ("Hari 1 dari 30") dalam bahasa aktif.
String _dayProgressLabel(BuildContext context, WeeklyDaySchedule? schedule) {
  final number = schedule?.dayNumber;
  final total = schedule?.totalDays;
  if (schedule == null || schedule.isGroup || number == null || total == null) {
    return '';
  }
  return context.l10n.recapDayProgress(number, total);
}

/// Halaman rekap mingguan — laporan lengkap satu pekan yang sudah lewat.
///
/// ## Satu bahasa dengan halaman Statistik
///
/// Halaman ini memakai **komponen yang sama** dengan halaman Analitik
/// ([AnalyticsSectionCard], [AnalyticsCardHeading], [AnalyticsMetricGrid],
/// [AnalyticsCardRule], [ReadingBarChart]) alih-alih menyusun kartu sendiri.
/// Alasannya bukan sekadar selera: kedua halaman menjawab pertanyaan yang
/// sama — "bagaimana bacaan saya di rentang waktu ini?" — dan pengguna
/// berpindah di antara keduanya. Bila bentuk kartunya berbeda, angkanya
/// terasa seperti berasal dari dua aplikasi berbeda.
///
/// Urutan baca mengikuti hierarki yang sama dengan tab Mingguan di Statistik:
///
/// 1. **Hero** — satu angka utama (menit baca), selisih pekan lalu, lalu grid
///    metrik berisi seluruh angka pendukung.
/// 2. **Grafik batang** — tujuh hari, bisa diketuk untuk melihat rincian hari.
/// 3. **Rincian harian** — kartu per hari: status, halaman, posisi, sesi, dan
///    refleksi.
///
/// ## Kenapa rincian harian jadi kartu, bukan baris
///
/// Sebelumnya tujuh hari dijejalkan ke dalam satu kartu bertumpuk garis. Itu
/// hemat ruang, tetapi setiap hari membawa cukup banyak keterangan (status,
/// menit, halaman, rentang surah Latin + Arab, nomor hari plan, sesi, dan
/// refleksi) sehingga baris-barisnya saling menempel dan sulit dipindai.
/// Sebagai kartu, tiap hari punya permukaannya sendiri — sama seperti tile
/// riwayat sesi di Statistik — dan daftarnya terbaca sebagai kumpulan hari,
/// bukan tabel padat.
///
/// Seluruh data kontrak §8.3 ditampilkan; tidak ada angka yang dibuang demi
/// kerapian. Yang dijaga bukan jumlah informasi, melainkan hierarkinya: angka
/// utama besar, pendukung kecil, keterangan panjang redup.
class WeeklyRecapDetailPage extends StatelessWidget {
  final String? weekStart;

  const WeeklyRecapDetailPage({super.key, this.weekStart});

  @override
  Widget build(BuildContext context) {
    final effectiveWeekStart =
        weekStart ?? formatWeekStart(previousWeekStart(DateTime.now()));

    return BlocProvider(
      create: (context) =>
          getIt<WeeklyRecapCubit>()..load(weekStart: effectiveWeekStart),
      child: _WeeklyRecapDetailView(weekStart: effectiveWeekStart),
    );
  }
}

class _WeeklyRecapDetailView extends StatefulWidget {
  final String weekStart;

  const _WeeklyRecapDetailView({required this.weekStart});

  @override
  State<_WeeklyRecapDetailView> createState() => _WeeklyRecapDetailViewState();
}

class _WeeklyRecapDetailViewState extends State<_WeeklyRecapDetailView> {
  /// Indeks batang grafik yang sedang diketuk pengguna.
  ///
  /// `null` = tak ada yang dipilih. Disimpan di halaman (bukan di dalam
  /// grafik) karena rinciannya dirender sebagai slot `detail` milik kartu
  /// grafik — pola yang sama dengan halaman Statistik, sehingga batang yang
  /// diketuk langsung membuka rincian hari itu di bawah grafik.
  int? _selectedBarIndex;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final weekStart = widget.weekStart;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          context.l10n.recapPageTitle,
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: SafeArea(
        child: BlocBuilder<WeeklyRecapCubit, WeeklyRecapState>(
          builder: (context, state) {
            if (state is WeeklyRecapLoading || state is WeeklyRecapInitial) {
              return const SingleChildScrollView(
                padding: _pagePadding,
                child: _RecapSkeleton(),
              );
            }

            if (state is WeeklyRecapError) {
              if (state.code == weeklyRecapProRequiredCode) {
                return _ProRequiredView(
                  onRetry: () => context.read<WeeklyRecapCubit>().load(
                    weekStart: weekStart,
                  ),
                );
              }
              return _ErrorView(
                message: localizedFailureMessage(
                  context,
                  code: state.code,
                  message: state.message,
                ),
                onRetry: () =>
                    context.read<WeeklyRecapCubit>().load(weekStart: weekStart),
              );
            }

            final WeeklyRecap? recap = switch (state) {
              WeeklyRecapLoaded(:final recap) => recap,
              WeeklyRecapEmpty(:final recap) => recap,
              _ => null,
            };

            if (recap == null) return const SizedBox.shrink();

            if (recap.isEmpty) {
              return SingleChildScrollView(
                padding: _pagePadding,
                child: _EmptyWeekView(weekLabel: recap.weekLabel),
              );
            }

            return SingleChildScrollView(
              padding: _pagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RecapHeroCard(recap: recap),
                  const SizedBox(height: QurafySpacing.space5),
                  // Grafik berdiri sendiri tanpa judul di atasnya: ia sudah
                  // terbaca sebagai grafik tujuh hari dari label harinya
                  // sendiri, dan hero di atasnya sudah menyebut konteks
                  // pekannya. Judul "Pola pekan" hanya mengulang.
                  //
                  // Ketukan pada batang membuka rincian hari itu **di dalam**
                  // kartu grafik (slot `detail`), satu permukaan dan satu alur
                  // baca — persis perilaku grafik di halaman Statistik.
                  _WeeklyBarChart(
                    days: recap.dailyBreakdown,
                    selectedIndex: _selectedBarIndex,
                    onBarTap: (i) => setState(() {
                      // Ketuk batang yang sama sekali lagi untuk menutup
                      // rincian — satu-satunya cara menutup tanpa tombol.
                      _selectedBarIndex = _selectedBarIndex == i ? null : i;
                    }),
                  ),
                  const SizedBox(height: QurafySpacing.space5),
                  QfSectionLabel(context.l10n.recapDailyBreakdownTitle),
                  const SizedBox(height: QurafySpacing.space2),
                  for (final day in recap.dailyBreakdown) ...[
                    _DayCard(day: day),
                    const SizedBox(height: QurafySpacing.space2),
                  ],
                  const SizedBox(height: QurafySpacing.space4),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Padding isi halaman — identik dengan halaman Statistik supaya kedua
  /// layar punya tepi yang sama saat berpindah tab.
  static const EdgeInsets _pagePadding = EdgeInsets.symmetric(
    horizontal: QurafySpacing.space4,
    vertical: QurafySpacing.space2,
  );
}

// ── Hero ───────────────────────────────────────────────────────────────────

/// Kartu puncak: menit baca pekan itu, selisih terhadap pekan sebelumnya,
/// lalu seluruh angka pendukung dalam grid metrik dua kolom.
///
/// Angka utama memakai huruf suara (Lora) 42px seperti hero di halaman
/// Statistik dan kartu arsip khatam. Satu-satunya warna di kartu ini adalah
/// indikator selisih — halaman rekap, seperti Statistik, memang monokrom.
class _RecapHeroCard extends StatelessWidget {
  final WeeklyRecap recap;

  const _RecapHeroCard({required this.recap});

  /// Pecahan hari yang benar-benar ada bacanya.
  ///
  /// Dibaca dari `activeDays` server, bukan dihitung dari `dailyBreakdown`.
  ///
  /// Server menghitungnya sebagai hari yang punya bacaan **yang lolos ambang
  /// 60 detik per scope**; hari yang seluruhnya di bawah itu diperlakukan sama
  /// seperti hari tanpa bacaan (contract §8.3). Menghitung ulang di klien hanya
  /// menciptakan definisi kedua yang bisa berbeda dari headline backend.
  int get _activeDays => recap.activeDays;

  /// Rata-rata menit per hari aktif.
  ///
  /// Angka dasarnya `totalReading.minutes` — sudah dibulatkan server. Klien
  /// hanya membagi dengan jumlah hari aktif; ia tidak mengonversi detik
  /// menjadi menit sendiri. `—` bila tak ada hari aktif.
  String _averagePerActiveDay(BuildContext context) {
    final active = _activeDays;
    if (active == 0) return '—';
    return context.l10n.recapMinutesAvg(
      (recap.totalReading.minutes / active).round(),
    );
  }

  /// Persentase hari yang targetnya tercapai, dari hari **yang punya bacaan**.
  /// Bila tak ada hari aktif, kartunya menampilkan `—` alih-alih `0%` yang
  /// terbaca seperti kegagalan.
  String get _targetRate {
    final active = _activeDays;
    if (active == 0) return '—';
    return '${(recap.targetMetDays / active * 100).round()}%';
  }

  List<AnalyticsMetric> _metrics(BuildContext context) {
    final l10n = context.l10n;
    return [
      AnalyticsMetric(
        label: l10n.recapMetricPagesRead,
        value: '${recap.totalPagesRead}',
      ),
      AnalyticsMetric(
        label: l10n.recapMetricActiveDays,
        value: l10n.recapActiveDaysValue(_activeDays),
      ),
      AnalyticsMetric(
        label: l10n.recapMetricTargetsMet,
        value: '${recap.targetMetDays}',
      ),
      AnalyticsMetric(
        label: l10n.recapMetricAvgPerDay,
        value: _averagePerActiveDay(context),
      ),
      AnalyticsMetric(label: l10n.recapMetricTargetRate, value: _targetRate),
      AnalyticsMetric(
        label: l10n.recapMetricMissedDays,
        value: '${recap.missedDays + recap.pausedDays}',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return AnalyticsSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Identitas pekan ────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: Text(
                  recap.weekLabel,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.0,
                    letterSpacing: 0.2,
                    height: 1.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              QfChip(
                label: l10n.recapActiveDaysChip(_activeDays),
                // Hijau hanya bila ketujuh hari terisi — satu-satunya keadaan
                // yang layak disorot; selebihnya netral seperti Statistik.
                variant: _activeDays >= 7
                    ? QfChipVariant.completed
                    : QfChipVariant.neutral,
                shape: QfChipShape.square,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ── Angka utama ────────────────────────────────────────────────
          // Angka boleh menyusut (FittedBox) sementara satuan tetap utuh:
          // pekan yang sangat aktif bisa menyentuh ratusan menit, dan angka
          // Lora 42px selebar itu akan mendorong satuan keluar dari kartu.
          // Yang tidak boleh hilang justru satuannya — tanpa "menit baca",
          // angka besar itu tidak berarti apa-apa.
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${recap.totalReading.minutes}',
                    maxLines: 1,
                    style: typography.fontVoice.copyWith(
                      fontSize: 42.0,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                      height: 1.0,
                      letterSpacing: -0.8,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6.0),
                child: Text(
                  l10n.recapMinutesReadUnit,
                  style: typography.body.copyWith(
                    fontSize: 15.0,
                    color: colors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.recapHeroSubtitle,
            style: typography.body.copyWith(
              fontSize: 13.0,
              height: 1.5,
              color: colors.muted,
            ),
          ),

          // ── Pecahan personal vs Khatam Bareng ─────────────────────────
          // Angka besar di atas adalah gabungan keduanya. Tanpa pecahan ini,
          // pengguna tidak tahu berapa yang dibaca sendiri dan berapa yang
          // terbaca bersama grup — pertanyaan yang sama dijawab rincian
          // batang di halaman Statistik.
          //
          // Baris ini hanya muncul bila pekan itu memang punya bacaan grup;
          // pekan personal murni tidak perlu dipecah menjadi satu angka.
          if (recap.hasGroupReading) ...[
            const SizedBox(height: 12),
            Container(height: 1.0, color: colors.edgeSoft),
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _WeekSegment(
                      label: l10n.recapPersonalLabel,
                      duration: recap.totalPersonalReading,
                      pages: recap.totalPersonalPages,
                    ),
                  ),
                  Container(
                    width: 1.0,
                    margin: const EdgeInsets.symmetric(horizontal: 14.0),
                    color: colors.edgeSoft,
                  ),
                  Expanded(
                    child: _WeekSegment(
                      label: l10n.recapGroupLabel,
                      duration: recap.totalGroupReading,
                      pages: recap.totalGroupPages,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // ── Plan yang menandai pekan itu ──────────────────────────────
          if ((recap.planName ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            QfChip(
              label: recap.planName!.trim(),
              variant: QfChipVariant.neutral,
              shape: QfChipShape.pill,
              icon: const Icon(LucideIcons.target, size: 11),
            ),
          ],

          // ── Rentang surah pekan ───────────────────────────────────────
          if (recap.weekSurahRangeLabel.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(LucideIcons.bookOpenText, size: 13, color: colors.faint),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    recap.weekSurahRangeLabel,
                    style: typography.caption.copyWith(
                      color: colors.body,
                      fontSize: 12.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (recap.weekSurahRangeLabelAr.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Text(
                    recap.weekSurahRangeLabelAr,
                    textDirection: TextDirection.rtl,
                    style: typography.arabic.copyWith(
                      color: colors.muted,
                      fontSize: 20.0,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ],

          // ── Grid metrik ───────────────────────────────────────────────
          const AnalyticsCardRule(),
          AnalyticsMetricGrid(metrics: _metrics(context)),
          const AnalyticsCardRule(verticalPadding: 0),
        ],
      ),
    );
  }
}

// ── Grafik ─────────────────────────────────────────────────────────────────

/// Grafik batang vertikal menit baca tujuh hari, memakai [ReadingBarChart]
/// yang sama dengan halaman Analitik — jadi bahasanya konsisten: batang naik
/// ke atas, angka menit di puncaknya, nama hari di bawah.
///
/// Rekap §8.3 tidak mengirim target menit harian, jadi [ReadingBarChart] dipakai
/// **tanpa** `targetMinutes` — tidak ada garis target yang dikarang. `isToday`
/// juga tak pernah diisi: pekan rekap sudah lewat seluruhnya, tidak ada hari
/// yang berstatus "hari ini" di dalamnya.
///
/// `showHeader: false` karena grafiknya berdiri langsung di bawah hero —
/// judul "Aktivitas minggu ini" hanya akan mengulang konteks yang sama.
///
/// ## Batang bisa diketuk
///
/// [onBarTap] diteruskan ke [ReadingBarChart], yang membungkus **seluruh slot**
/// tiap hari (label menit, batang, dan nama hari) dengan `GestureDetector`.
/// Jadi ketukan pada angka "25m" atau huruf "Sen" ikut memilih hari itu —
/// bukan hanya area batang yang sempit. Hari yang dipilih ditandai lewat
/// [selectedIndex]: batangnya berwarna penuh sementara yang lain diredupkan,
/// dan rinciannya muncul di slot `detail` di dalam kartu yang sama.
class _WeeklyBarChart extends StatelessWidget {
  final List<WeeklyDayBreakdown> days;
  final int? selectedIndex;
  final ValueChanged<int>? onBarTap;

  const _WeeklyBarChart({
    required this.days,
    this.selectedIndex,
    this.onBarTap,
  });

  @override
  Widget build(BuildContext context) {
    final points = [
      for (final day in days)
        DailyReadingPoint(
          dayLabel: day.dayName,
          // **Personal saja.** `ReadingBarChart` sendiri yang menambahkan
          // `groupMinutes` saat menggambar (`_displayAt` = menit titik +
          // menit grup). Mengoper total di sini akan menghitung segmen grup
          // dua kali dan membuat batang terlalu tinggi.
          minutesRead: day.durationMinutes,
          isTargetMet: day.isTargetMet,
        ),
    ];

    // Menit grup per hari, paralel dengan `points`.
    //
    // Sengaja `null` bila pekan itu tidak punya bacaan grup sama sekali:
    // `ReadingBarChart` menampilkan legenda "Pribadi / Grup" begitu
    // `groupMinutes` tidak null, dan legenda yang menyebut grup pada pekan
    // personal murni hanya membingungkan.
    final hasGroup = days.any((day) => day.hasGroupReading);
    final groupMinutes = hasGroup
        ? [for (final day in days) day.groupMinutes]
        : null;

    // `selectedIndex` hanya bermakna bila indeksnya masih menunjuk hari yang
    // ada. Jumlah hari seharusnya selalu tujuh, tetapi menjaga di sini murah
    // dan mencegah rincian menampilkan hari yang salah bila data berubah.
    final index = selectedIndex;
    final validIndex = index != null && index >= 0 && index < days.length
        ? index
        : null;

    return ReadingBarChart(
      points: points,
      showHeader: false,
      groupMinutes: groupMinutes,
      selectedIndex: validIndex,
      onBarTap: onBarTap,
      detail: validIndex == null
          ? null
          : _DayChartDetail(day: days[validIndex]),
    );
  }
}

/// Rincian ringkas hari yang batangnya diketuk, dirender **di dalam** kartu
/// grafik.
///
/// Bukan kartu: latar, sudut, dan bayangan sudah disediakan [ReadingBarChart].
/// Isinya sengaja hanya yang bisa dibaca sekilas — tanggal lengkap, status,
/// menit & halaman, rentang bacaan, dan jumlah sesi. Rincian penuh hari itu
/// (termasuk refleksi) tetap ada di kartu "Rincian harian" di bawah, sehingga
/// panel ini tidak menduplikasi seluruh isi kartu tersebut.
class _DayChartDetail extends StatelessWidget {
  final WeeklyDayBreakdown day;

  const _DayChartDetail({required this.day});

  /// Tanggal lengkap ("Senin, 28 September 2026") dari `date` ISO `yyyy-mm-dd`.
  ///
  /// Dihitung dari string, bukan `DateTime.parse` yang menerima zona waktu:
  /// nilai `date` di kontrak adalah tanggal kalender, dan mem-parse-nya sebagai
  /// UTC bisa menggeser hari saat dikonversi ke lokal.
  String _dateLabel(BuildContext context) {
    final parts = day.date.split('-');
    if (parts.length != 3) return day.dayName;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final dayOfMonth = int.tryParse(parts[2]);
    if (year == null ||
        month == null ||
        dayOfMonth == null ||
        month < 1 ||
        month > 12) {
      return day.dayName;
    }
    final locale = Localizations.localeOf(context).toString();
    return DateFormat.yMMMMEEEEd(locale)
        .format(DateTime(year, month, dayOfMonth));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    // `hasReading` diturunkan dari entri `schedules[]` hari itu. Server sudah
    // menerapkan ambang 60 detik per scope (contract §8.3), jadi entri yang
    // sampai ke klien berarti bacaan nyata — tidak perlu menakar ambang lagi.
    final hasReading = day.hasReading;

    // Ringkasan ini menyebut satu rentang saja, jadi ia memakai jadwal
    // personal (bila ada) — jadwal grup punya blok rinciannya sendiri di
    // kartu hari. Hari yang hanya dibaca lewat grup jatuh ke entri grup.
    //
    // Memakai `personalSchedule`/`groupSchedule` (bukan `firstWhere` berantai)
    // agar tipenya tetap `WeeklyDaySchedule` dan bebas masalah `orElse`.
    final visible = day.visibleSchedules;
    final headlineSchedule = day.personalSchedule ?? day.groupSchedule;
    final surahRange = headlineSchedule?.formattedVerseRange ?? '';
    final surahRangeAr = headlineSchedule?.formattedArabicRange ?? '';
    final dayProgress = _dayProgressLabel(context, headlineSchedule);
    final totalSessionCount = visible.fold<int>(
      0,
      (sum, s) =>
          sum + (s.sessionCount > 0 ? s.sessionCount : s.sessions.length),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Tanggal + status ──────────────────────────────────────────
        Row(
          children: [
            Icon(LucideIcons.calendarDays, size: 13.0, color: colors.faint),
            const SizedBox(width: 6.0),
            Expanded(
              child: Text(
                _dateLabel(context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.5,
                  letterSpacing: 0.1,
                ),
              ),
            ),
            const SizedBox(width: 6.0),
            _StatusTag(status: day.status),
          ],
        ),
        const SizedBox(height: 10.0),

        // ── Angka harian ─────────────────────────────────────────────
        // Hari bisa berisi bacaan personal, Khatam Bareng, atau keduanya.
        // Menampilkan satu angka gabungan menyembunyikan asal menitnya —
        // persis masalah yang dipecahkan rincian batang di halaman Statistik.
        // Karena itu bentuknya disamakan: dua kolom berdampingan dengan garis
        // rambut di antaranya, dan kolom dengan menit lebih banyak ditebalkan.
        //
        // Segmen grup hanya muncul bila hari itu memang punya bacaan grup;
        // hari personal murni tampil sebagai satu angka seperti sebelumnya.
        if (day.hasGroupReading)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _DaySegment(
                    label: l10n.recapPersonalLabel,
                    minutes: day.durationMinutes,
                    pages: day.pagesRead,
                    emphasized: day.durationMinutes >= day.groupMinutes,
                  ),
                ),
                Container(
                  width: 1.0,
                  margin: const EdgeInsets.symmetric(horizontal: 14.0),
                  color: colors.edgeSoft,
                ),
                Expanded(
                  child: _DaySegment(
                    label: l10n.recapGroupLabel,
                    minutes: day.groupMinutes,
                    pages: day.groupPagesRead,
                    emphasized: day.groupMinutes > day.durationMinutes,
                  ),
                ),
              ],
            ),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${day.durationMinutes}',
                style: typography.body.copyWith(
                  color: hasReading ? colors.ink : colors.faint,
                  fontSize: 20.0,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(width: 3.0),
              Text(
                l10n.recapMinutesUnit,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 10.5,
                ),
              ),
              const SizedBox(width: 10.0),
              Text(
                '${day.pagesRead}',
                style: typography.body.copyWith(
                  color: hasReading ? colors.ink : colors.faint,
                  fontSize: 20.0,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(width: 3.0),
              Expanded(
                child: Text(
                  l10n.recapPagesUnit,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 10.5,
                  ),
                ),
              ),
              if (totalSessionCount > 1)
                Text(
                  l10n.recapSessionsCount(totalSessionCount),
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 10.5,
                  ),
                ),
            ],
          ),

        // ── Posisi bacaan ────────────────────────────────────────────
        if (surahRange.isNotEmpty) ...[
          const SizedBox(height: 6.0),
          Row(
            children: [
              Expanded(
                child: Text(
                  surahRange,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.0,
                  ),
                ),
              ),
              if (surahRangeAr.isNotEmpty) ...[
                const SizedBox(width: 8.0),
                Text(
                  surahRangeAr,
                  textDirection: TextDirection.rtl,
                  style: typography.arabic.copyWith(
                    color: colors.faint,
                    fontSize: 18.0,
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),
        ],
        if (dayProgress.isNotEmpty) ...[
          const SizedBox(height: 2.0),
          Text(
            dayProgress,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 10.5,
            ),
          ),
        ],
      ],
    );
  }
}

// ── Rincian harian ─────────────────────────────────────────────────────────

/// Satu hari sebagai satu kartu.
///
/// Isinya mengikuti urutan kepentingan: **status** (chip) dan **angka harian**
/// (menit · halaman) lebih dulu, lalu posisi bacaan Latin + Arab, keterangan
/// plan, sesi, dan refleksi. Semua bagian opsional hilang sendiri saat
/// datanya tidak dikirim server, sehingga kartu hari libur tetap ringkas.
class _DayCard extends StatelessWidget {
  final WeeklyDayBreakdown day;

  const _DayCard({required this.day});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    // Angka ringkas di header adalah **total hari**, bukan personal saja:
    // hari yang hanya dibaca lewat Khatam Bareng akan tampil "0 menit ·
    // 0 halaman" padahal ada bacaannya.
    final meta = [
      l10n.recapMinutesCount(day.totalMinutes),
      l10n.recapPagesCount(day.totalPages),
      if (day.status == WeeklyDayStatus.completed && !day.isTargetMet)
        l10n.recapBelowTarget,
    ].join(' · ');

    return QfSurfaceCard(
      radius: 16.0,
      // Padding sama dengan [AnalyticsSectionCard] (16, 15, 16, 14) supaya
      // isi kartu di halaman ini punya tepi yang persis sama dengan kartu di
      // halaman Statistik — kedua layar dibuka bergantian, dan tepi yang
      // bergeser beberapa piksel terasa sebagai lompatan.
      padding: const EdgeInsets.fromLTRB(16.0, 15.0, 16.0, 14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Judul hari + status ─────────────────────────────────────
          Row(
            children: [
              // Tanggal sebagai badge nomor kecil: pengganti ikon, dan
              // langsung memberi konteks tanggal tanpa harus membaca teks.
              //
              // Warnanya netral untuk semua hari — termasuk hari yang ada
              // bacanya. Hijau di sini akan bersaing dengan chip status di
              // kanan, padahal status itulah yang menyatakan hasil harinya;
              // tanggal hanya jangkar waktu, bukan penilaian.
              QfNumberBadge(
                label: day.date.split('-').last,
                size: 32.0,
                radius: 10.0,
                fontSize: 13.0,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      day.dayName,
                      style: typography.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                        fontSize: 13.5,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusTag(status: day.status),
            ],
          ),

          // ── Jadwal hari itu ────────────────────────────────────────
          // Satu blok per jadwal (`schedules[]`): hari yang dibaca personal
          // dan ikut Khatam Bareng punya dua blok terpisah, masing-masing
          // dengan plan, rentang, sesi, dan refleksinya sendiri.
          //
          // Identitas plan sengaja tinggal di dalam blok, bukan di atas kartu:
          // menaruhnya di level hari membuat aktivitas grup tampak bagian dari
          // plan personal.
          //
          // Hanya jadwal yang terlihat yang dirender: entri "0 menit ·
          // 0 halaman" tidak menambah informasi apa pun.
          for (final schedule in day.visibleSchedules) ...[
            const SizedBox(height: 10),
            Container(height: 1.0, color: colors.edgeSoft),
            const SizedBox(height: 10),
            _ScheduleBlock(schedule: schedule),
          ],
        ],
      ),
    );
  }
}

/// Satu **jadwal** di dalam kartu hari: plan (atau grup), rentang yang
/// dijadwalkan, sesi yang dikerjakan, dan refleksinya.
///
/// Dipisah dari [_DayCard] karena satu hari bisa memuat beberapa jadwal
/// sekaligus (personal + Khatam Bareng). Setiap blok membaca datanya sendiri
/// dari [WeeklyDaySchedule], sehingga tidak ada lagi field plan/rentang di
/// level hari yang bisa "dipinjam" antar jadwal.
class _ScheduleBlock extends StatelessWidget {
  final WeeklyDaySchedule schedule;

  const _ScheduleBlock({required this.schedule});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final planName = (schedule.planName ?? '').trim();
    final range = schedule.formattedVerseRange;
    final arabic = schedule.formattedArabicRange;
    final dayProgress = _dayProgressLabel(context, schedule);
    final sessionCount = schedule.sessionCount > 0
        ? schedule.sessionCount
        : schedule.sessions.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Nama plan/grup + penanda scope. Grup diberi label supaya dua blok
        // pada hari yang sama tidak terbaca sebagai dua plan personal.
        if (planName.isNotEmpty || schedule.isGroup)
          Row(
            children: [
              Icon(
                schedule.isGroup ? LucideIcons.users : LucideIcons.bookOpen,
                size: 12.0,
                color: colors.faint,
              ),
              const SizedBox(width: 6.0),
              Expanded(
                child: Text(
                  planName.isNotEmpty
                      ? planName
                      : context.l10n.recapGroupKhatamFallback,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.0,
                  ),
                ),
              ),
              if (schedule.isGroup) ...[
                const SizedBox(width: 6.0),
                const _ScopeTag(),
              ],
            ],
          ),

        if (range.isNotEmpty) ...[
          const SizedBox(height: 6),
          _PositionRow(latin: range, arabic: arabic, dayProgress: dayProgress),
        ] else if (dayProgress.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            dayProgress,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 10.5,
            ),
          ),
        ],

        // Angka jadwal ini — jumlah seluruh sesinya, dari server.
        const SizedBox(height: 4),
        Text(
          [
            context.l10n.recapMinutesCount(schedule.duration.minutes),
            context.l10n.recapPagesCount(schedule.pagesRead),
            if (sessionCount > 1) context.l10n.recapSessionsCount(sessionCount),
          ].join(' · '),
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 10.5,
          ),
        ),

        // Sesi rinci hanya ditampilkan bila lebih dari satu: satu sesi sudah
        // terwakili angka di atas.
        if (sessionCount > 1 && schedule.hasSessions) ...[
          const SizedBox(height: 8),
          _SessionSection(sessions: schedule.sessions),
        ],

        if (schedule.hasReflection) ...[
          const SizedBox(height: 8),
          _ReflectionRow(reflection: schedule.reflection!),
        ],
      ],
    );
  }
}

/// Baris posisi bacaan: rentang Latin di kiri, Arab di kanan, dan nomor hari
/// plan ("Hari 3 dari 30") di bawahnya bila ada.
class _PositionRow extends StatelessWidget {
  final String latin;
  final String arabic;
  final String dayProgress;

  const _PositionRow({
    required this.latin,
    required this.arabic,
    required this.dayProgress,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                latin,
                style: typography.caption.copyWith(
                  color: colors.body,
                  fontSize: 12.0,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (arabic.isNotEmpty) ...[
              const SizedBox(width: 8),
              Text(
                arabic,
                textDirection: TextDirection.rtl,
                style: typography.arabic.copyWith(
                  color: colors.muted,
                  fontSize: 19.0,
                  height: 1.5,
                ),
              ),
            ],
          ],
        ),
        if (dayProgress.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            dayProgress,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 10.5,
            ),
          ),
        ],
      ],
    );
  }
}

/// Satu kolom pecahan pekan (Pribadi / Grup) pada kartu hero.
///
/// Menampilkan menit sebagai angka utama dan halaman sebagai keterangan —
/// sama seperti `_MinutesColumn` di halaman Statistik, supaya kedua layar
/// menyajikan perbandingan yang sama dengan tata letak yang sama.
///
/// Tidak ada penebalan "kolom dominan" di sini: pada tingkat pekan kedua angka
/// sama-sama bermakna dan tidak saling mengalahkan, berbeda dari rincian satu
/// hari di mana salah satu segmen biasanya menonjol.
class _WeekSegment extends StatelessWidget {
  const _WeekSegment({
    required this.label,
    required this.duration,
    required this.pages,
  });

  final String label;
  final ReadingDuration duration;
  final int pages;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: 3.0),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${duration.minutes}',
                  maxLines: 1,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 20.0,
                    fontWeight: FontWeight.w600,
                    height: 1.0,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 3.0),
            Text(
              context.l10n.recapMinutesShortUnit,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2.0),
        Text(
          pages > 0
              ? context.l10n.recapPagesCount(pages)
              : context.l10n.recapNoReading,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 10.0,
          ),
        ),
      ],
    );
  }
}

/// Satu kolom segmen pada rincian hari: label kecil, menit besar, halaman.
///
/// Bentuknya mengikuti `_MinutesColumn` pada `DailyReadingDetailCard` di
/// halaman Statistik — dua tempat yang menampilkan hal yang sama tidak boleh
/// punya dua tata letak berbeda.
class _DaySegment extends StatelessWidget {
  const _DaySegment({
    required this.label,
    required this.minutes,
    required this.pages,
    required this.emphasized,
  });

  final String label;
  final int minutes;
  final int pages;

  /// Kolom dengan menit lebih banyak diberi tinta penuh; yang lebih sedikit
  /// diredupkan — supaya mata langsung tahu mana yang dominan hari itu.
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: 3.0),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '$minutes',
                  maxLines: 1,
                  style: typography.body.copyWith(
                    color: emphasized ? colors.ink : colors.body,
                    fontSize: 20.0,
                    fontWeight: FontWeight.w600,
                    height: 1.0,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 3.0),
            Text(
              context.l10n.recapMinutesShortUnit,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2.0),
        Text(
          pages > 0
              ? context.l10n.recapPagesCount(pages)
              : context.l10n.recapNoReading,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 10.0,
          ),
        ),
      ],
    );
  }
}

/// Penanda hasil satu hari, berupa **ikon saja tanpa teks**.
///
/// Chip bertulisan "Selesai"/"Terlewat" mengulang hal yang sudah terbaca dari
/// angkanya sendiri, dan tujuh kartu berturut-turut akan berisi tujuh label
/// yang sama. Satu ikon di ujung baris cukup: **ceklis bertumpuk** hijau untuk
/// hari yang terisi, dan ikon netral untuk hari yang tidak. Warna hanya dipakai
/// pada keadaan yang layak disorot (selesai); hari terlewat/dijeda tetap abu,
/// tidak dihukum merah.
///
/// Semua ikon disamakan ukurannya supaya kolom kanan kartu tetap lurus.
class _StatusTag extends StatelessWidget {
  final WeeklyDayStatus status;

  const _StatusTag({required this.status});

  static const double _size = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final (IconData icon, Color color) = switch (status) {
      // Ceklis bertumpuk (double check) — bukan ceklis di dalam bulatan.
      // Bentuknya lebih ringan dan terbaca sebagai "sudah dikerjakan", bukan
      // sebagai lencana status bulat yang menarik perhatian berlebih.
      WeeklyDayStatus.completed => (LucideIcons.checkCheck, colors.accent),
      // Ada aktivitas, tetapi target harian belum terpenuhi. Ceklis
      // tunggal: pekerjaan berjalan, belum tuntas.
      WeeklyDayStatus.incomplete => (LucideIcons.check, colors.muted),
      WeeklyDayStatus.today => (LucideIcons.circleDot, colors.accent),
      // Dijeda & terlewat: garis datar, pasangan netral dari ceklis. Bulatan
      // bertanda coret terbaca sebagai "dilarang", padahal sekadar tidak ada
      // bacaan hari itu.
      WeeklyDayStatus.paused => (LucideIcons.minus, colors.faint),
      WeeklyDayStatus.missed => (LucideIcons.minus, colors.faint),
      WeeklyDayStatus.upcoming => (LucideIcons.minus, colors.faint),
    };

    // `Semantics` memberi nama status untuk pembaca layar: ikon tanpa teks
    // tidak akan terbaca apa pun tanpa ini.
    return Semantics(
      label: _semanticLabel(context),
      child: Icon(icon, size: _size, color: color),
    );
  }

  String _semanticLabel(BuildContext context) {
    final l10n = context.l10n;
    return switch (status) {
      WeeklyDayStatus.completed => l10n.recapStatusCompleted,
      WeeklyDayStatus.incomplete => l10n.recapStatusIncomplete,
      WeeklyDayStatus.today => l10n.recapStatusToday,
      WeeklyDayStatus.paused => l10n.recapStatusPaused,
      WeeklyDayStatus.missed => l10n.recapStatusMissed,
      WeeklyDayStatus.upcoming => l10n.recapStatusUpcoming,
    };
  }
}

/// Penanda kecil bahwa sebuah blok jadwal berasal dari **Khatam Bareng**.
///
/// Hanya dirender untuk scope grup. Blok personal tidak butuh label — ia
/// bentuk default, dan menandai keduanya membuat tiap baris penuh chip.
class _ScopeTag extends StatelessWidget {
  const _ScopeTag();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5.0, vertical: 1.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: Text(
        context.l10n.recapGroupLabel,
        style: typography.caption.copyWith(
          color: colors.body,
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
    );
  }
}

// ── Sesi ───────────────────────────────────────────────────────────────────

/// Daftar sesi baca satu jadwal, bisa dibuka–ditutup.
///
/// Hanya dirender bila jadwal itu punya **lebih dari satu** sesi; satu sesi
/// sudah terwakili oleh angka menit di blok jadwal, jadi tidak perlu baris
/// tambahan.
class _SessionSection extends StatefulWidget {
  final List<WeeklyDaySession> sessions;

  const _SessionSection({required this.sessions});

  @override
  State<_SessionSection> createState() => _SessionSectionState();
}

class _SessionSectionState extends State<_SessionSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final sessions = widget.sessions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.0),
            child: Row(
              children: [
                Icon(LucideIcons.layers, size: 12.0, color: colors.faint),
                const SizedBox(width: 6.0),
                Expanded(
                  child: Text(
                    context.l10n.recapReadingSessionsCount(sessions.length),
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(
                  _expanded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                  color: colors.faint,
                  size: 14.0,
                ),
              ],
            ),
          ),
        ),
        if (_expanded) ...[
          const SizedBox(height: 8),
          for (int i = 0; i < sessions.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            _SessionRow(session: sessions[i], index: i + 1),
          ],
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

/// Satu sesi: nomor, posisi yang dibaca, jam, dan durasinya.
class _SessionRow extends StatelessWidget {
  final WeeklyDaySession session;
  final int index;

  const _SessionRow({required this.session, required this.index});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final pos = session.positionLabel;
    final tr = session.timeRange;
    final title = pos.isNotEmpty ? pos : tr;
    final subtitle = pos.isNotEmpty ? tr : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Row(
        children: [
          QfNumberBadge(
            label: '$index',
            size: 20.0,
            radius: 6.0,
            fontSize: 10.0,
          ),
          const SizedBox(width: 10.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title.isNotEmpty)
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.caption.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.0,
                    ),
                  ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 1.0),
                  Text(
                    subtitle,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8.0),
          Text(
            context.l10n.recapMinutesShortCount(session.durationMinutes),
            style: typography.caption.copyWith(
              color: colors.muted,
              fontWeight: FontWeight.w600,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Refleksi ───────────────────────────────────────────────────────────────

/// Refleksi hati hari itu: emoji, label perasaan, dan catatan (bila ada).
///
/// ## Emoji & label duduk di satu garis
///
/// Emoji adalah glyph 14px, sedangkan label perasaan 11px. Dibariskan dengan
/// `CrossAxisAlignment.start` keduanya mulai dari titik yang sama tetapi
/// **berakhir** di ketinggian berbeda — emoji menggantung lebih tinggi dan
/// labelnya terlihat melorot. Di sini keduanya dipusatkan pada satu baris
/// ([CrossAxisAlignment.center]) dan emoji diberi tinggi baris yang sama
/// dengan labelnya, sehingga pasangan "🙂 Tenang" terbaca sebagai satu unit.
///
/// Catatan (bila ada) turun ke baris kedua selebar teks label — bukan selebar
/// emoji + label — lewat kolom yang sudah di-`Expanded`.
class _ReflectionRow extends StatelessWidget {
  final WeeklyDayReflection reflection;

  const _ReflectionRow({required this.reflection});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final note = reflection.note?.trim();
    final hasNote = note != null && note.isNotEmpty;

    // Emoji & label perasaan dibungkus satu baris sendiri, lalu dipusatkan di
    // dalamnya. Dengan begitu keduanya sejajar **satu dengan yang lain**,
    // tanpa ikut terpusat terhadap catatan panjang di bawahnya — yang akan
    // membuat emoji melayang di tengah blok.
    final mood = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Tinggi baris emoji dibuat sepadan dengan label (11 × 1.4 ≈ 15.4),
        // sehingga kotak baris keduanya setinggi dan pusatnya bertemu.
        Text(
          reflection.feelingEmoji,
          style: const TextStyle(fontSize: 14.0, height: 1.1),
        ),
        const SizedBox(width: 7.0),
        Flexible(
          child: Text(
            reflection.feelingLabel,
            style: typography.caption.copyWith(
              // Satu-satunya aksen warna di kotak ini. `accent` dipakai alih-
              // alih `accentDeep` supaya terbaca sebagai penanda lembut, bukan
              // sebagai label yang berteriak di tengah latar netral.
              color: colors.accent,
              fontWeight: FontWeight.w600,
              fontSize: 11.0,
              height: 1.4,
            ),
          ),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(11.0, 9.0, 11.0, 10.0),
      decoration: BoxDecoration(
        // Bahan yang sama dengan bidang isian di halaman create, tetapi
        // memudar **ke kanan** ([QfFieldSurface.horizontalFadeGradientOf]).
        //
        // Hijau sengaja tidak dipakai: kotak ini duduk di bawah chip status
        // dan angka menit yang sudah berwarna, dan latar berwarna membuatnya
        // bersaing dengan keduanya. Gradasi netral yang habis menjadi
        // `surface` membuat kotak menyatu dengan kartu di sisi kanan — terbaca
        // sebagai catatan yang mengalir, bukan bingkai tambahan.
        gradient: QfFieldSurface.horizontalFadeGradientOf(context),
        borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Judul kecil di dalam kotak: memberi konteks bahwa isi di bawahnya
          // adalah catatan pribadi, bukan bagian dari angka bacaan.
          Row(
            children: [
              Icon(LucideIcons.penLine, size: 11.0, color: colors.faint),
              const SizedBox(width: 5.0),
              Text(
                context.l10n.recapReflectionNotesTitle,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 10.0,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  height: 1.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7.0),
          mood,
          if (hasNote) ...[
            const SizedBox(height: 6.0),
            // Catatan hasil dekripsi E2E. `muted` membuatnya terbaca sebagai
            // isi, sementara judul dan mood tetap jadi jangkar warna.
            Text(
              note,
              style: typography.caption.copyWith(
                color: colors.body,
                fontSize: 11.0,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Keadaan kosong / galat / terkunci ──────────────────────────────────────

class _ProRequiredView extends StatelessWidget {
  final VoidCallback onRetry;

  const _ProRequiredView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.all(QurafySpacing.space6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
            ),
            child: Icon(LucideIcons.lock, color: colors.accent, size: 28),
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text(
            context.l10n.recapProTitle,
            style: typography.heading.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.ink,
              fontSize: 20.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            context.l10n.recapProBody,
            style: typography.body.copyWith(color: colors.muted, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: QurafySpacing.space5),
          QfButton(
            label: context.l10n.recapProCta,
            variant: QfButtonVariant.primary,
            size: QfButtonSize.lg,
            expand: true,
            onPressed: () => context.push(AppRouter.subscriptionPlansPath),
          ),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            context.l10n.recapProFooter,
            style: typography.caption.copyWith(color: colors.faint),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.all(QurafySpacing.space6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
            ),
            child: Icon(LucideIcons.alertCircle, color: colors.faint, size: 28),
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text(
            context.l10n.commonLoadFailed,
            style: typography.heading.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.ink,
              fontSize: 20.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            message,
            style: typography.body.copyWith(color: colors.muted, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: QurafySpacing.space5),
          QfButton(
            label: context.l10n.commonRetry,
            icon: LucideIcons.refreshCw,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

class _EmptyWeekView extends StatelessWidget {
  final String weekLabel;

  const _EmptyWeekView({required this.weekLabel});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      radius: 20.0,
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space6,
        vertical: QurafySpacing.space8,
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
            ),
            child: Icon(LucideIcons.bookOpen, color: colors.faint, size: 28),
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text(
            context.l10n.recapEmptyTitle,
            style: typography.body.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 15.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space1),
          Text(
            weekLabel,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            context.l10n.recapEmptyBody,
            style: typography.caption.copyWith(
              color: colors.muted,
              height: 1.5,
              fontSize: 12.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Kerangka muat ──────────────────────────────────────────────────────────

/// Kerangka bergaya halaman ini sendiri: hero setinggi kartu aslinya, kartu
/// grafik, lalu dua kartu hari. Bukan spinner di tengah layar — bentuk yang
/// akan muncul sudah terbaca sejak detik pertama.
class _RecapSkeleton extends StatelessWidget {
  const _RecapSkeleton();

  @override
  Widget build(BuildContext context) {
    return QfShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hero
          const QfSkeleton(
            width: double.infinity,
            height: 250,
            borderRadius: 20,
          ),
          const SizedBox(height: QurafySpacing.space5),
          const QfSkeleton(width: 90, height: 13),
          const SizedBox(height: QurafySpacing.space2),
          // Grafik
          const QfSkeleton(
            width: double.infinity,
            height: 180,
            borderRadius: 20,
          ),
          const SizedBox(height: QurafySpacing.space5),
          const QfSkeleton(width: 110, height: 13),
          const SizedBox(height: QurafySpacing.space2),
          // Dua kartu hari
          for (var i = 0; i < 2; i++) ...[
            const QfSkeleton(
              width: double.infinity,
              height: 96,
              borderRadius: 16,
            ),
            const SizedBox(height: QurafySpacing.space2),
          ],
        ],
      ),
    );
  }
}
