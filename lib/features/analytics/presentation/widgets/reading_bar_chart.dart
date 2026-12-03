import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/qf_progress_bar.dart';

/// Gradasi seri grafik bacaan: Pribadi vs Grup.
///
/// Seri Pribadi memakai gradasi yang **sama persis** dengan [QfProgressBar] —
/// hijau segar `#22C55E` → `#15803D` di mode terang, `#86EFAC` → `#22C55E` di
/// mode gelap. Dengan begitu batang grafik dan bilah progres di seluruh app
/// berbicara dalam bahasa warna yang sama.
///
/// Seri Grup tetap lebih pekat dan berakhir hijau malam, supaya dua batang
/// bertumpuk masih mudah dibedakan.
abstract final class _ChartSeriesColors {
  static const Color groupDeepDark = Color(0xFF065F46);
  static const Color groupDeepLight = Color(0xFF064E3B);

  /// Gradient batang Pribadi — memakai [qfProgressGradient] apa adanya.
  ///
  /// Satu-satunya perbedaan dari progress bar adalah arahnya: atas→bawah,
  /// bukan kiri→kanan, karena batang grafik tumbuh vertikal. Warnanya sendiri
  /// identik, jadi bila token hijau app berubah, keduanya ikut berubah.
  static LinearGradient personal({required bool isDark}) {
    return qfProgressGradient(
      isDark: isDark,
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
  }

  static LinearGradient group(QurafyColors colors, {required bool isDark}) {
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [colors.accentDeep, isDark ? groupDeepDark : groupDeepLight],
    );
  }
}

class DailyReadingPoint extends Equatable {
  final String dayLabel; // 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Aha'
  final int minutesRead;
  final bool isToday;
  final bool isTargetMet;

  const DailyReadingPoint({
    required this.dayLabel,
    required this.minutesRead,
    this.isToday = false,
    this.isTargetMet = false,
  });

  @override
  List<Object?> get props => [dayLabel, minutesRead, isToday, isTargetMet];
}

class ReadingBarChart extends StatefulWidget {
  final List<DailyReadingPoint> points;
  final int? maxMinutes;
  final int? targetMinutes;

  /// Menit baca **grup** per titik, paralel dengan [points]. Bila disertakan
  /// dan salah satu nilainya > 0, batang bersangkutan ditampilkan sebagai dua
  /// segmen bertumpuk: **pribadi** hijau soft (`colors.accent` α 0.45) dan
  /// **grup** hijau pekat (`colors.accent`).
  final List<int>? groupMinutes;

  /// Mode **grup saja**: batang memakai menit grup tanpa lapisan pribadi, dan
  /// legenda pribadi/grup disembunyikan. Dipakai kartu aktivitas grup, di mana
  /// angka pribadi memang tak relevan.
  final bool groupOnly;

  /// Judul di kiri atas kartu. Bawaan menyesuaikan konteks personal; kartu grup
  /// mengoper judulnya sendiri (mis. "AKTIVITAS MINGGUAN").
  final String? title;

  /// Total menit yang ditampilkan di bawah chart (mis. `9` → "9 menit …
  /// dibaca bersama"). `null` berarti baris total tak muncul.
  final int? totalMinutes;

  /// Label pendamping [totalMinutes], mis. "menit dibaca bersama".
  final String? totalLabel;

  /// Apakah baris judul ("AKTIVITAS MEMBACA MINGGU INI" + "Menit / Hari")
  /// ditampilkan. Halaman Analitik membutuhkannya sebagai judul kartu; halaman
  /// rekap tidak, karena di sana grafiknya sudah berada di bawah judul pekan
  /// sendiri dan judul kedua hanya mengulang konteks yang sama.
  final bool showHeader;

  /// Indeks titik yang sedang dipilih (mis. batang yang diketuk). Hanya
  /// memengaruhi tampilan: batang terpilih digambar dengan warna aksen penuh
  /// dan label menitnya ditebalkan, sementara batang lain diredupkan.
  /// `null` berarti tidak ada yang dipilih.
  final int? selectedIndex;

  /// Dipanggil saat satu batang diketuk, dengan indeks titik bersangkutan.
  /// `null` membuat grafik tidak menangkap ketukan sama sekali — perilaku
  /// bawaan halaman Statistik.
  final ValueChanged<int>? onBarTap;

  /// Gambar grafik **tanpa** latar, sudut membulat, garis tepi, dan bayangan.
  /// Dipakai saat grafik bukan kartu tersendiri — mis. di dalam kartu khatam
  /// yang sudah punya permukaannya sendiri, sehingga dua lapis kartu hanya
  /// menambah garis dan bayangan yang tidak berguna.
  final bool flat;

