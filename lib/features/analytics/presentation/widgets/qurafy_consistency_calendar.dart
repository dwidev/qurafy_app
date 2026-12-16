import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/haid_palette.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';

/// Status satu hari di kalender konsistensi (contract §8.1).
///
/// `partial` dikirim server untuk hari yang **ada tilawahnya tapi target
/// harian belum tercapai**, jadi ia sengaja dibedakan dari `missed` (tanpa
/// bacaan sama sekali).
enum CalendarDayState {
  completed,
  partial,
  missed,
  upcoming,
  today,
  paused,
  excluded,
  haid,
}

class CalendarDayData {
  final int dayNumber;
  final DateTime date;
  final CalendarDayState state;
  final bool isCurrentMonth;
  final bool hasActivity;

  /// Menit baca pada hari itu, bila server mengirimkannya.
  ///
  /// `null` berarti "tidak diketahui" — bukan nol: kalender turunan dari
  /// `progress` hanya tahu ada/tidak ada bacaan, sedangkan kalender server
  /// membawa `Duration` per hari. Hanya nilai `> 0` yang ditampilkan, supaya
  /// hari tanpa bacaan tidak memunculkan derau "0 mnt" di seluruh grid.
  final int? minutes;

  const CalendarDayData({
    required this.dayNumber,
    required this.date,
    required this.state,
    this.isCurrentMonth = true,
    this.hasActivity = false,
    this.minutes,
  });
}

/// Membangun grid mingguan (7 kolom) dari daftar hari berurutan — **satu
/// sumber** untuk personal & grup, supaya aturan padding tak bercabang.
///
/// - [leadingBlanks] menyisipkan sel sebelum tanggal 1, sejajar dengan kolom
///   Senin (kolom kalender dimulai Senin).
/// - Sel padding **tetap menampilkan tanggal aslinya** dari bulan sebelumnya /
///   berikutnya (mis. 29–31 Agustus sebelum 1 September), diredupkan lewat
///   `isCurrentMonth: false`. Sebelumnya sel ini ber-`dayNumber` 0 sehingga
///   tampil kosong tanpa angka — grid jadi berlubang di kedua ujung dan
///   pembaca kehilangan rujukan minggu.
/// - Ekor dipad sampai kelipatan 7 agar tiap baris penuh.
List<List<CalendarDayData>> buildCalendarWeeks({
  required DateTime month,
  required List<CalendarDayData> days,
  required int leadingBlanks,
}) {
  final cells = <CalendarDayData>[];

  // Sel bulan sebelumnya sebelum tanggal 1 — bertanggal, bukan kosong.
  for (var i = leadingBlanks; i > 0; i--) {
    final date = DateTime(month.year, month.month).subtract(Duration(days: i));
    cells.add(
      CalendarDayData(
        dayNumber: date.day,
        date: date,
        state: CalendarDayState.upcoming,
        isCurrentMonth: false,
      ),
    );
  }

  cells.addAll(days);

  // Pad ekor dengan tanggal bulan berikutnya agar tiap baris tepat 7 kolom.
  while (cells.length % 7 != 0) {
    final next = cells.last.date.add(const Duration(days: 1));
    cells.add(
      CalendarDayData(
        dayNumber: next.day,
        date: next,
        state: CalendarDayState.upcoming,
        isCurrentMonth: false,
      ),
    );
  }

  final weeks = <List<CalendarDayData>>[];
  for (var i = 0; i < cells.length; i += 7) {
    weeks.add(cells.sublist(i, i + 7));
  }
  return weeks;
}

/// Kolom kosong sebelum tanggal 1 bila kalender dimulai **Senin**.
///
/// `DateTime.weekday`: Senin = 1 … Minggu = 7. Senin → 0 kolom kosong.
int leadingBlanksForMondayStart(DateTime firstOfMonth) =>
    (firstOfMonth.weekday - DateTime.monday) % 7;

class QurafyConsistencyCalendar extends StatelessWidget {
  final String monthTitle;
  final int streakDays;
  final int targetDays;
  final List<List<CalendarDayData>> weeks;
  final ValueChanged<DateTime>? onDayTapped;

  /// Apakah legenda "Jeda" ditampilkan. Grup tak punya mode jeda, jadi legenda
  /// itu menggantung (tak pernah muncul di grid) — set `false` di sana.
  final bool showPausedLegend;

