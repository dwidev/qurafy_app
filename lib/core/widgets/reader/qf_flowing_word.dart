import 'package:flutter/material.dart';

import '../../design_system/colors.dart';

class QfFlowingWord extends StatefulWidget {
  final String text;

  /// Span berwarna pengganti [text] (mis. warna tajwid per huruf). Bila diisi,
  /// kata yang belum tersentuh audio tetap memakai warna span; kata aktif tetap
  /// disapu accent seperti flowing biasa, dan kata lewat menjadi accent.
  final List<InlineSpan>? spans;

  final bool isCurrent;
  final bool isPast;
  final Duration? duration;
  final TextStyle baseStyle;
  final QurafyColors colors;

  /// Warna sapuan kata berjalan. Bila null memakai `colors.accent`; tema
  /// mushaf mengirim warna khusus agar sapuan tetap tegas di atas kertasnya.
  final Color? flowColor;

  /// Tambahkan spasi setelah teks (dipakai `Wrap` di reader ayat). Matikan
  /// untuk layout justified mushaf yang mengatur jarak antar kata sendiri.
  final bool trailingSpace;

  /// Progres awal sapuan (0..1) saat kata ini mulai aktif. Dipakai untuk
  /// menyelaraskan animasi dengan posisi audio yang sebenarnya, sehingga
  /// sapuan tidak tertinggal/terlalu cepat dari bacaan.
  final double startProgress;

  /// Area cat tambahan di luar kotak teks (px). Harakat dan tanda waqf bisa
  /// menonjol keluar kotak teks; tanpa area ini bagian tersebut tidak ikut
  /// tersapu `ShaderMask` dan tetap hitam sampai kata dianggap lewat. `0` =
  /// tanpa perluasan (dipakai saat style sudah punya line-height besar).
  final double maskBleed;

  const QfFlowingWord({
    super.key,
    required this.text,
    this.spans,
    required this.isCurrent,
    required this.isPast,
    this.duration,
    required this.baseStyle,
    required this.colors,
    this.flowColor,
    this.trailingSpace = true,
    this.startProgress = 0.0,
    this.maskBleed = 0.0,
  });

  @override
  State<QfFlowingWord> createState() => _QfFlowingWordState();
}

