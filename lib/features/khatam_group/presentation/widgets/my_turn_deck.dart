import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

/// Tumpukan kartu yang bisa di-**swipe** — satu kartu di depan, kartu lain
/// mengintip dari kiri & kanan; diseret untuk berpindah, ala `flutter_card_swiper`.
///
/// Widget ini **hanya memegang mekanik** — tumpukan, gesture, animasi, indikator
/// posisi. Isi tiap kartu diserahkan pemanggil lewat [itemBuilder], jadi widget
/// ini tak tahu apa pun soal "giliran" atau "jadwal". Itu membuatnya ringan
/// (hanya state swipe yang di-rebuild, bukan isi kartu) dan bisa dipakai ulang.
///
/// Mekanik (seperti **antrian**):
///  - menyeret kartu depan (ke kiri atau ke kanan, sama saja) memajukan seluruh
///    antrian: kartu belakang **ikut maju** mendekati depan seiring tarikan;
///  - lepas: cukup jauh / cukup cepat → antrian tuntas bergeser satu langkah —
///    kartu depan **masuk ke paling belakang**, kartu di belakangnya maju ke
///    depan; tidak cukup → **mundur lagi** ke susunan semula;
///  - kartu belakang menumpuk **dari atas** (naik & mengecil), tanpa geser ke
///    samping, jadi tumpukan rapi.
class MyTurnDeck extends StatefulWidget {
  /// Jumlah kartu pada tumpukan.
  final int count;

  /// Membangun isi kartu pada [index] (0..count-1). Dipanggil untuk kartu depan
  /// maupun kartu belakang (yang mengintip), jadi hasilnya harus tanpa efek
  /// samping dan murah digambar berulang.
  final Widget Function(BuildContext context, int index) itemBuilder;

  /// Index kartu yang tampil di depan saat pertama. Dijepit ke rentang valid.
  final int initialIndex;

  /// Index kartu yang **baru saja** berubah menjadi "selesai dibaca". Saat nilai
  /// ini berubah dari sebelumnya dan kartu itu sedang di depan, deck
  /// **menggesernya halus ke belakang** — mengalah ke kartu berikutnya.
  ///
  /// Perubahan state lain (mis. menyimpan sesi baca sepotong, memperbarui
  /// `resumeFrom`) **tidak** memicu gerakan apa pun: kartu tetap di tempatnya.
  /// `null` = tak ada kartu yang baru selesai.
  final int? completedIndex;

  /// Ambang jarak seret (px) untuk berpindah kartu.
  final double threshold;

  /// Ambang kecepatan usapan (px/detik) — usapan cepat langsung memindah,
  /// walau jaraknya belum melewati [threshold].
  final double velocityThreshold;

  /// Intipan kartu belakang **ke atas** (px) per tingkat kedalaman.
  final double peek;

  /// Banyak kartu belakang yang digambar (makin banyak makin "tebal" tumpukan,
  /// tapi juga makin berat — 2–3 sudah cukup).
  final int maxBehind;

  const MyTurnDeck({
    super.key,
    required this.count,
    required this.itemBuilder,
    this.initialIndex = 0,
    this.completedIndex,
    this.threshold = 96.0,
    this.velocityThreshold = 700.0,
    this.peek = 22.0,
    this.maxBehind = 3,
  });

  @override
  State<MyTurnDeck> createState() => _MyTurnDeckState();
}