  /// `true` → ikut menjelaskan sel **sebagian** (ada tilawah, target belum
  /// tercapai) di legenda.
  ///
  /// Hanya relevan untuk kalender yang datanya memakai status `partial`
  /// (kalender grup). Kalender personal menyetel `false` supaya legenda tidak
  /// menjanjikan sel yang tak pernah muncul di grid-nya.
  final bool showPartialLegend;

  /// Judul seksi yang ditaruh **di dalam kartu**, di atas navigasi bulan.
  ///
  /// Dipakai kalender grup: judul, panah bulan, dan ringkasan sebelumnya
  /// tersebar di tiga blok terpisah (judul di luar kartu, panah di luar kartu,
  /// ringkasan di luar kartu). Dengan slot ini seluruh seksi terbaca sebagai
  /// satu kartu.
  final Widget? heading;

  /// Navigasi bulan (mis. `PeriodNavigatorHeader`) yang ditaruh di dalam kartu,
  /// tepat di bawah [heading].
  final Widget? periodNavigator;

  /// Ringkasan yang ditaruh di **kaki kartu**, di bawah legenda.
  ///
  /// Dipakai kalender grup untuk total menit & hari aktif — sebelumnya teks
  /// lepas di luar kartu sehingga terbaca sebagai keterangan halaman, bukan
  /// bagian dari kalender.
  final Widget? footer;

  /// `true` → tanggal disembunyikan dan kartu menunggu data.
  ///
  /// Yang dikosongkan **hanya angka tanggalnya**: kepala hari, jumlah baris,
  /// dan tinggi kartu tetap sama, sehingga saat data tiba tanggal-tanggal itu
  /// memudar masuk tanpa satu pun elemen bergeser. Menggantikan indikator bar
  /// tipis yang dulu menempel di atas kartu — satu gerakan (fade) alih-alih
  /// dua bahasa untuk satu operasi.
  final bool isLoading;

  const QurafyConsistencyCalendar({
    super.key,
    required this.monthTitle,
    required this.streakDays,
    required this.targetDays,
    required this.weeks,
    this.onDayTapped,
    this.showPausedLegend = true,
    this.showPartialLegend = false,
    this.heading,
    this.periodNavigator,
    this.footer,
    this.isLoading = false,
  });

  /// Durasi fade tanggal & badge. Cukup singkat agar terasa responsif, cukup
  /// panjang agar perubahannya terbaca sebagai transisi — bukan kedipan.
  static const _fadeDuration = Duration(milliseconds: 220);

