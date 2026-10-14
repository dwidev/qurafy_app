import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../extensions/context_extension.dart';

/// Kepala navigasi rentang waktu reusable: panah kiri/kanan dengan label periode
/// di tengah (mis. "September 2026", "Minggu ini", "Tahun 2026").
///
/// Menangani **debounce** di dalamnya: saat panah diklik-klik cepat, hanya tap
/// terakhir (setelah pengguna berhenti) yang memicu callback API.
///
/// Dua tingkat callback supaya label bisa bergeser **seketika** tanpa menunggu
/// debounce, sementara request ke server tetap ditahan:
/// - [onPrevious]/[onNext] — dipanggil **setelah debounce** (panggil API).
/// - [onPreviousTap]/[onNextTap] — dipanggil **segera** saat ditekan (opsional;
///   untuk menggeser label/offset lokal di pemanggil).
class PeriodNavigatorHeader extends StatefulWidget {
  final String label;

  /// `true` = panah kanan redup & nonaktif (sudah di batas atas, mis. bulan
  /// berjalan / tahun berjalan).
  final bool isNextDisabled;

  /// Callback API panah kiri, dipanggil setelah [debounceDelay] berhenti klik.
  final VoidCallback? onPrevious;

  /// Callback API panah kanan, dipanggil setelah [debounceDelay] berhenti klik.
  final VoidCallback? onNext;

  /// Dipanggil segera saat panah kiri ditekan (sebelum debounce) — untuk
  /// menggeser label/offset lokal tanpa menunggu server.
  final VoidCallback? onPreviousTap;

  /// Dipanggil segera saat panah kanan ditekan (sebelum debounce).
  final VoidCallback? onNextTap;

  /// Jeda debounce antar-tap. Bawaan 400ms (konsisten di seluruh fitur).
  final Duration debounceDelay;

  /// Tooltip panah kiri (aksesibilitas & pencarian di test). Bawaan "Sebelumnya".
  final String previousTooltip;

  /// Tooltip panah kanan. Bawaan "Berikutnya".
  final String nextTooltip;

  const PeriodNavigatorHeader({
    super.key,
    required this.label,
    this.isNextDisabled = false,
    this.onPrevious,
    this.onNext,
    this.onPreviousTap,
    this.onNextTap,
    this.debounceDelay = const Duration(milliseconds: 400),
    this.previousTooltip = 'Sebelumnya',
    this.nextTooltip = 'Berikutnya',
  });

  @override
  State<PeriodNavigatorHeader> createState() => _PeriodNavigatorHeaderState();
}

class _PeriodNavigatorHeaderState extends State<PeriodNavigatorHeader> {
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  /// Jalankan [immediate] sekarang, lalu jadwalkan [settled] dengan debounce.
  void _navigate(VoidCallback? immediate, VoidCallback? settled) {
    immediate?.call();
    _debounce?.cancel();
    _debounce = Timer(widget.debounceDelay, () {
      if (!mounted) return;
      settled?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final hasPrevious =
        widget.onPrevious != null || widget.onPreviousTap != null;
    final hasNext = widget.onNext != null || widget.onNextTap != null;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          onPressed: hasPrevious
              ? () => _navigate(widget.onPreviousTap, widget.onPrevious)
              : null,
          tooltip: widget.previousTooltip,
          icon: Icon(
            LucideIcons.chevronLeft,
            size: 20,
            color: hasPrevious ? colors.ink : colors.faint,
          ),
          splashRadius: 20,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          padding: EdgeInsets.zero,
        ),
        Expanded(
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.body,
            ),
          ),
        ),
        IconButton(
          onPressed: (widget.isNextDisabled || !hasNext)
              ? null
              : () => _navigate(widget.onNextTap, widget.onNext),
          tooltip: widget.nextTooltip,
          icon: Icon(
            LucideIcons.chevronRight,
            size: 20,
            color: !widget.isNextDisabled && hasNext
                ? colors.ink
                : colors.faint,
          ),
          splashRadius: 20,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          padding: EdgeInsets.zero,
        ),
      ],
    );
  }
}