class _QfFlowingWordState extends State<QfFlowingWord>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    final effectiveDuration =
        widget.duration != null && widget.duration! > Duration.zero
        ? widget.duration!
        : const Duration(milliseconds: 450);

    _controller = AnimationController(vsync: this, duration: effectiveDuration);

    if (widget.isPast) {
      _controller.value = 1.0;
    } else if (widget.isCurrent) {
      _controller.forward(from: _initialProgress);
    }
  }

  /// Progres audio aktual, dibatasi supaya animasi tidak berdurasi nol saat
  /// posisi sudah lewat akhir segmen.
  double get _initialProgress => widget.startProgress.clamp(0.0, 0.95);

  @override
  void didUpdateWidget(covariant QfFlowingWord oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.duration != oldWidget.duration) {
      final effectiveDuration =
          widget.duration != null && widget.duration! > Duration.zero
          ? widget.duration!
          : const Duration(milliseconds: 450);
      _controller.duration = effectiveDuration;
    }

    if (widget.isPast) {
      if (_controller.value < 1.0) {
        _controller.value = 1.0;
      }
    } else if (widget.isCurrent) {
      if (!oldWidget.isCurrent) {
        _controller.forward(from: _initialProgress);
      } else if (widget.startProgress > _controller.value) {
        // Posisi audio bisa tiba setelah status kata aktif pada tick yang sama;
        // susulkan sapuan agar tidak tertinggal dari bacaan.
        _controller.forward(from: widget.startProgress.clamp(0.0, 0.95));
      }
    } else {
      if (_controller.value > 0.0) {
        _controller.value = 0.0;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.trailingSpace ? '${widget.text} ' : widget.text;
    final spans = widget.spans;
    final flow = widget.flowColor ?? widget.colors.accent;

    // Mode tajwid: warna aturan tidak pernah diganti. Kata aktif hanya diberi
    // lapisan accent transparan berbentuk huruf yang merambat mengikuti audio.
    if (spans != null) return _buildTajweedWord(spans, flow);

    // 1. Kata yang belum aktif sama sekali: Render Text murni tanpa ShaderMask
    if (!widget.isCurrent && !widget.isPast) {
      return Text(
        text,
        style: widget.baseStyle.copyWith(color: widget.colors.ink),
        textDirection: TextDirection.rtl,
      );
    }

    // 2. Kata yang sudah selesai dibaca: Render Text murni warna aksen
    if (widget.isPast) {
      return Text(
        text,
        style: widget.baseStyle.copyWith(color: flow),
        textDirection: TextDirection.rtl,
      );
    }

    // 3. Kata yang sedang aktif dibaca: Animasi sapuan gradien mengalir
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final sweep = _controller.value;
        const bandWidth = 0.15;

        final double stop1 = sweep.clamp(0.0, 1.0);
        final double stop2 = (sweep + bandWidth).clamp(0.0, 1.0);

        return _BleedShaderMask(
          verticalBleed: widget.maskBleed,
          horizontalBleed: widget.maskBleed * 0.35,
          shaderCallback: (Rect bounds) {
            return LinearGradient(
              begin: Alignment.centerRight,
              end: Alignment.centerLeft,
              colors: [flow, flow, widget.colors.ink, widget.colors.ink],
              stops: [0.0, stop1, stop2, 1.0],
            ).createShader(bounds);
          },
          blendMode: BlendMode.srcIn,
          child: Text(
            text,
            style: widget.baseStyle,
            textDirection: TextDirection.rtl,
          ),
        );
      },
    );
  }

  /// Kata bermode tajwid mengikuti gaya flowing biasa: kata lewat berwarna
  /// accent, kata aktif disapu accent. Bedanya, bagian kata aktif yang belum
  /// tersentuh sapuan dan kata yang belum dibaca tetap memakai warna tajwid.
  Widget _buildTajweedWord(List<InlineSpan> spans, Color flow) {
    if (!widget.isCurrent && !widget.isPast) return _richText(spans);

    if (widget.isPast) {
      return Text(
        widget.trailingSpace ? '${widget.text} ' : widget.text,
        style: widget.baseStyle.copyWith(color: flow),
        textDirection: TextDirection.rtl,
      );
    }

    final base = _richText(spans);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final sweep = _controller.value;
        const bandWidth = 0.15;

        final double stop1 = sweep.clamp(0.0, 1.0);
        final double stop2 = (sweep + bandWidth).clamp(0.0, 1.0);
        final accent = flow;
        final clear = accent.withValues(alpha: 0.0);

        return Stack(
          children: [
            base,
            _BleedShaderMask(
              verticalBleed: widget.maskBleed,
              horizontalBleed: widget.maskBleed * 0.35,
              shaderCallback: (Rect bounds) {
                return LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [accent, accent, clear, clear],
                  stops: [0.0, stop1, stop2, 1.0],
                ).createShader(bounds);
              },
              blendMode: BlendMode.srcIn,
              child: _richText(spans),
            ),
          ],
        );
      },
    );
  }

  /// Merender span berwarna kata; spasi antarkata ditambahkan di luar span agar
  /// jarak `Wrap` tetap sama seperti teks biasa.
  Widget _richText(List<InlineSpan> spans) {
    return Text.rich(
      TextSpan(
        children: [
          ...spans,
          if (widget.trailingSpace) const TextSpan(text: ' '),
        ],
      ),
      style: widget.baseStyle,
      textDirection: TextDirection.rtl,
    );
  }
}

/// [ShaderMask] yang area catnya dilebarkan tanpa mengubah ukuran layout.
///
/// Harakat dan tanda waqf dapat menonjol keluar kotak teks, terutama pada gaya
/// baris mushaf yang line-height-nya rapat. Tanpa area tambahan, bagian yang
/// menonjol tidak tersentuh shader dan tetap berwarna tinta sampai kata
/// digambar ulang sebagai teks biasa. Salinan teks tak terlihat di belakang
/// menjaga ukuran layout tetap sama agar baris tidak bergeser.
class _BleedShaderMask extends StatelessWidget {
  final Widget child;
  final double verticalBleed;
  final double horizontalBleed;
  final Shader Function(Rect bounds) shaderCallback;
  final BlendMode blendMode;

  const _BleedShaderMask({
    required this.child,
    required this.verticalBleed,
    required this.horizontalBleed,
    required this.shaderCallback,
    required this.blendMode,
  });

  @override
  Widget build(BuildContext context) {
    if (verticalBleed <= 0 && horizontalBleed <= 0) {
      return ShaderMask(
        shaderCallback: shaderCallback,
        blendMode: blendMode,
        child: child,
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ExcludeSemantics(child: Opacity(opacity: 0.0, child: child)),
        Positioned(
          left: -horizontalBleed,
          right: 0.0,
          top: -verticalBleed,
          bottom: -verticalBleed,
          child: ShaderMask(
            shaderCallback: shaderCallback,
            blendMode: blendMode,
            child: Padding(
              padding: EdgeInsets.only(
                left: horizontalBleed,
                top: verticalBleed,
                bottom: verticalBleed,
              ),
              child: child,
            ),
          ),
        ),
      ],
    );
  }
}