  /// Kunci identitas grid untuk [AnimatedSwitcher].
  ///
  /// Berubah → Flutter memperlakukan grid sebagai widget baru dan memudarkannya
  /// masuk, sementara versi lama memudar keluar. Terdiri dari dua bagian:
  ///
  ///  - **bulan** — diturunkan dari tanggal sel pertama, jadi pemanggil tak
  ///    perlu mengirimkannya: bulan lain pasti menghasilkan kunci lain;
  ///  - **keadaan memuat** — supaya "tanggal kosong" juga diperlakukan sebagai
  ///    grid berbeda, sehingga transisinya memudar alih-alih berganti seketika.
  ///
  /// Render ulang data yang sama tidak mengubah kunci, jadi tak ada animasi
  /// palsu saat widget dibangun ulang karena hal lain.
  String get _switcherKey {
    final first = weeks.isEmpty || weeks.first.isEmpty
        ? null
        : weeks.first.first;
    if (first == null) return 'empty';
    final month = '${first.date.year}-${first.date.month}';
    // Saat memuat, grid bulan baru belum diketahui isinya — kunci cukup dari
    // bulan yang diminta pemanggil (lewat `monthTitle`) supaya pergantian
    // bulan tetap terlihat sebagai grid baru.
    return isLoading ? '$month-loading' : month;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final haidPalette = HaidPalette.of(context);
    final hasHaidDays = weeks.any(
      (week) => week.any(
        (day) =>
            day.isCurrentMonth &&
            (day.state == CalendarDayState.haid ||
                day.state == CalendarDayState.excluded),
      ),
    );

    final daysOfWeek = List.generate(
      7,
      (index) => DateFormat.E()
          .format(DateTime(2024, 1, 1).add(Duration(days: index)))
          .substring(0, 1),
    );

    return QfSurfaceCard(
      radius: 20.0,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Judul seksi + navigasi bulan (opsional, di dalam kartu) ────
          ?heading,
          if (heading != null || periodNavigator != null)
            const SizedBox(height: 2.0),
          ?periodNavigator,
          if (heading != null || periodNavigator != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10.0),
              child: Container(height: 1.0, color: colors.edgeSoft),
            ),

          // ── Judul bulan & badge hari tilawah ───────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  monthTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w500,
                    fontSize: 13.5,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Badge hari tilawah. Memakai `accentSoft` sebagai latar dan
              // `accentDeep` sebagai teks: pasangan ini terbaca di mode terang
              // maupun gelap, sedangkan teks `accent` di atas `accentSoft`
              // terlalu pucat saat latarnya ikut menggelap.
              //
              // Badge tetap tampil saat memuat — nilainya langsung berganti
              // tanpa animasi. Grid sudah dianimasikan oleh `AnimatedSwitcher`;
              // menambah fade pada badge sekaligus justru terlihat sebagai
              // kedipan (dua elemen kecil hilang-muncul bersamaan).
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  l10n.analyticsCalendarDayStreak(streakDays, targetDays),
                  style: typography.caption.copyWith(
                    color: colors.accentDeep,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.0,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ── Kepala hari (Sen … Min) ───────────────────────────────────
          Row(
            children: daysOfWeek.map((day) {
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          Container(height: 1.0, color: colors.edgeSoft),

          // ── Grid 7 kolom ──────────────────────────────────────────────
          //
          // `AnimatedSwitcher` — bukan `AnimatedOpacity` — karena yang
          // berubah saat ganti bulan adalah **isi** grid, bukan hanya
          // transparansinya. Dengan `AnimatedOpacity`, tanggal bulan lama
          // memudar keluar lalu isinya ditukar tepat ketika opacity 0, jadi
          // pergantian tanggal tak pernah terlihat; yang tampak hanya grid
          // hilang dan muncul lagi tanpa jejak arah.
          //
          // Di sini kunci `switcherKey` memaksa Flutter memperlakukan grid
          // bulan baru sebagai widget lain, sehingga ia **memudar masuk** dari
          // nol sementara yang lama memudar keluar. Kedua anak ditumpuk
          // (`Stack` bawaan `AnimatedSwitcher`), jadi tinggi wadah tetap =
          // tinggi grid, dan tak ada elemen yang bergeser.
          AnimatedSwitcher(
            duration: _fadeDuration,
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            // Tata letak lama & baru sama-sama di tengah; tanpa ini
            // `AnimatedSwitcher` menumpuk keduanya di kiri-atas.
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              children: [...previous, ?current],
            ),
            child: _buildGrid(
              key: ValueKey(_switcherKey),
              weeks: weeks,
              colors: colors,
              typography: typography,
            ),
          ),
          const SizedBox(height: 10),
          Container(height: 1.0, color: colors.edgeSoft),
          const SizedBox(height: 10),

          // ── Legenda ───────────────────────────────────────────────────
          // Disusun dari status yang **benar-benar** bisa muncul di grid.
          // `partial` ikut dijelaskan bila kalender memakainya, dan "Hari Ini"
          // digambar sebagai lingkaran bergaris — sama seperti selnya — bukan
          // kotak, supaya pembaca bisa mencocokkan bentuk dengan grid.
          //
          // Dua kolom sama lebar, bukan `Wrap`: pada lebar ponsel, empat butir
          // dalam satu baris tak muat dan `Wrap` memecahnya jadi 1 + 3 dengan
          // perataan tengah yang terlihat seperti kesalahan. Kolom tetap
          // membuat barisnya selalu rata dan sejajar antar perangkat.
          _LegendGrid(
            items: [
              _LegendSpec(
                color: colors.accent,
                label: l10n.analyticsLegendCompleted,
              ),
              if (showPartialLegend)
                _LegendSpec(
                  color: colors.accent.withValues(alpha: 0.55),
                  label: l10n.analyticsLegendPartial,
                  marker: _LegendMarker.hollow,
                ),
              _LegendSpec(
                color: colors.accentDeep,
                label: l10n.analyticsLegendToday,
                marker: _LegendMarker.ring,
              ),
              _LegendSpec(color: colors.edge, label: l10n.analyticsLegendEmpty),
              if (showPausedLegend)
                _LegendSpec(
                  color: colors.edge,
                  label: l10n.analyticsLegendPaused,
                ),
              if (hasHaidDays)
                _LegendSpec(
                  color: haidPalette.periodAccent,
                  label: l10n.analyticsLegendHaid,
                  marker: _LegendMarker.haidIcon,
                ),
            ],
          ),

          if (footer != null) ...[
            const SizedBox(height: 10),
            Container(height: 1.0, color: colors.edgeSoft),
            const SizedBox(height: 10),
            footer!,
          ],
        ],
      ),
    );
  }