  /// Rincian hari terpilih, dirender **di dalam** kartu grafik.
  ///
  /// Diletakkan di bawah garis target dan legenda, sehingga rincian terbaca
  /// sebagai kelanjutan grafik itu sendiri — bukan kartu terpisah yang
  /// melayang di bawahnya. `null` berarti tak ada batang yang dipilih.
  ///
  /// Grafik tidak tahu isinya; halaman yang memutuskan widget & datanya. Itu
  /// membuat komponen ini tetap bisa dipakai layar lain yang tak butuh rincian.
  final Widget? detail;

  const ReadingBarChart({
    super.key,
    required this.points,
    this.maxMinutes,
    this.targetMinutes,
    this.groupMinutes,
    this.groupOnly = false,
    this.title,
    this.totalMinutes,
    this.totalLabel,
    this.showHeader = true,
    this.selectedIndex,
    this.onBarTap,
    this.flat = false,
    this.detail,
  });

  @override
  State<ReadingBarChart> createState() => _ReadingBarChartState();
}

class _ReadingBarChartState extends State<ReadingBarChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;
  bool _isFirstRun = true;

  /// Tinggi (fraksi 0..1) tiap batang pada keadaan sebelumnya & tujuan baru.
  /// Saat data berganti (pindah periode), batang beranimasi dari [_from] ke
  /// [_to] sehingga tingginya bergeser mulus tanpa collapse/kedip.
  List<double> _from = const [];
  List<double> _to = const [];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    // `easeOutCubic` melesat: 30% tinggi batang sudah tercapai di 100 ms
    // pertama, lalu mendadak berhenti. Itu yang terasa "naik cepat".
    // `easeOutSine` memulai dengan kecepatan rendah, memuncak di tengah, dan
    // mengerem panjang — kenaikannya terbaca mengalir tanpa jadi lambat.
    _curved = CurvedAnimation(parent: _controller, curve: Curves.easeOutSine);
    _to = _targetHeights();
    _from = List<double>.filled(_to.length, 0.0);
    _controller.forward().whenComplete(() {
      if (mounted) _isFirstRun = false;
    });
  }

  @override
  void didUpdateWidget(covariant ReadingBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points == widget.points &&
        oldWidget.maxMinutes == widget.maxMinutes &&
        oldWidget.groupMinutes == widget.groupMinutes) {
      return;
    }

    _to = _targetHeights();

    // Animasi pembuka belum selesai: data sudah berganti, jadi batang langsung
    // dipasang di tinggi akhirnya. Menganimasikan ulang dari nol di sini akan
    // membuat batang "tumbuh lagi" — persis kedip hijau yang mengganggu saat
    // grafik digeser atau dimuat ulang cepat.
    if (_isFirstRun) {
      setState(() => _from = List<double>.of(_to));
      return;
    }

    // Data berganti (mis. pindah minggu/bulan). Mulai dari tinggi yang sedang
    // tampil (interpolasi t saat ini), lalu animasikan ke tinggi data baru.
    final current = List<double>.generate(_to.length, (i) {
      final t = _curved.value;
      return i < _from.length ? _from[i] + (_to[i] - _from[i]) * t : _to[i];
    });
    _from = current;
    _controller.forward(from: 0.0);
  }

  /// Tinggi target (fraksi 0..1) tiap batang dari data saat ini. Skala sama
  /// dengan yang dipakai build (lihat [_effectiveMax]).
  List<double> _targetHeights() {
    final max = _effectiveMax;
    return List<double>.generate(widget.points.length, (i) {
      final total = _displayAt(i);
      if (total <= 0) return 0.04;
      return (total / max).clamp(0.04, 1.0);
    });
  }

  /// Skala tertinggi batang untuk normalisasi tinggi.
  double get _effectiveMax {
    if (widget.maxMinutes != null) return widget.maxMinutes!.toDouble();
    final highest = widget.points.isEmpty
        ? 0
        : [for (var i = 0; i < widget.points.length; i++) _displayAt(i)]
              .reduce(math.max);
    return highest > 0 ? highest + 5 : 30;
  }

  /// Menit grup ke-i (0 bila [groupMinutes] null/lebih pendek dari points).
  int _groupAt(int i) {
    final g = widget.groupMinutes;
    if (g == null || i >= g.length) return 0;
    return g[i];
  }

  /// Menit yang **ditampilkan** pada batang ke-i: menit grup saja bila
  /// [ReadingBarChart.groupOnly], selain itu pribadi + grup.
  int _displayAt(int i) => widget.groupOnly
      ? _groupAt(i)
      : widget.points[i].minutesRead + _groupAt(i);

  /// Satu kolom area batang: garis target (bila ada) + batangnya.
  ///
  /// Dipisah dari loop agar `Row` per hari tetap terbaca. Garis target digambar
  /// **per kolom** (bukan satu garis melintang penuh) sebab tiap kolom kini
  /// berdiri sendiri di dalam satu `Row`; hasil visualnya sama karena semua
  /// kolom memakai tinggi 100pt yang sama.
  Widget _buildBarColumn({
    required int index,
    required DailyReadingPoint point,
    required int total,
    required double t,
    required dynamic colors,
    required bool hasGroup,
    required bool isSelected,
  }) {
    final isCompleted = total > 0;

    // Tinggi batang: interpolasi dari tinggi lama (_from) ke tinggi baru (_to)
    // mengikuti progress animasi — mulus tanpa collapse/kedip saat pindah
    // periode.
    final from = index < _from.length ? _from[index] : 0.0;
    final to = index < _to.length
        ? _to[index]
        : (isCompleted ? (total / _effectiveMax).clamp(0.04, 1.0) : 0.04);
    final heightFactor = (from + (to - from) * t).clamp(0.04, 1.0);

    // Saat ada batang terpilih, batang lain diredupkan supaya fokusnya jelas —
    // tapi tetap terbaca.
    final dimmed = widget.selectedIndex != null && !isSelected;

    final targetMinutes = widget.targetMinutes;
    final targetHeightFactor = targetMinutes != null && targetMinutes > 0
        ? (targetMinutes / _effectiveMax).clamp(0.05, 1.0)
        : null;

    return Stack(
      children: [
        if (targetHeightFactor != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: targetHeightFactor * 100.0,
            child: CustomPaint(
              painter: _DashedLinePainter(color: colors.faint),
              child: const SizedBox(height: 1),
            ),
          ),
        _BarSlot(
          heightFactor: isCompleted ? heightFactor : 0.04,
          dimmed: dimmed,
          personal: point.minutesRead,
          group: _groupAt(index),
          isCompleted: isCompleted,
          hasGroup: hasGroup,
          groupOnly: widget.groupOnly,
        ),
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    // Legenda pribadi/grup hanya relevan pada mode gabungan (personal).
    final hasGroup = widget.groupMinutes != null && !widget.groupOnly;
    final headerTitle = widget.title ?? l10n.analyticsChartTitle;
    final targetMinutes = widget.targetMinutes;

    final chart = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showHeader) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Judul boleh menyusut/terpotong di layar sempit; label
              // "Menit / Hari" di kanan selalu utuh (tak boleh hilang).
              // Judul kosong → hanya label kanan yang tampil (dipakai kartu
              // grup, yang judulnya sudah dipasang di luar kartu).
              if (headerTitle.isNotEmpty)
                Flexible(
                  child: Text(
                    headerTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    // Sentence case, w500: judul ini duduk di bawah judul kartu
                    // lain di halaman yang sama. Huruf kapital berspasi 0.8
                    // membuatnya berteriak melebihi hierarki di atasnya.
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 11.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
              else
                const Spacer(),
              const SizedBox(width: 8.0),
              Text(
                l10n.analyticsChartMinutesPerDay,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
        ],

        SizedBox(
          height: 18 + 4 + 100 + 8 + 16,
          child: AnimatedBuilder(
            animation: _curved,
            builder: (context, child) {
              final t = _curved.value;
              // Susunan diubah dari tiga `Row` terpisah menjadi **satu `Row`
              // berisi kolom per hari**. Dengan begitu seluruh tinggi slot
              // (label menit, batang, label hari) berada dalam satu
              // `GestureDetector`, sehingga mengetuk angka "40m" atau huruf
              // "Sen" ikut memilih batang itu.
              //
              // Sebelumnya hanya area 100pt batang yang menangkap ketukan;
              // label di atas & bawahnya mati, padahal justru angka menitlah
              // yang wajar diketuk orang.
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(widget.points.length, (i) {
                  final point = widget.points[i];
                  final totalMin = _displayAt(i);
                  final isSelected = widget.selectedIndex == i;
                  final onBarTap = widget.onBarTap;

                  final column = Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // ── Label menit di atas batang ──────────────────
                      SizedBox(
                        height: 18,
                        child: Center(
                          child: Opacity(
                            opacity: _isFirstRun ? t : 1.0,
                            // Warna label ikut berubah saat batangnya dipilih.
                            // Diberi transisi agar tidak "loncat" mendahului
                            // fade batangnya — keduanya bergerak bersamaan.
                            child: AnimatedDefaultTextStyle(
                              duration: _BarSlot._fadeDuration,
                              curve: Curves.easeOut,
                              style: typography.caption.copyWith(
                                color: totalMin > 0
                                    ? (point.isToday || isSelected
                                          ? colors.accent
                                          : colors.muted)
                                    : colors.faint,
                                fontSize: 10.0,
                                fontWeight: point.isToday || isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                              ),
                              child: Text(
                                totalMin > 0 ? '${totalMin}m' : '-',
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.clip,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),

                      // ── Batang ────────────────────────────────────────
                      SizedBox(
                        height: 100,
                        child: _buildBarColumn(
                          index: i,
                          point: point,
                          total: totalMin,
                          t: t,
                          colors: colors,
                          hasGroup: hasGroup,
                          isSelected: isSelected,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // ── Label hari di bawah batang ────────────────────
                      SizedBox(
                        height: 16,
                        child: Center(
                          child: Text(
                            point.dayLabel,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.clip,
                            textAlign: TextAlign.center,
                            style: typography.caption.copyWith(
                              color: point.isToday
                                  ? colors.accent
                                  : colors.muted,
                              fontWeight: point.isToday
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              fontSize: 11.0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );

                  return Expanded(
                    child: onBarTap == null
                        ? column
                        : GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onBarTap(i),
                            child: column,
                          ),
                  );
                }),
              );
            },
          ),
        ),

        if (hasGroup) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              _ChartLegendDot(
                gradient: _ChartSeriesColors.personal(isDark: isDark),
                label: l10n.analyticsChartPersonal,
              ),
              const SizedBox(width: 12),
              _ChartLegendDot(
                gradient: _ChartSeriesColors.group(colors, isDark: isDark),
                label: l10n.analyticsChartGroup,
              ),
            ],
          ),
        ],

        if (targetMinutes != null && targetMinutes > 0) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: CustomPaint(
                  painter: _DashedLinePainter(color: colors.faint),
                  child: const SizedBox(height: 1),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.analyticsChartTargetPerDay(targetMinutes),
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ],

        // Baris total di bawah chart (opsional). Ditampilkan sebagai angka
        // besar + label pendamping, mis. "45 menit dibaca bersama".
        if (widget.totalMinutes != null) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '${widget.totalMinutes}',
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 20.0,
                ),
              ),
              if (widget.totalLabel != null) ...[
                const SizedBox(width: 6.0),
                Flexible(
                  child: Text(
                    widget.totalLabel!,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],

        // Rincian hari terpilih — **di dalam** kartu, tepat di bawah garis
        // target. Diberi garis pemisah tipis agar terbaca sebagai bagian
        // grafik, bukan elemen yang menempel tanpa alasan.
        if (widget.detail != null) ...[
          const SizedBox(height: 10),
          Container(height: 1.0, color: colors.edgeSoft),
          const SizedBox(height: 10),
          widget.detail!,
        ],
      ],
    );

    if (widget.flat) return chart;

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
        border: Border.all(color: colors.edgeSoft, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: chart,
    );
  }
}

/// Satu slot batang: batang yang tumbuh dari dasar slot, dengan lebar
/// mengikuti padding horizontal slot.
class _BarSlot extends StatelessWidget {
  const _BarSlot({
    required this.heightFactor,
    required this.dimmed,
    required this.personal,
    required this.group,
    required this.isCompleted,
    required this.hasGroup,
    required this.groupOnly,
  });

  final double heightFactor;
  final bool dimmed;
  final int personal;
  final int group;
  final bool isCompleted;
  final bool hasGroup;
  final bool groupOnly;

  /// Opasitas batang yang **tidak** sedang dipilih.
  ///
  /// Cukup redup untuk memundurkan batang lain, tapi masih terbaca — pengguna
  /// tetap bisa membandingkan tinggi antar hari sambil fokus pada satu batang.
  static const double _dimmedOpacity = 0.35;

  /// Durasi fade saat pilihan batang berubah.
  ///
  /// Sengaja lebih lambat dari transisi warna label (yang memakai `Animated*`
  /// bawaan berdurasi pendek) tapi tetap di bawah ~250ms: cukup terasa halus,
  /// tidak sampai membuat chart terasa lambat merespons ketukan.
  static const Duration _fadeDuration = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: FractionallySizedBox(
          heightFactor: heightFactor,
          // `AnimatedOpacity` — bukan `Opacity` — supaya saat batang dipilih,
          // batang lain memudar perlahan alih-alih berkedip seketika. Ini juga
          // berlaku sebaliknya: saat pilihan dilepas, semuanya kembali terang
          // dengan lembut.
          child: AnimatedOpacity(
            opacity: dimmed ? _dimmedOpacity : 1.0,
            duration: _fadeDuration,
            // Kurva `easeOut` membuat perubahan mulai cepat lalu mengendur,
            // sehingga mata menangkap respons langsung namun akhirnya mulus.
            curve: Curves.easeOut,
            child: _BarSegments(
              personal: personal,
              group: group,
              isCompleted: isCompleted,
              hasGroup: hasGroup,
              groupOnly: groupOnly,
            ),
          ),
        ),
      ),
    );
  }
}

/// Batang tunggal atau dua batang **overlay**. Saat [hasGroup] true dan
/// [group] > 0, kedua batang tumbuh dari dasar di posisi sama; batang bernilai
/// lebih besar di belakang, yang lebih kecil menimpanya di depan agar tetap
/// terlihat secara visual. Warna: pribadi hijau soft, grup hijau pekat.
class _BarSegments extends StatelessWidget {
  final int personal;
  final int group;
  final bool isCompleted;
  final bool hasGroup;
  final bool groupOnly;

  const _BarSegments({
    required this.personal,
    required this.group,
    required this.isCompleted,
    required this.hasGroup,
    this.groupOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;

    // Sudut membulat hanya di puncak batang (atas), karena dasar menyambung
    // ke sumbu chart.
    const topRadius = BorderRadius.vertical(top: Radius.circular(4));

    // Gradasi batang: pribadi hijau muda/terang, grup hijau tua/pekat. Dua
    // palet sengaja dibedakan agar batang bertumpuk tidak menyatu saat
    // keduanya memakai gradasi.
    final personalGradient = _ChartSeriesColors.personal(isDark: isDark);
    final groupGradient = _ChartSeriesColors.group(colors, isDark: isDark);

    if (!isCompleted) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: colors.edgeSoft,
          borderRadius: topRadius,
        ),
      );
    }

    // Mode grup saja: satu batang gradasi grup, tanpa lapisan pribadi.
    if (groupOnly) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: topRadius,
          gradient: groupGradient,
        ),
      );
    }

    final showGroup = hasGroup && group > 0;

    if (!showGroup) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: topRadius,
          gradient: personalGradient,
        ),
      );
    }

    // Dua segmen bertumpuk (stack): nilai lebih besar di ATAS, lebih kecil di
    // bawah. Kotak ini tingginya sudah diskalakan ke TOTAL menit (parent), jadi
    // tiap segmen dipecah proporsional terhadap total.
    final isPersonalBigger = personal >= group;
    final bigMinutes = isPersonalBigger ? personal : group;
    final smallMinutes = isPersonalBigger ? group : personal;
    final bigGradient = isPersonalBigger ? personalGradient : groupGradient;
    final smallGradient = isPersonalBigger ? groupGradient : personalGradient;

    final total = personal + group;
    final bigFraction = total > 0 ? bigMinutes / total : 1.0;
    final smallFraction = total > 0 ? smallMinutes / total : 0.0;

    return ClipRRect(
      borderRadius: topRadius,
      child: Column(
        children: [
          // Segmen atas (nilai lebih besar) — mendapat sudut membulat.
          Expanded(
            flex: (bigFraction * 1000).round().clamp(1, 1000),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(gradient: bigGradient),
            ),
          ),
          // Segmen bawah (nilai lebih kecil) — datar, menyambung ke dasar.
          if (smallFraction > 0)
            Expanded(
              flex: (smallFraction * 1000).round().clamp(1, 1000),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 3.0),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(gradient: smallGradient),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Titik legenda kecil: lingkaran berwarna atau bergradasi + label.
class _ChartLegendDot extends StatelessWidget {
  final Color? color;
  final Gradient? gradient;
  final String label;

  const _ChartLegendDot({this.color, this.gradient, required this.label})
    : assert(
        color != null || gradient != null,
        'Isi salah satu: color/gradient',
      );

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8.0,
          height: 8.0,
          decoration: BoxDecoration(
            color: color,
            gradient: gradient,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6.0),
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;

  const _DashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0;

    const dashWidth = 4.0;
    const dashGap = 3.0;
    double startX = 0.0;

    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, 0),
        Offset((startX + dashWidth).clamp(0.0, size.width), 0),
        paint,
      );
      startX += dashWidth + dashGap;
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}
