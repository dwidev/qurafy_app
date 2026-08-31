import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

class PhysicalTimerPage extends StatefulWidget {
  final bool initialFocusMode;

  const PhysicalTimerPage({super.key, this.initialFocusMode = false});

  @override
  State<PhysicalTimerPage> createState() => _PhysicalTimerPageState();
}

class _PhysicalTimerPageState extends State<PhysicalTimerPage> {
  late bool _isFocusMode;
  late int _secondsElapsed;
  Timer? _timer;
  bool _isPlaying = true;

  @override
  void initState() {
    super.initState();
    _isFocusMode = widget.initialFocusMode;
    _secondsElapsed = 0;
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_isPlaying) {
        setState(() {
          _secondsElapsed++;
        });
      }
    });
  }

  void _togglePlayPause() {
    setState(() {
      _isPlaying = !_isPlaying;
    });
  }

  String _formatDuration(int totalSeconds) {
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<bool?> _showExitConfirmDialog(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.edge, width: 1),
        ),
        title: Text(
          'Keluar Sesi Fokus?',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
          ),
        ),
        content: Text(
          'Keluar sekarang akan menonaktifkan penguncian sistem dan menghentikan pencatatan waktu membaca fisik Anda.',
          style: typography.body.copyWith(color: colors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Batal',
              style: typography.body.copyWith(color: colors.muted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Keluar & Matikan',
              style: typography.body.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _completeReading() async {
    final colors = context.colors;
    final typography = context.typography;

    // Show a success dialog
    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.edge, width: 1),
        ),
        title: Row(
          children: [
            Icon(LucideIcons.checkCircle, color: colors.accent, size: 24),
            const SizedBox(width: 8),
            Text(
              'Membaca Selesai!',
              style: typography.heading.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.ink,
              ),
            ),
          ],
        ),
        content: Text(
          'Selamat! Target membaca fisik Anda hari ini telah tercatat. Durasi fokus: ${_formatDuration(_secondsElapsed)}.',
          style: typography.body.copyWith(color: colors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: Text(
              'Mantap',
              style: typography.body.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    return PopScope(
      canPop: !_isFocusMode,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final confirm = await _showExitConfirmDialog(context);
        if (confirm == true && mounted) {
          context.pop();
        }
      },
      child: Scaffold(
        backgroundColor: colors.paper,
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              // Focus Mode Indicator Banner
              if (_isFocusMode)
                Container(
                  color: colors.accent,
                  padding: EdgeInsets.only(top: statusBarHeight + 6, bottom: 8),
                  width: double.infinity,
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          LucideIcons.lock,
                          color: colors.onAccent,
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'FOCUS MODE AKTIF • PERANGKAT DIKUNCI',
                          style: typography.caption.copyWith(
                            color: colors.onAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Header
              Padding(
                padding: EdgeInsets.only(
                  top: _isFocusMode ? 16 : statusBarHeight + 16,
                  left: 16,
                  right: 16,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: Icon(
                        LucideIcons.chevronLeft,
                        color: colors.ink,
                        size: 24,
                      ),
                      onPressed: () async {
                        if (_isFocusMode) {
                          final confirm = await _showExitConfirmDialog(context);
                          if (confirm == true && mounted) {
                            context.pop();
                          }
                        } else {
                          context.pop();
                        }
                      },
                    ),
                    Text(
                      'Sesi Quran Fisik',
                      style: typography.heading.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 48), // Spacer to balance back button
                  ],
                ),
              ),

              const Spacer(),

              // Timer Display
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: _togglePlayPause,
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.surface,
                          border: Border.all(
                            color: _isPlaying ? colors.accent : colors.edge,
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: colors.ink.withValues(alpha: 0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _formatDuration(_secondsElapsed),
                                style: typography.heading.copyWith(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w700,
                                  color: colors.ink,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _isPlaying
                                        ? LucideIcons.pause
                                        : LucideIcons.play,
                                    size: 12,
                                    color: colors.muted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _isPlaying
                                        ? 'TAP UNTUK PAUSE'
                                        : 'TAP UNTUK MULAI',
                                    style: typography.caption.copyWith(
                                      color: colors.muted,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Target Card Details
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(QurafySpacing.space4),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.edgeSoft, width: 1.0),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            LucideIcons.target,
                            color: colors.accent,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'TARGET HARI INI',
                            style: typography.caption.copyWith(
                              color: colors.accent,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Al-Baqarah 21 → 30',
                        style: typography.fontVoice.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: colors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Buka mushaf Al-Quran fisik Anda pada halaman / surah di atas.',
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 12,
                        ),
                        textAlign: .center,
                      ),
                    ],
                  ),
                ),
              ),

              const Spacer(),

              // Action Buttons
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          if (_isFocusMode) {
                            final confirm = await _showExitConfirmDialog(
                              context,
                            );
                            if (confirm == true && mounted) {
                              context.pop();
                            }
                          } else {
                            context.pop();
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: colors.edge, width: 1.0),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Batal',
                          style: typography.body.copyWith(
                            color: colors.muted,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _completeReading,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.accent,
                          foregroundColor: colors.onAccent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          'Selesai Membaca',
                          style: typography.body.copyWith(
                            color: colors.onAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