  /// Grid 7 kolom yang bisa dianimasikan pergantiannya oleh [AnimatedSwitcher].
  ///
  /// Saat [isLoading], sel digambar **tanpa angka tanggal** — kerangkanya tetap
  /// (kepala hari, jumlah baris, tinggi), lalu angka memudar masuk bersama grid
  /// bulan baru. Jadi pengguna melihat: tanggal hilang → grid baru muncul.
  Widget _buildGrid({
    required Key key,
    required List<List<CalendarDayData>> weeks,
    required dynamic colors,
    required dynamic typography,
  }) {
    return Column(
      key: key,
      children: weeks.map((week) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2.0),
          child: Row(
            children: week.map((day) {
              return Expanded(
                child: Center(
                  child: isLoading
                      ? _buildEmptyCell()
                      : _buildInteractiveDayCell(day, colors, typography),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }

  /// Sel tanpa angka tanggal, dipakai saat [isLoading].
  ///
  /// Tingginya **sama persis** dengan sel bertanggal (lingkaran 34pt) supaya
  /// tinggi kartu tak melompat antara keadaan memuat dan selesai. Sel yang
  /// punya label menit memang lebih tinggi; itu sudah diperhitungkan pemanggil
  /// lewat baris yang sama, dan tinggi kartu tetap dijaga oleh `AnimatedSwitcher`
  /// yang menumpuk versi lama & baru.
  Widget _buildEmptyCell() {
    return const SizedBox(width: 34.0, height: 34.0);
  }

  Widget _buildInteractiveDayCell(
    CalendarDayData day,
    dynamic colors,
    dynamic typography,
  ) {
    // Hari bulan tetangga hanya jadi penanda posisi minggu: tak punya data
    // bulan ini dan mengetuknya akan membuka detail hari yang bukan bagian
    // periode. Datanya dari server untuk bulan lain, jadi tak boleh dipakai.
    final isNeighbourMonth = !day.isCurrentMonth;
    final isClickable = day.hasActivity && !isNeighbourMonth;

    final cell = _buildDayCell(day, colors, typography);
    if (!isClickable) return cell;

    return InkWell(
      onTap: () => onDayTapped?.call(day.date),
      borderRadius: BorderRadius.circular(17),
      child: cell,
    );
  }

  Widget _buildDayCell(
    CalendarDayData day,
    dynamic colors,
    dynamic typography,
  ) {
    const size = 34.0;

    final cell = _buildDayCircle(day, colors, typography, size);

    // Menit baca per hari (hanya kalender server yang mengirimnya). Ditaruh di
    // bawah angka dan berbagi lebar kolom — bukan di dalam lingkaran — supaya
    // grid tetap setinggi sama dan angka tanggal tak pernah terdorong.
    final minutes = day.minutes;
    if (minutes == null || minutes <= 0) return cell;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        cell,
        const SizedBox(height: 1.0),
        Text(
          '${minutes}m',
          maxLines: 1,
          overflow: TextOverflow.clip,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 8.5,
            height: 1.1,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildDayCircle(
    CalendarDayData day,
    dynamic colors,
    dynamic typography,
    double size,
  ) {
    switch (day.state) {
      case CalendarDayState.completed:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: colors.accentSoft,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '${day.dayNumber}',
              style: typography.caption.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.bold,
                fontSize: 12.0,
              ),
            ),
          ),
        );

      // Ada bacaan, target harian belum tercapai. Dibedakan dari `completed`
      // lewat cincin tipis (bukan lingkaran penuh), supaya hari yang "hampir"
      // tidak terbaca sama seperti hari gagal.
      case CalendarDayState.partial:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: colors.accentSoft.withValues(alpha: 0.55),
            shape: BoxShape.circle,
            border: Border.all(
              color: colors.accent.withValues(alpha: 0.55),
              width: 1.0,
            ),
          ),
          child: Center(
            child: Text(
              '${day.dayNumber}',
              style: typography.caption.copyWith(
                color: colors.accent,
                fontSize: 12.0,
              ),
            ),
          ),
        );

      case CalendarDayState.today:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: day.hasActivity ? colors.accentSoft : colors.surface,
            shape: BoxShape.circle,
            // Hijau pekat (bukan hitam) — seragam dengan batang "grup" pada
            // grafik aktivitas, menandai hari berjalan sebagai kehadiran,
            // bukan garis netral.
            border: Border.all(color: colors.accentDeep, width: 1.5),
          ),
          child: Center(
            child: Text(
              '${day.dayNumber}',
              style: typography.caption.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.accentDeep,
                fontSize: 12.0,
              ),
            ),
          ),
        );

      case CalendarDayState.missed:
        return SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Text(
              '${day.dayNumber}',
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 12.0,
              ),
            ),
          ),
        );

      case CalendarDayState.upcoming:
        return SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Text(
              '${day.dayNumber}',
              style: typography.caption.copyWith(
                color: day.isCurrentMonth
                    ? colors.muted
                    : colors.faint.withValues(alpha: 0.35),
                fontSize: 12.0,
              ),
            ),
          ),
        );

      case CalendarDayState.paused:
        return SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: colors.edge,
                shape: BoxShape.circle,
              ),
            ),
          ),
        );

      case CalendarDayState.excluded:
      case CalendarDayState.haid:
        return Builder(
          builder: (context) {
            final haidPalette = HaidPalette.of(context);
            return Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: haidPalette.periodSoft,
                shape: BoxShape.circle,
                border: Border.all(
                  color: haidPalette.periodSoftBorder,
                  width: 1.0,
                ),
              ),
              child: Center(
                child: Icon(
                  LucideIcons.droplet,
                  size: 14.0,
                  color: haidPalette.periodAccent,
                ),
              ),
            );
          },
        );
    }
  }
}