class _MyTurnDeckState extends State<MyTurnDeck>
    with SingleTickerProviderStateMixin {
  /// Urutan kartu, dari **paling depan** (indeks 0) ke paling belakang. Panjang
  /// sama dengan [MyTurnDeck.count]; isinya indeks kartu (0..count−1).
  late List<int> _order;

  /// Seret berjalan (px) saat jari menempel. Nilai positif/negatif sama-sama
  /// memajukan antrian — arah tak dibedakan, hanya besarnya.
  double _drag = 0;

  /// Geseran **vertikal** kartu depan saat diseret (px). Membuat kartu bisa
  /// diangkat/turunkan mengikuti jari — terasa hidup, tidak kaku seperti slider
  /// horizontal belaka. Dikembalikan ke 0 saat pelepasan.
  double _dragY = 0;

  /// Progress perpindahan, `0..1`: seberapa jauh antrian sudah bergeser dari
  /// susunan [_orderBefore] menuju [_orderAfter]. Mengikuti jari saat seret,
  /// lalu dianimasikan ke 1 (tuntas) atau 0 (balik).
  double _progress = 0;

  /// Sedang menganimasikan pelepasan (bukan sedang diseret).
  bool _animating = false;

  /// `true` hanya saat kartu depan sedang **meluncur masuk ke belakang** karena
  /// perpindahan tuntas. Selain keadaan ini — termasuk saat masih diseret dan
  /// saat mundur — kartu depan dipin di paling atas agar tidak tembus tumpukan.
  bool _sinking = false;

  /// Kecepatan horizontal terakhir (px/detik).
  double _velocity = 0;

  /// Susunan antrian sebelum & sesudah perpindahan. Dihitung saat seret mulai;
  /// posisi tiap kartu di-interpolasi di antara keduanya memakai [_progress],
  /// sehingga **seluruh** kartu — depan maupun belakang — bergerak bersama:
  /// yang belakang maju mendekati depan, yang depan meluncur ke paling belakang.
  List<int> _orderBefore = const [];
  List<int> _orderAfter = const [];

  /// Animasi pelepasan antrian.
  late final AnimationController _anim;
  Animation<double> _progressAnim = const AlwaysStoppedAnimation(0);

  static const Duration _animDuration = Duration(milliseconds: 340);

  /// Jeda sebelum kartu yang baru selesai menggeser ke belakang — memberi
  /// kesempatan user melihat label "Selesai dibaca" dulu, jadi perpindahannya
  /// tidak terasa mendadak.
  static const Duration _completeHoldDelay = Duration(milliseconds: 900);

  /// Timer jeda geser-selesai berjalan. Dibatalkan bila widget dibuang atau
  /// kartu lain selesai lebih dulu.
  Timer? _completeTimer;

  @override
  void initState() {
    super.initState();
    _rebuildOrder(startAt: widget.initialIndex);
    _anim = AnimationController(vsync: this, duration: _animDuration)
      ..addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(MyTurnDeck oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Kartu yang baru selesai dibaca & sedang di depan → geser halus ke belakang
    // (mengalah ke kartu berikutnya) **setelah jeda** agar user sempat melihat
    // label "Selesai dibaca" dulu. Perubahan lain tidak menggerakkan apa pun.
    final justCompleted =
        widget.completedIndex != null &&
        widget.completedIndex != oldWidget.completedIndex;
    if (justCompleted) {
      _completeTimer?.cancel();
      _completeTimer = Timer(_completeHoldDelay, () {
        if (!mounted || _animating) return;
        if (_order.isEmpty || _order.first != widget.completedIndex) return;
        _onDragStart(DragStartDetails());
        _animateRelease(complete: true);
      });
    } else if (widget.completedIndex == null) {
      // Kembali ke keadaan "tak ada yang selesai" → batalkan jeda yang menunggu.
      _completeTimer?.cancel();
      _completeTimer = null;
    }

    if (oldWidget.count != widget.count) {
      _rebuildOrder(startAt: _frontIndex);
    }
  }

  @override
  void dispose() {
    _completeTimer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  /// Bangun ulang urutan mulai dari [startAt] sebagai kartu depan.
  void _rebuildOrder({required int startAt}) {
    final start = startAt.clamp(0, widget.count <= 0 ? 0 : widget.count - 1);
    _order = [
      for (var k = 0; k < widget.count; k++) (start + k) % widget.count,
    ];
    _orderBefore = List<int>.from(_order);
    _orderAfter = List<int>.from(_order);
  }

  /// Indeks kartu yang kini di depan.
  int get _frontIndex => _order.isEmpty ? 0 : _order.first;

  void _onDragStart(DragStartDetails _) {
    if (_animating) return;
    _anim.stop();
    _velocity = 0;
    // Mulai bersih: kartu depan mengikuti jari dari posisi tengahnya.
    _drag = 0;
    _dragY = 0;
    // Kunci susunan awal & tujuan (kartu depan → paling belakang) saat seret
    // mulai, jadi posisi tiap kartu bisa di-interpolasi sepanjang seret.
    _orderBefore = List<int>.from(_order);
    _orderAfter = [..._order.sublist(1), _order.first];
  }

  void _onDragUpdate(DragUpdateDetails d, double width) {
    if (_animating) return;
    _drag += d.delta.dx;
    _dragY += d.delta.dy;
    // Arah tak dibedakan: besar seret menentukan seberapa jauh antrian bergeser.
    // Satu lebar penuh = tuntas satu langkah.
    final fraction = width <= 0 ? 0.0 : (_drag.abs() / width).clamp(0.0, 1.0);
    setState(() => _progress = fraction);
  }

  void _onDragEnd(DragEndDetails d, double width) {
    if (_animating) return;
    _velocity = d.velocity.pixelsPerSecond.dx;

    final far = _drag.abs() > widget.threshold;
    final fast = _velocity.abs() > widget.velocityThreshold;

    // Cukup jauh atau cukup cepat → tuntaskan pindah; selain itu → balik.
    _animateRelease(complete: far || fast);
  }

  void _onDragCancel() {
    if (_animating) return;
    _animateRelease(complete: false);
  }

  /// Bawa antrian ke keadaan akhir: [complete] `true` = tuntaskan pindah
  /// (progress → 1, lalu jadikan [_orderAfter] susunan tetap), `false` = balik
  /// ke semula (progress → 0). Seluruh kartu bergerak bersama.
  void _animateRelease({required bool complete}) {
    final target = complete ? 1.0 : 0.0;

    _animating = true;
    _sinking = complete;
    _progressAnim = Tween<double>(begin: _progress, end: target).animate(
      // easeOutCubic: ringan di awal, tenang di akhir.
      CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic),
    );
    _anim.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      setState(() {
        if (complete) {
          // Antrian tuntas bergeser: susunan tujuan jadi susunan tetap.
          _order = List<int>.from(_orderAfter);
        }
        _drag = 0;
        _dragY = 0;
        _progress = 0;
        _animating = false;
        _sinking = false;
        _orderBefore = List<int>.from(_order);
        _orderAfter = List<int>.from(_order);
      });
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (widget.count <= 0) return const SizedBox.shrink();
    if (widget.count == 1) return widget.itemBuilder(context, 0);

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final deepest = widget.maxBehind.clamp(0, widget.count - 1);
            final topInset = widget.peek * deepest;

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: _onDragStart,
              onHorizontalDragUpdate: (d) => _onDragUpdate(d, width),
              onHorizontalDragEnd: (d) => _onDragEnd(d, width),
              onHorizontalDragCancel: _onDragCancel,
              child: Padding(
                padding: EdgeInsets.only(top: topInset),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: _deckChildren(context, width),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: QurafySpacing.space4),
        _DeckPositionDots(count: widget.count, activeIndex: _frontIndex),
        const SizedBox(height: QurafySpacing.space2),
        Text(
          _hint(),
          textAlign: TextAlign.center,
          style: context.typography.caption.copyWith(
            color: context.colors.faint,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }

  /// Susun seluruh kartu. Tiap kartu punya **kedalaman**: 0 = depan, 1 = tepat
  /// di belakangnya, dst. Kedalaman tiap kartu di-interpolasi dari susunan
  /// [_orderBefore] menuju [_orderAfter] memakai [_progress] (saat seret) atau
  /// nilai animasinya (saat pelepasan) — jadi saat kartu depan ditarik, kartu
  /// belakang **ikut maju**; saat ditarik balik, mereka **mundur lagi**.
  List<Widget> _deckChildren(BuildContext context, double width) {
    final deepest = widget.maxBehind.clamp(0, widget.count - 1).toDouble();
    final t = (_animating ? _progressAnim.value : _progress).clamp(0.0, 1.0);

    // Kedalaman tiap kartu pada susunan awal & tujuan.
    final dStart = <int, double>{};
    for (var k = 0; k < _orderBefore.length; k++) {
      dStart[_orderBefore[k]] = k.toDouble();
    }
    final dEnd = <int, double>{};
    for (var k = 0; k < _orderAfter.length; k++) {
      dEnd[_orderAfter[k]] = k.toDouble();
    }

    final entries =
        <(double, bool, Widget)>[]; // (kedalaman, kartuDepan?, kartu)

    for (final cardIndex in dStart.keys) {
      final d0 = dStart[cardIndex]!;
      final d1 = dEnd[cardIndex] ?? d0;
      final depth = d0 + (d1 - d0) * t;

      // Geseran kartu depan saat diseret: mengikuti jari (horizontal **dan**
      // vertikal), lalu menyusut ke 0 saat antrian tuntas bergeser (kartu masuk
      // tumpukan). Vertikal inilah yang membuat kartu bisa diangkat/diturunkan.
      final isFrontCard = d0 == 0;
      final dx = isFrontCard ? _drag * (1 - t) : null;
      final dy = isFrontCard ? _dragY * (1 - t) : null;

      // Kartu depan selalu digambar (agar tak "hilang" saat meluncur ke
      // belakang); sisanya hanya bila masih dalam jendela tumpukan.
      if (!isFrontCard && depth > deepest + 0.5) continue;

      entries.add((
        depth,
        isFrontCard,
        _DeckCard(
          depth: depth,
          dxOverride: dx,
          dyOverride: dy,
          peek: widget.peek,
          width: width,
          maxDepth: deepest,
          child: widget.itemBuilder(context, cardIndex),
        ),
      ));
    }

    // Urutkan agar tergambar benar:
    //  - kecuali saat kartu depan sedang **meluncur masuk ke belakang**
    //    ([_sinking], yakni perpindahan tuntas), kartu depan **dipin di paling
    //    atas** — jangan tembus tumpukan selama jari masih menempel maupun saat
    //    mundur;
    //  - saat [_sinking], urut normal berdasar kedalaman: kartu depan boleh
    //    tenggelam ke belakang.
    // Sisanya selalu diurut menurun berdasar kedalaman — paling belakang dulu.
    entries.sort((a, b) {
      if (!_sinking) {
        final af = a.$2 ? 1 : 0;
        final bf = b.$2 ? 1 : 0;
        if (af != bf) return af - bf; // non-depan dulu, depan terakhir
      }
      return b.$1.compareTo(a.$1);
    });

    return [for (final (_, _, child) in entries) child];
  }

  String _hint() {
    final front = _frontIndex;
    final isFirst = front == 0;
    final isLast = front == widget.count - 1;

    // Kartu depan = giliran paling mendesak. Yang di belakangnya giliran
    // berikutnya (belum tiba), yang lebih tua giliran yang sudah terlewat.
    if (isFirst && isLast) {
      return 'Ini satu-satunya giliranmu saat ini';
    }
    if (isFirst) {
      return 'Giliran terdekat · geser untuk lihat yang lain';
    }
    if (isLast) {
      return 'Giliran terlama di sini · geser untuk yang lebih baru';
    }
    return 'Geser kiri atau kanan untuk melihat jadwal yang terlewat';
  }
}

/// Satu kartu pada tumpukan. [depth] adalah jarak dari kartu depan dalam satuan
/// **slot antrian**, boleh pecahan saat transisi:
///  - `0`  = kartu depan (paling besar, di tengah, tak diintip);
///  - `>0` = kartu di belakang (diperkecil, naik ke atas).
///
/// [dxOverride] bila bukan null = geseran horizontal paksa (px) — dipakai untuk
/// kartu depan yang mengikuti jari, dan untuk kartu yang baru dilepas saat
/// meluncur ke slot belakang. Bila null, posisi horizontal ditentukan murni oleh
/// [depth] (kartu antrian tak bergeser ke samping — hanya naik & mengecil).
///
/// [dyOverride] bila bukan null = geseran vertikal paksa (px) — kartu depan bisa
/// **diangkat/diturunkan** mengikuti jari, jadi terasa hidup, bukan sekadar
/// digeser kiri-kanan.
///
/// Rotasi ringan mengikuti [dxOverride] relatif lebar, jadi terasa digerakkan
/// tangan, bukan digeser robot.
///
/// Sengaja **tanpa `Opacity`** — tidak diredupkan. `IgnorePointer` memastikan
/// kartu belakang tak bisa diketik; hanya kartu depan interaktif.
class _DeckCard extends StatelessWidget {
  final double depth;
  final double? dxOverride;
  final double? dyOverride;
  final double peek;
  final double width;
  final Widget child;

  /// Kedalaman maksimum yang "diperhitungkan" untuk tinggi & skala — mencegah
  /// kartu yang sedang meluncur jauh ke belakang (mis. ke slot terakhir
  /// antrian) menanjak keluar tumpukan dan menimpa konten di atasnya.
  final double maxDepth;

  const _DeckCard({
    required this.depth,
    required this.dxOverride,
    required this.dyOverride,
    required this.peek,
    required this.width,
    required this.maxDepth,
    required this.child,
  });

  /// Rotasi maksimum saat kartu diseret sejauh satu lebar (radian, ~7°).
  static const double _maxAngle = 0.12;

  @override
  Widget build(BuildContext context) {
    final dx = dxOverride ?? 0;
    // Geseran vertikal hanya saat diseret (kartu diangkat/diturunkan jari).
    final dy = dyOverride ?? 0;
    // Rotasi mengikuti geseran horizontal, dengan redaman lembut agar tak liar
    // saat dx besar.
    final angle = width <= 0 ? 0.0 : (dx / width).clamp(-1.0, 1.0) * _maxAngle;

    // Kedalaman yang dibatasi: kartu di luar jendela tumpukan "menumpuk" pada
    // kedalaman maksimum, bukan terus menanjak.
    final visualDepth = depth.abs().clamp(0.0, maxDepth);
    final scale = (1 - 0.03 * visualDepth).clamp(0.85, 1.0);
    // Negatif = ke atas: kartu belakang mengintip dari atas kartu depan.
    final rise = -peek * visualDepth;
    // Kartu yang sedang diseret (punya geseran) tetap interaktif walau
    // kedalamannya sementara membesar di tengah animasi.
    final isInteractive = dxOverride != null || depth.abs() < 0.001;

    return Transform.translate(
      offset: Offset(dx, rise + dy),
      child: Transform.rotate(
        angle: angle,
        child: Transform.scale(
          scale: scale,
          alignment: Alignment.topCenter,
          child: IgnorePointer(ignoring: !isInteractive, child: child),
        ),
      ),
    );
  }
}

/// Titik penanda posisi pada tumpukan: satu titik per kartu, yang aktif lebih
/// tebal dan berwarna. Tenang — sekadar memberi tahu ada berapa kartu, bukan
/// kontrol.
class _DeckPositionDots extends StatelessWidget {
  final int count;
  final int activeIndex;

  const _DeckPositionDots({required this.count, required this.activeIndex});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(horizontal: 3.0),
            width: i == activeIndex ? 18.0 : 6.0,
            height: 6.0,
            decoration: BoxDecoration(
              color: i == activeIndex ? colors.accent : colors.edgeSoft,
              borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
            ),
          ),
      ],
    );
  }
}
