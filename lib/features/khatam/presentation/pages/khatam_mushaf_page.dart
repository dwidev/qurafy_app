import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/reader/qf_mushaf_shell.dart';
import '../../../quran/domain/entities/position.dart';
import '../../../../core/widgets/reader/mushaf/mushaf_gesture_hint_overlay.dart';
import '../../../../core/widgets/reader/mushaf/qf_mushaf_header.dart';

/// Reader mushaf mode sesi plan khatam.
///
/// Menambahkan perilaku sesi di atas [QfMushafShell]: timer bacaan, panduan
/// gestur pembuka, modal konfirmasi target, batas halaman target, dan blur ayat
/// setelah target harian.
class KhatamMushafPage extends StatefulWidget {
  final int initialPage;

  /// Judul plan (mis. "Target Khatam Ramadhan").
  final String? planTitle;

  /// Rincian target hari ini (mis. "Al-Baqarah 1 → 10").
  final String? targetTitle;

  /// ID jadwal plan, dipakai untuk integrasi simpan sesi.
  final String? scheduleId;

  /// Posisi awal bacaan.
  final Position? startPosition;

  /// Posisi akhir bacaan. Membatasi swipe dan memblur ayat setelahnya.
  final Position? endPosition;

  const KhatamMushafPage({
    super.key,
    this.initialPage = 1,
    this.planTitle,
    this.targetTitle,
    this.scheduleId,
    this.startPosition,
    this.endPosition,
  });

  @override
  State<KhatamMushafPage> createState() => _KhatamMushafPageState();
}

class _KhatamMushafPageState extends State<KhatamMushafPage> {
  Timer? _sessionTimer;
  int _secondsElapsed = 0;
  bool _isTimerRunning = false;

  bool _showOverlay = true;
  bool _hasConfirmedTarget = false;

  late int _activePage;

  @override
  void initState() {
    super.initState();
    _activePage = widget.initialPage;
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    super.dispose();
  }

  void _startSessionTimer() {
    setState(() => _isTimerRunning = true);
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() => _secondsElapsed++);
      }
    });
  }

  void _toggleTimer() {
    setState(() {
      if (_isTimerRunning) {
        _sessionTimer?.cancel();
        _isTimerRunning = false;
      } else {
        _startSessionTimer();
      }
    });
  }

  String _formatTimer(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    final mStr = minutes.toString().padLeft(2, '0');
    final sStr = seconds.toString().padLeft(2, '0');
    return '$mStr:$sStr';
  }

  void _dismissOverlay() {
    if (!_showOverlay) return;
    setState(() => _showOverlay = false);
    if (!_hasConfirmedTarget) {
      _showTargetConfirmationDialog();
    }
  }

  /// Menampilkan modal konfirmasi target bacaan sebelum sesi dimulai.
  void _showTargetConfirmationDialog() {
    _hasConfirmedTarget = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          final colors = dialogContext.colors;
          final typography = dialogContext.typography;

          return AlertDialog(
            backgroundColor: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: colors.edgeSoft, width: 1.0),
            ),
            titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    LucideIcons.bookOpenCheck,
                    size: 20,
                    color: colors.accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Konfirmasi Target Bacaan',
                    style: typography.heading.copyWith(
                      fontSize: 16.0,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                    ),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.planTitle ?? 'Target Khatam',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 10.0,
                  ),
                  decoration: BoxDecoration(
                    color: colors.paper,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.edgeSoft, width: 1.0),
                  ),
                  child: Row(
                    children: [
                      Icon(LucideIcons.flag, size: 16, color: colors.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.targetTitle ?? 'Halaman $_activePage',
                          style: typography.body.copyWith(
                            fontSize: 14.0,
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Timer sesi membaca akan mulai berjalan begitu kamu menekan tombol di bawah.',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                    height: 1.4,
                  ),
                ),
              ],
            ),
            actions: [
              Row(
                children: [
                  Expanded(
                    child: QfButton(
                      label: 'Mulai Membaca',
                      variant: QfButtonVariant.dark,
                      size: QfButtonSize.md,
                      expand: true,
                      onPressed: () {
                        Navigator.of(dialogContext).pop(true);
                        _startSessionTimer();
                      },
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return QfMushafShell(
      initialPage: widget.initialPage,
      maxPage: widget.endPosition?.page ?? 604,
      targetEndPosition: widget.endPosition,
      onUserInteraction: _dismissOverlay,
      onPageChanged: (page) {
        if (page != _activePage) setState(() => _activePage = page);
      },
      overlay: _showOverlay
          ? MushafGestureHintOverlay(onDismiss: _dismissOverlay)
          : null,
      headerBuilder: (context, info) {
        final surah = info.page?.surahsOnPage.firstOrNull;
        return QfMushafHeader(
          surahName: surah?.nameSimple ?? '',
          surahNameArabic: surah?.nameArabic ?? '',
          pageNumber: info.page?.pageNumber ?? info.activePage,
          juzNumber: info.page?.juzNumber ?? 1,
          timerText: _formatTimer(_secondsElapsed),
          isTimerRunning: _isTimerRunning,
          onToggleTimer: _toggleTimer,
          targetTitle: widget.targetTitle ?? widget.planTitle,
          onBackPressed: () => context.pop(),
        );
      },
    );
  }
}