/// Bentuk penanda pada satu butir [LegendGrid].
enum _LegendMarker { filled, hollow, ring, haidIcon }

/// Satu butir legenda: warna + label + bentuk penanda.
class _LegendSpec {
  const _LegendSpec({
    required this.color,
    required this.label,
    this.marker = _LegendMarker.filled,
  });

  final Color color;
  final String label;
  final _LegendMarker marker;
}

/// Legenda kalender dalam **dua kolom sama lebar**.
///
/// Bentuk penandanya meniru sel di grid — bulatan penuh untuk hari selesai,
/// bulatan berongga untuk hari sebagian, cincin untuk hari ini — supaya
/// pembaca bisa mencocokkan bentuk, bukan sekadar warna. Sebelumnya ketiganya
/// digambar sebagai kotak kecil yang tak menyerupai apa pun di grid.
///
/// Memakai kolom tetap, bukan `Wrap`: empat butir dalam satu baris tak muat
/// pada lebar ponsel, dan `Wrap` akan memecahnya menjadi 1 + 3 dengan
/// perataan tengah yang terbaca seperti kesalahan tata letak.
class _LegendGrid extends StatelessWidget {
  const _LegendGrid({required this.items});

  final List<_LegendSpec> items;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      final left = items[i];
      final right = i + 1 < items.length ? items[i + 1] : null;
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 6.0));
      rows.add(
        Row(
          children: [
            Expanded(child: _dot(context, left)),
            Expanded(
              child: right == null
                  ? const SizedBox.shrink()
                  : _dot(context, right),
            ),
          ],
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows);
  }

  Widget _dot(BuildContext context, _LegendSpec spec) {
    final colors = context.colors;
    final typography = context.typography;

    if (spec.marker == _LegendMarker.haidIcon) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.droplet, size: 11.0, color: spec.color),
          const SizedBox(width: 6.0),
          Flexible(
            child: Text(
              spec.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 11.0,
              ),
            ),
          ),
        ],
      );
    }

    final fill = switch (spec.marker) {
      _LegendMarker.filled => spec.color,
      _LegendMarker.hollow => spec.color.withValues(alpha: 0.35),
      _LegendMarker.ring => Colors.transparent,
      _LegendMarker.haidIcon => Colors.transparent,
    };
    final border = switch (spec.marker) {
      _LegendMarker.filled => null,
      _LegendMarker.hollow => Border.all(color: spec.color, width: 1.0),
      _LegendMarker.ring => Border.all(color: spec.color, width: 1.5),
      _LegendMarker.haidIcon => null,
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: border,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            spec.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 11.0,
            ),
          ),
        ),
      ],
    );
  }
}
