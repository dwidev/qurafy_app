import 'package:flutter/material.dart';

import '../../design_system/colors.dart';

class QfFlowingWord extends StatefulWidget {
  final String text;
  final bool isCurrent;
  final bool isPast;
  final Duration? duration;
  final TextStyle baseStyle;
  final QurafyColors colors;

  /// Tambahkan spasi setelah teks (dipakai `Wrap` di reader ayat). Matikan
  /// untuk layout justified mushaf yang mengatur jarak antar kata sendiri.
  final bool trailingSpace;

  const QfFlowingWord({
    super.key,
    required this.text,
    required this.isCurrent,
    required this.isPast,
    this.duration,
    required this.baseStyle,
    required this.colors,
    this.trailingSpace = true,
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
      _controller.forward(from: 0.0);
    }
  }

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
        _controller.forward(from: 0.0);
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
        style: widget.baseStyle.copyWith(color: widget.colors.accent),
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

        return ShaderMask(
          shaderCallback: (Rect bounds) {
            return LinearGradient(
              begin: Alignment.centerRight,
              end: Alignment.centerLeft,
              colors: [
                widget.colors.accent,
                widget.colors.accent,
                widget.colors.ink,
                widget.colors.ink,
              ],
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
}
