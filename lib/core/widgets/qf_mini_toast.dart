import 'dart:async';

import 'package:flutter/material.dart';

import '../design_system/spacing.dart';
import '../extensions/context_extension.dart';
import '../monitoring/alice_service.dart' show navigatorKey;
import 'cards/qf_plan_surface.dart';

/// Toast kecil di bagian bawah layar untuk perubahan status ringan.
///
/// Berbeda dengan `QfSnackBar` (banner dari atas untuk pesan umum), toast ini
/// ringkas, netral, dan tidak menutupi header. Ikon bisa diberi aksen hijau
/// untuk status aktif, atau abu untuk status berhenti.
class QfMiniToast {
  QfMiniToast._();

  static OverlayEntry? _current;

  static void show(
    BuildContext context,
    String message, {
    required IconData icon,
    bool accent = false,
    Color? iconColor,
    double bottomOffset = 28.0,
  }) {
    // Satu toast pada satu waktu: toast sebelumnya dibuang supaya tidak
    // bertumpuk saat pause/play terjadi berdekatan.
    final previous = _current;
    _current = null;
    if (previous != null && previous.mounted) previous.remove();

    // Pemanggil di `MaterialApp.builder` (mis. listener di akar aplikasi)
    // berada di atas Navigator, jadi belum punya Overlay sendiri.
    final overlay =
        Overlay.maybeOf(context, rootOverlay: true) ??
        navigatorKey.currentState?.overlay;
    if (overlay == null) return;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (toastContext) => _MiniToastOverlay(
        message: message,
        icon: icon,
        accent: accent,
        iconColor: iconColor,
        bottomOffset: bottomOffset,
        onDismissed: () {
          if (entry.mounted) entry.remove();
          if (identical(_current, entry)) _current = null;
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }
}

class _MiniToastOverlay extends StatefulWidget {
  final String message;
  final IconData icon;
  final bool accent;
  final Color? iconColor;

  /// Jarak dari tepi bawah area aman. Layar dengan kontrol mengambang di bawah
  /// (mis. bar muraja'ah) mengisinya agar toast tidak tertutup elemen gelap itu.
  final double bottomOffset;

  final VoidCallback onDismissed;

  const _MiniToastOverlay({
    required this.message,
    required this.icon,
    required this.accent,
    required this.onDismissed,
    required this.bottomOffset,
    this.iconColor,
  });

  @override
  State<_MiniToastOverlay> createState() => _MiniToastOverlayState();
}

class _MiniToastOverlayState extends State<_MiniToastOverlay> {
  static const Duration _visibleFor = Duration(milliseconds: 1800);
  static const Duration _fade = Duration(milliseconds: 180);

  bool _shown = false;
  Timer? _hideTimer;
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _shown = true);
      _hideTimer = Timer(_visibleFor, () {
        if (!mounted) return;
        setState(() => _shown = false);
        _dismissTimer = Timer(_fade, widget.onDismissed);
      });
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _dismissTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Positioned(
      left: 0,
      right: 0,
      bottom: MediaQuery.paddingOf(context).bottom + widget.bottomOffset,
      child: IgnorePointer(
        child: Center(
          child: AnimatedSlide(
            offset: _shown ? Offset.zero : const Offset(0, 0.3),
            duration: _fade,
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: _shown ? 1.0 : 0.0,
              duration: _fade,
              // Material menutup DefaultTextStyle aplikasi, supaya teks tidak
              // memakai gaya error (garis bawah kuning) di dalam overlay.
              child: Material(
                type: MaterialType.transparency,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width - 48.0,
                  ),
                  child: QfPlanSurface(
                    radius: QurafySpacing.radiusPill,
                    expandWidth: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: QurafySpacing.space3,
                      vertical: 8.0,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.icon,
                          size: 14.0,
                          color:
                              widget.iconColor ??
                              (widget.accent
                                  ? colors.accent
                                  : Colors.white.withValues(alpha: 0.55)),
                        ),
                        const SizedBox(width: 8.0),
                        Flexible(
                          child: Text(
                            widget.message,
                            style: typography.caption.copyWith(
                              fontSize: 12.0,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
