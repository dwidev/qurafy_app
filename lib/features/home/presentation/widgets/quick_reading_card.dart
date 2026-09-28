import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class QuickReadingCard extends StatefulWidget {
  final VoidCallback? onTap;
  final VoidCallback? onViewSessions;
  final VoidCallback? onRecoveryTap;
  final VoidCallback? onPausedTap;
  final String? tagText;
  final String? rangeText;
  final String? pageText;
  final String? juzText;
  final String? timeText;
  final String? arabicText;
  final int sessionCount;
  final int totalSessionMinutes;
  final String? lastReadDescription;
  final bool isCompleted;
  final bool isUpcoming;
  final bool isLocked;

  /// Rencana sedang dijeda: target hari ini tidak ditawarkan, tetapi halaman
  /// jeda tetap bisa dibuka dari sini.
  final bool isPaused;

  const QuickReadingCard({
    super.key,
    this.onTap,
    this.onViewSessions,
    this.onRecoveryTap,
    this.onPausedTap,
    this.tagText,
    this.rangeText,
    this.pageText,
    this.juzText,
    this.timeText,
    this.arabicText,
    this.sessionCount = 0,
    this.totalSessionMinutes = 0,
    this.lastReadDescription,
    this.isCompleted = false,
    this.isUpcoming = false,
    this.isLocked = false,
    this.isPaused = false,
  });

  @override
  State<QuickReadingCard> createState() => _QuickReadingCardState();
}

class _QuickReadingCardState extends State<QuickReadingCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _arrowController;
  late final Animation<double> _arrowAnimation;

  @override
  void initState() {
    super.initState();
    _arrowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _arrowAnimation = Tween<double>(begin: 0.0, end: 4.0).animate(
      CurvedAnimation(parent: _arrowController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _arrowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;
    final hasSessions = widget.sessionCount > 0;
    final isMuted = widget.isLocked || widget.isUpcoming || widget.isPaused;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF26292E), Color(0xFF141517)]
              : const [Color(0xFF2A2D33), Color(0xFF111315)],
        ),
        border: Border.all(
          color: isDark
              ? colors.edge.withValues(alpha: 0.7)
              : Colors.white.withValues(alpha: 0.12),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Tag & Estimated Time
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isMuted
                      ? Colors.white.withValues(alpha: 0.12)
                      : colors.accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isMuted
                        ? Colors.white.withValues(alpha: 0.25)
                        : colors.accent.withValues(alpha: 0.4),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isMuted ? Colors.white70 : colors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      widget.tagText ??
                          (widget.isLocked
                              ? 'PERLU PENYESUAIAN'
                              : widget.isPaused
                              ? 'SEDANG DIJEDA'
                              : widget.isUpcoming
                              ? 'JADWAL HARI ESOK'
                              : 'TARGET HARI INI'),
                      style: TextStyle(
                        color: isMuted
                            ? Colors.white.withValues(alpha: 0.90)
                            : colors.accent,
                        fontSize: 11.0,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.timeText != null && widget.timeText!.isNotEmpty)
                Text(
                  widget.timeText!,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 16),

          // Quran reading range + Arabic Surah Name
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  widget.rangeText ?? 'Al-Baqarah 1 → 10',
                  style: typography.heading.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20.0,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              if (widget.arabicText != null &&
                  widget.arabicText!.isNotEmpty) ...[
                const SizedBox(width: 10),
                Text(
                  widget.arabicText!,
                  textDirection: TextDirection.rtl,
                  style: typography.arabic.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 18.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 12),

          // Metadata Pills (Pages, Juz, etc)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (widget.pageText != null)
                _buildMetaPill('Hal ${widget.pageText}'),
              if (widget.juzText != null) _buildMetaPill(widget.juzText!),
            ],
          ),

          if (widget.isLocked) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.12),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const Icon(LucideIcons.lock, size: 15, color: Colors.white70),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ada jadwal tilawah yang terlewat. Sesuaikan jadwal agar target khatam tetap tercapai.',
                      style: typography.caption.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12.0,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (widget.isPaused) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.12),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.pause,
                    size: 15,
                    color: Colors.white70,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Perjalananmu dijeda. Bacaan tetap boleh kapan saja, '
                      'dan tidak ada yang hilang.',
                      style: typography.caption.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12.0,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (hasSessions) ...[
            const SizedBox(height: 14),
            InkWell(
              onTap: widget.onViewSessions,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colors.accent.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.bookmarkCheck,
                      size: 14,
                      color: colors.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sesi aktif: ${widget.sessionCount} kali (${widget.totalSessionMinutes} mnt)',
                            style: typography.caption.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12.0,
                            ),
                          ),
                          if (widget.lastReadDescription != null)
                            Text(
                              'Terakhir: ${widget.lastReadDescription}',
                              style: typography.caption.copyWith(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 11.0,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 14,
                      color: colors.accent,
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 20),

          // Bottom Action Button
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: widget.isLocked
                ? SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: widget.onRecoveryTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF0A0A0A),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                LucideIcons.refreshCw,
                                size: 16,
                                color: Color(0xFF0A0A0A),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Sesuaikan Jadwal',
                                style: typography.body.copyWith(
                                  color: const Color(0xFF0A0A0A),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.5,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                              color: Color(0xFF0A0A0A),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              LucideIcons.arrowRight,
                              size: 15,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : widget.isPaused
                ? SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: widget.onPausedTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF0A0A0A),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                LucideIcons.circlePause,
                                size: 16,
                                color: Color(0xFF0A0A0A),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Lihat Jeda',
                                style: typography.body.copyWith(
                                  color: const Color(0xFF0A0A0A),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.5,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                              color: Color(0xFF0A0A0A),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              LucideIcons.arrowRight,
                              size: 15,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : widget.isCompleted
                ? Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                        width: 1,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          LucideIcons.checkCircle2,
                          size: 16,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Jadwal Hari Ini Selesai',
                          style: typography.body.copyWith(
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                            fontSize: 14.0,
                          ),
                        ),
                      ],
                    ),
                  )
                : widget.isUpcoming
                ? Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                        width: 1,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            LucideIcons.calendarClock,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Jadwal Bacaan Hari Esok',
                                style: typography.body.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Target ini akan terbuka otomatis esok hari.',
                                style: typography.caption.copyWith(
                                  color: Colors.white.withValues(alpha: 0.65),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                : SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: widget.onTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF0A0A0A),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                LucideIcons.bookOpen,
                                size: 16,
                                color: Color(0xFF0A0A0A),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                hasSessions
                                    ? 'Lanjutkan Membaca'
                                    : 'Mulai Membaca',
                                style: typography.body.copyWith(
                                  color: const Color(0xFF0A0A0A),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.5,
                                ),
                              ),
                            ],
                          ),
                          AnimatedBuilder(
                            animation: _arrowAnimation,
                            builder: (context, child) {
                              return Transform.translate(
                                offset: Offset(_arrowAnimation.value, 0),
                                child: child,
                              );
                            },
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(
                                color: Color(0xFF0A0A0A),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                LucideIcons.arrowRight,
                                size: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.09),
          width: 1,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.85),
          fontSize: 12.0,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
