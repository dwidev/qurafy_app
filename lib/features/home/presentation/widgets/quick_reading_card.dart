import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class QuickReadingCard extends StatefulWidget {
  final VoidCallback? onTap;
  final VoidCallback? onViewSessions;
  final String? tagText;
  final String? rangeText;
  final String? pageText;
  final String? juzText;
  final String? timeText;
  final int sessionCount;
  final int totalSessionMinutes;
  final String? lastReadDescription;
  final bool isCompleted;
  final bool isUpcoming;

  const QuickReadingCard({
    super.key,
    this.onTap,
    this.onViewSessions,
    this.tagText,
    this.rangeText,
    this.pageText,
    this.juzText,
    this.timeText,
    this.sessionCount = 0,
    this.totalSessionMinutes = 0,
    this.lastReadDescription,
    this.isCompleted = false,
    this.isUpcoming = false,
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
                  color: widget.isUpcoming
                      ? Colors.white.withValues(alpha: 0.10)
                      : colors.accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: widget.isUpcoming
                        ? Colors.white.withValues(alpha: 0.20)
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
                        color: widget.isUpcoming
                            ? Colors.white70
                            : colors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      widget.tagText ??
                          (widget.isUpcoming
                              ? 'JADWAL HARI ESOK'
                              : 'TARGET HARI INI'),
                      style: TextStyle(
                        color: widget.isUpcoming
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
          const SizedBox(height: 14),

          // Primary Reading Range
          Text(
            widget.rangeText ?? 'Al-Baqarah 1 → 10',
            style: typography.heading.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 23.0,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 10),

          // Metadata Chips (Pages & Juz)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (widget.pageText != null && widget.pageText!.isNotEmpty)
                _buildMetaPill('Hal ${widget.pageText}'),
              if (widget.juzText != null && widget.juzText!.isNotEmpty)
                _buildMetaPill(widget.juzText!),
            ],
          ),
          const SizedBox(height: 16),

          // Reading Sessions Progress Indicator (if active and has sessions and not upcoming)
          if (hasSessions && !widget.isCompleted && !widget.isUpcoming) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        LucideIcons.bookmarkCheck,
                        size: 14,
                        color: colors.accent,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${widget.sessionCount} Sesi Baca (${widget.totalSessionMinutes} mnt)',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12.0,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  if (widget.onViewSessions != null)
                    InkWell(
                      onTap: widget.onViewSessions,
                      child: Text(
                        'Riwayat',
                        style: TextStyle(
                          color: colors.accent,
                          fontSize: 12.0,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Action Button / Completion Badge / Upcoming Info Card
          SizedBox(
            width: double.infinity,
            child: widget.isCompleted
                ? Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colors.accent.withValues(alpha: 0.25),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              LucideIcons.checkCircle2,
                              size: 17,
                              color: colors.accent,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Target Hari Ini Selesai',
                              style: typography.body.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14.0,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Alhamdulillah',
                          style: typography.caption.copyWith(
                            color: colors.accent,
                            fontWeight: FontWeight.bold,
                            fontSize: 12.0,
                          ),
                        ),
                      ],
                    ),
                  )
                : widget.isUpcoming
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.10),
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
