import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/haid_palette.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_field_surface.dart';

import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/khatam_schedule.dart';
import '../../domain/entities/reading_session.dart';
import '../../domain/usecases/get_reading_sessions_use_case.dart';
import '../../domain/entities/plan_pause.dart';
import 'reflection_badge.dart';
import 'reflection_history_dialog.dart';
import '../utils/plan_formatters.dart';

class PlanTimelineList extends StatelessWidget {
  final List<KhatamSchedule> schedules;
  final String? currentScheduleId;
  final String? emptyMessage;

  /// Seluruh riwayat jeda rencana (Mode Jeda). Hari di dalam rentang jeda
  /// ditandai netral "Dijeda" — bukan "Terlewat", karena jeda bukan kegagalan.
  final List<PlanPause> pauses;

  /// Rencana induk, dipakai membaca hari yang dikecualikan (mis. haid).
  final KhatamPlan? plan;

  /// Aksi bagikan untuk hari yang sudah selesai. `null` → tombol tidak tampil.
  final void Function(KhatamSchedule schedule)? onShareSchedule;

  const PlanTimelineList({
    super.key,
    required this.schedules,
    this.currentScheduleId,
    this.emptyMessage,
    this.pauses = const [],
    this.plan,
    this.onShareSchedule,
  });

  bool _isDateToday(DateTime dt) {
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  bool _isPausedDay(DateTime date) => pauses.any((pause) => pause.covers(date));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    if (schedules.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32.0, horizontal: 16.0),
        child: Center(
          child: Text(
            emptyMessage ?? context.l10n.khatamTimelineEmpty,
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 13.0,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: schedules.length,
      itemBuilder: (context, index) {
        final schedule = schedules[index];
        final isCompleted = schedule.isCompleted;
        final isMissed = schedule.isMissed;
        final isToday =
            schedule.id == currentScheduleId ||
            schedule.status == 'today' ||
            (schedule.status == null && _isDateToday(schedule.scheduledDate));

        // Bacaan selesai tetap "Selesai" walau di dalam jeda (Mode Jeda).
        final isPausedDay =
            !isCompleted &&
            (schedule.status == 'paused' ||
                _isPausedDay(schedule.scheduledDate));

        final isExcludedDay =
            !isCompleted &&
            (schedule.isExcluded ||
                (plan?.isExcludedOn(schedule.scheduledDate) ?? false));

        // Pembatas "Masuk Juz X" sebelum card yang memasuki juz baru.
        final currStartJuz = schedule.startPosition.juz;
        final prevEndJuz = index > 0 ? schedules[index - 1].endPosition.juz : 0;

        final newJuz = index == 0
            ? currStartJuz
            : (currStartJuz > prevEndJuz ? currStartJuz : prevEndJuz + 1);

        final showJuzDivider = newJuz > 0 && schedule.endPosition.juz >= newJuz;

        return Column(
          // Key per jadwal, bukan per posisi. Tanpa ini, mengganti filter
          // ("Hari ini" → "Semua Jadwal") membuat Flutter memakai ulang State
          // milik baris ke-N yang lama untuk jadwal yang berbeda — termasuk
          // status judul Arab/Indonesia di `_RevealableTitle`.
          key: ValueKey(schedule.id),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showJuzDivider)
              _buildJuzDivider(
                context,
                newJuz,
                colors: colors,
                typography: typography,
              ),
            // Jarak antar card dalam kelompok juz yang sama.
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: _buildCompactCard(
                context: context,
                schedule: schedule,
                isToday: isToday,
                isCompleted: isCompleted,
                isMissed: isMissed,
                isPaused: isPausedDay,
                isExcluded: isExcludedDay,
                colors: colors,
                typography: typography,
                isDark: isDark,
              ),
            ),
          ],
        );
      },
    );
  }

  /// Pembatas "Masuk Juz X" — garis + label di tengah, penanda ganti juz.
  Widget _buildJuzDivider(
    BuildContext context,
    int juz, {
    required dynamic colors,
    required dynamic typography,
  }) {
    return Padding(
      // Jarak atas besar untuk memisahkan antar kelompok juz.
      padding: const EdgeInsets.fromLTRB(2.0, 22.0, 2.0, 8.0),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 1.0,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [colors.edgeSoft.withValues(alpha: 0.1), colors.edge],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.bookmark, size: 10.0, color: colors.accent),
                const SizedBox(width: 4.0),
                Text(
                  context.l10n.khatamJuzEnter(juz),
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 10.0,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              height: 1.0,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [colors.edge, colors.edgeSoft.withValues(alpha: 0.1)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactCard({
    required BuildContext context,
    required KhatamSchedule schedule,
    required bool isToday,
    required bool isCompleted,
    required bool isMissed,
    required bool isPaused,
    required bool isExcluded,
    required QurafyColors colors,
    required QurafyTypography typography,
    required bool isDark,
  }) {
    final startPage = schedule.startPosition.page;
    final endPage = schedule.endPosition.page;
    final startJuz = schedule.startPosition.juz;
    final endJuz = schedule.endPosition.juz;
    final juzText = (startJuz > 0 && endJuz > 0 && startJuz != endJuz)
        ? context.l10n.khatamJuzRange(startJuz, endJuz)
        : (startJuz > 0 ? context.l10n.khatamJuzNumber(startJuz) : null);

    final isUpcoming =
        !isCompleted && !isMissed && !isToday && !isPaused && !isExcluded;

    // Warna aksen status (titik + emblem).
    final statusColor = isCompleted
        ? colors.accent
        : isMissed
        ? colors.danger
        : isToday
        ? colors.accent
        : colors.muted;

    final cardSurface = isToday ? colors.accentFaint : colors.surface;

    final card = QfSurfaceCard(
      radius: 18.0,
      // Kartu hari berjalan memakai gradasi pilihan yang sama dengan selector
      // form create (QfFieldSurface.selectedGradientOf), bukan isian hijau
      // rata. Kartu lain tetap permukaan biasa.
      gradient: isToday ? QfFieldSurface.selectedGradientOf(context) : null,
      color: cardSurface,
      border: Border.all(
        color: isToday
            ? colors.accent.withValues(alpha: isDark ? 0.5 : 0.4)
            : colors.edge.withValues(alpha: isDark ? 0.4 : 0.5),
        width: 1.0,
      ),
      // Kartu "hari ini" tetap diberi nadanya sendiri — aksen hijau, bukan
      // hitam — agar terbaca sebagai penanda, bukan sekadar kartu yang lebih
      // tebal. Tingginya tetap mengikuti `qfCardShadow` seperti kartu lain.
      shadow: isToday
          ? [
              BoxShadow(
                color: colors.accent.withValues(alpha: isDark ? 0.16 : 0.08),
                blurRadius: 20.0,
                offset: const Offset(0, 8),
              ),
            ]
          : null,
      padding: EdgeInsets.zero,
      child: _SwipeShareSurface(
        enabled: isCompleted && onShareSchedule != null,
        onShare: () => onShareSchedule!(schedule),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18.0, 16.0, 18.0, 14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Baris utama: titik status + judul + emblem.
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Titik status.
                  Container(
                    width: 7.0,
                    height: 7.0,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  // Judul: "Hari X · ayat" (tap untuk ganti ke Arab).
                  Expanded(
                    child: _RevealableTitle(
                      schedule: schedule,
                      isToday: isToday,
                      isMissed: isMissed,
                      colors: colors,
                      typography: typography,
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  // Refleksi (emoji) di samping emblem.
                  if (schedule.reflection != null) ...[
                    ReflectionBadge(
                      emoji: schedule.reflection!.feelingEmoji,
                      label: schedule.reflection!.feelingLabel,
                      isCompact: true,
                      onTap: () {
                        ReflectionHistoryDialog.show(
                          context,
                          reflection: schedule.reflection!,
                          dayText: context.l10n.homeScheduleDay(
                            schedule.dayNumber,
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 10.0),
                  ],
                  _buildTrailingEmblem(
                    context: context,
                    schedule: schedule,
                    isToday: isToday,
                    isCompleted: isCompleted,
                    isMissed: isMissed,
                    isPaused: isPaused,
                    isExcluded: isExcluded,
                    isUpcoming: isUpcoming,
                    colors: colors,
                    typography: typography,
                    isDark: isDark,
                  ),
                ],
              ),

              // Ringkasan sesi terakhir untuk hari terlewat yang sempat dibaca.
              // Jangan digate pada schedule.hasSessions: list jadwal bisa belum
              // membawa sessionSummary, sedangkan chip mengambil riwayatnya sendiri.
              if (isMissed) ...[
                const SizedBox(height: 10.0),
                _LastSessionChip(schedule: schedule),
              ],

              const SizedBox(height: 12.0),

              // Garis pemisah.
              Container(
                height: 1.0,
                color: colors.edge.withValues(alpha: isDark ? 0.5 : 0.6),
              ),

              const SizedBox(height: 10.0),

              // Footer meta + tanggal di ujung.
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 14.0,
                      runSpacing: 4.0,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (juzText != null)
                          _MetaItem(
                            icon: LucideIcons.bookmark,
                            label: juzText,
                            color: isToday ? colors.accent : colors.muted,
                          ),
                        _MetaItem(
                          icon: LucideIcons.bookOpen,
                          label: context.l10n.khatamPagesRange(
                            startPage,
                            endPage,
                          ),
                          color: colors.muted,
                        ),
                        if (schedule.verseCount != null &&
                            schedule.verseCount! > 0)
                          _MetaItem(
                            icon: LucideIcons.listOrdered,
                            label: context.l10n.khatamVerseCount(
                              schedule.verseCount!,
                            ),
                            color: colors.muted,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  _MetaItem(
                    icon: LucideIcons.calendar,
                    label: formatLocalizedDayMonth(
                      context,
                      schedule.scheduledDate,
                    ),
                    color: isToday ? colors.accent : colors.faint,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return card;
  }

  Widget _buildTrailingEmblem({
    required BuildContext context,
    required KhatamSchedule schedule,
    required bool isToday,
    required bool isCompleted,
    required bool isMissed,
    required bool isPaused,
    required bool isExcluded,
    required bool isUpcoming,
    required dynamic colors,
    required dynamic typography,
    required bool isDark,
  }) {
    if (isCompleted) {
      return Container(
        width: 22.0,
        height: 22.0,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // Gradasi hijau senada dengan checkmark habit & kalender konsistensi.
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [colors.accent, colors.chart]
                : [colors.chart, colors.accentDeep],
          ),
          boxShadow: [
            BoxShadow(
              color: colors.accent.withValues(alpha: isDark ? 0.22 : 0.30),
              blurRadius: 4.5,
              offset: const Offset(0, 1.5),
            ),
          ],
        ),
        child: Icon(LucideIcons.check, size: 12.0, color: colors.onAccent),
      );
    }

    if (isToday) {
      // Netral, bukan hijau: penanda hari ini dibedakan lewat border + bobot
      // tebal, supaya tidak menambah aksen hijau di kartu yang sudah bergradasi.
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 2.5),
        decoration: BoxDecoration(
          color: colors.surface.withValues(alpha: isDark ? 0.35 : 0.85),
          borderRadius: BorderRadius.circular(6.0),
          border: Border.all(color: colors.edge, width: 1.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 4.5,
              height: 4.5,
              decoration: BoxDecoration(
                color: colors.muted,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4.0),
            Text(
              context.l10n.khatamStatusToday,
              style: typography.caption.copyWith(
                color: colors.ink,
                fontSize: 10.0,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    if (isExcluded) {
      final haidPalette = HaidPalette.of(context);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.5),
        decoration: BoxDecoration(
          color: haidPalette.periodSoft,
          borderRadius: BorderRadius.circular(6.0),
          border: Border.all(color: haidPalette.periodSoftBorder, width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.droplet,
              size: 10.0,
              color: haidPalette.periodAccent,
            ),
            const SizedBox(width: 3.5),
            Text(
              context.l10n.haidPausePlanStatusBadge,
              style: typography.caption.copyWith(
                color: haidPalette.periodInk,
                fontSize: 10.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    // Hari jeda bukan hari gagal: label netral.
    if (isPaused) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.5),
        decoration: BoxDecoration(
          color: colors.edgeSoft.withValues(alpha: isDark ? 0.6 : 0.75),
          borderRadius: BorderRadius.circular(6.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.pause, size: 10.0, color: colors.muted),
            const SizedBox(width: 3.5),
            Text(
              context.l10n.khatamStatusPaused,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 10.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    if (isMissed) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 2.5),
        decoration: BoxDecoration(
          color: colors.miss,
          borderRadius: BorderRadius.circular(6.0),
        ),
        child: Text(
          context.l10n.khatamStatusMissed,
          style: typography.caption.copyWith(
            color: colors.danger,
            fontSize: 10.0,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    if (isUpcoming &&
        schedule.estimatedReading != null &&
        schedule.estimatedReading!.isNotEmpty) {
      final est = schedule.estimatedReading!.startsWith('~')
          ? schedule.estimatedReading!
          : '~${schedule.estimatedReading}';
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.5),
        decoration: BoxDecoration(
          color: colors.edgeSoft.withValues(alpha: isDark ? 0.6 : 0.75),
          borderRadius: BorderRadius.circular(6.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.clock, size: 10.0, color: colors.muted),
            const SizedBox(width: 3.5),
            Text(
              est,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 10.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

/// Item meta footer (ikon + teks kecil).
class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaItem({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11.5, color: color),
        const SizedBox(width: 4.0),
        Text(
          label,
          style: typography.caption.copyWith(
            color: color,
            fontSize: 11.0,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Judul "Hari X · ayat" yang berganti ke nama surah Arab saat diketuk.
class _RevealableTitle extends StatefulWidget {
  final KhatamSchedule schedule;
  final bool isToday;
  final bool isMissed;
  final dynamic colors;
  final dynamic typography;

  const _RevealableTitle({
    required this.schedule,
    required this.isToday,
    required this.isMissed,
    required this.colors,
    required this.typography,
  });

  @override
  State<_RevealableTitle> createState() => _RevealableTitleState();
}

class _RevealableTitleState extends State<_RevealableTitle> {
  bool _showArabic = false;
  Timer? _autoToggleTimer;

  @override
  void initState() {
    super.initState();
    _startAutoToggleIfNeeded();
  }

  @override
  void didUpdateWidget(covariant _RevealableTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Baris yang sama bisa berpindah jadwal saat filter berganti. Tanpa reset,
    // judul mewarisi status Arab/Indonesia dari jadwal sebelumnya — dan timer
    // lama tetap berjalan untuk hari yang sudah tidak ditampilkan.
    final scheduleChanged = oldWidget.schedule.id != widget.schedule.id;
    final todayChanged = oldWidget.isToday != widget.isToday;
    if (scheduleChanged || todayChanged) {
      _autoToggleTimer?.cancel();
      _autoToggleTimer = null;
      _showArabic = false;
      _startAutoToggleIfNeeded();
    }
  }

  @override
  void dispose() {
    _autoToggleTimer?.cancel();
    super.dispose();
  }

  /// Untuk card hari ini, judul otomatis berganti tiap beberapa detik.
  void _startAutoToggleIfNeeded() {
    if (_autoToggleTimer != null) return;
    final arabicName = widget.schedule.formattedArabicSurahName;
    if (!widget.isToday || arabicName.isEmpty) return;
    _autoToggleTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) {
        setState(() => _showArabic = !_showArabic);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final schedule = widget.schedule;
    final colors = widget.colors;
    final typography = widget.typography;
    final isToday = widget.isToday;
    final isMissed = widget.isMissed;
    final arabicName = schedule.formattedArabicSurahName;
    final canToggle = arabicName.isNotEmpty;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: canToggle
          ? () => setState(() => _showArabic = !_showArabic)
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // "Hari X · " — statis.
          Text(
            '${context.l10n.homeScheduleDay(schedule.dayNumber)}   ·   ',
            style: typography.caption.copyWith(
              color: isToday ? colors.accent : colors.muted,
              fontSize: 12.0,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              height: 1.2,
            ),
          ),
          // Bagian ayat — ganti Indonesia <-> Arab.
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                layoutBuilder: (currentChild, previousChildren) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [...previousChildren, ?currentChild],
                    ),
                  );
                },
                transitionBuilder: (child, animation) {
                  return FadeTransition(opacity: animation, child: child);
                },
                child: _showArabic
                    ? Text(
                        arabicName,
                        key: const ValueKey('arabic'),
                        textDirection: TextDirection.rtl,
                        style: typography.arabic.copyWith(
                          color: isMissed ? colors.muted : colors.ink,
                          fontSize: 15.0,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Amiri Quran',
                          fontFamilyFallback: const [
                            'KFGQPC Uthmanic Hafs',
                            'Scheherazade New',
                            'Noto Naskh Arabic',
                            'serif',
                          ],
                          height: 1.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      )
                    : Text(
                        schedule.formattedVerseRange,
                        key: const ValueKey('id'),
                        style: typography.body.copyWith(
                          color: isMissed ? colors.muted : colors.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                          letterSpacing: -0.2,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Permukaan kartu hari selesai yang bisa digeser ke kiri untuk membuka aksi
/// "Bagikan" di dalam kartu itu sendiri.
///
/// Aksi tampil sebagai panel abu lembut di dalam kartu, bukan blok warna
/// terpisah, sehingga saat kartu bergeser tidak ada latar yang terlihat
/// terpotong tepi kartu. Panel bisa dibuka dengan menggeser kartu ke kiri atau
/// mengetuk kartu; panel "Bagikan" itu sendiri yang diketuk untuk membuka
/// halaman kartu bagikan.
class _SwipeShareSurface extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final VoidCallback onShare;

  const _SwipeShareSurface({
    required this.child,
    required this.enabled,
    required this.onShare,
  });

  @override
  State<_SwipeShareSurface> createState() => _SwipeShareSurfaceState();
}

class _SwipeShareSurfaceState extends State<_SwipeShareSurface>
    with SingleTickerProviderStateMixin {
  /// Lebar area aksi yang tersingkap saat kartu digeser penuh.
  static const double _revealWidth = 112.0;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _controller.value = (_controller.value - details.delta.dx / _revealWidth)
        .clamp(0.0, 1.0);
  }

  void _onDragEnd(DragEndDetails details) {
    final shouldOpen = _controller.value >= 0.4;
    _controller.animateTo(shouldOpen ? 1.0 : 0.0, curve: Curves.easeOutCubic);
  }

  void _close() {
    _controller.animateTo(0.0, curve: Curves.easeOutCubic);
  }

  void _togglePanel() {
    _controller.animateTo(
      _controller.value > 0 ? 0.0 : 1.0,
      curve: Curves.easeOutCubic,
    );
  }

  void _share() {
    _close();
    widget.onShare();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    final colors = context.colors;
    final typography = context.typography;

    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final opacity = ((_controller.value - 0.3) / 0.4).clamp(0.0, 1.0);
              return Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Opacity(
                    opacity: opacity,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _share,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 9.0,
                        ),
                        decoration: BoxDecoration(
                          color: colors.edgeSoft,
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.share2,
                              size: 15.0,
                              color: colors.muted,
                            ),
                            const SizedBox(width: 7.0),
                            Text(
                              context.l10n.coreShareLabel,
                              style: typography.caption.copyWith(
                                color: colors.body,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(-_controller.value * _revealWidth, 0.0),
              child: child,
            );
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _togglePanel,
            onHorizontalDragUpdate: _onDragUpdate,
            onHorizontalDragEnd: _onDragEnd,
            // Kartu sudah punya latar sendiri yang membulat dan opaque. Latar
            // tambahan di sini akan tampil sebagai kotak di luar sudut kartu,
            // sehingga sudutnya terlihat terpotong.
            child: widget.child,
          ),
        ),
      ],
    );
  }
}

/// Chip ringkasan sesi terakhir pada kartu hari terlewat.
///
/// Bila daftar `sessions` sudah ikut di payload, range dihitung langsung.
/// Bila hanya ada `sessionSummary` (kontrak list schedules saat ini), riwayat
/// sesi diambil sekali lewat endpoint sessions dengan fallback "Terakhir
/// dibaca {posisi}" supaya kartu tidak pernah kosong.
class _LastSessionChip extends StatefulWidget {
  final KhatamSchedule schedule;

  const _LastSessionChip({required this.schedule});

  @override
  State<_LastSessionChip> createState() => _LastSessionChipState();
}

class _LastSessionChipState extends State<_LastSessionChip> {
  List<ReadingSession>? _fetchedSessions;

  @override
  void initState() {
    super.initState();
    final schedule = widget.schedule;
    if (schedule.sessions.isEmpty) {
      _fetchSessions(schedule.id);
    }
  }

  Future<void> _fetchSessions(String scheduleId) async {
    if (scheduleId.isEmpty) return;
    final result = await getIt<GetReadingSessionsUseCase>()(
      GetReadingSessionsParams.personal(scheduleId: scheduleId),
    );
    final sessions = result.fold<List<ReadingSession>?>(
      (_) => null,
      (value) => value,
    );
    if (!mounted || sessions == null) return;
    setState(() => _fetchedSessions = sessions);
  }

  ReadingSession? _lastSession() {
    final List<ReadingSession> source = widget.schedule.sessions.isNotEmpty
        ? widget.schedule.sessions
        : (_fetchedSessions ?? const <ReadingSession>[]);
    ReadingSession? latest;
    for (final session in source) {
      if (latest == null || session.startedAt.isAfter(latest.startedAt)) {
        latest = session;
      }
    }
    return latest;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;
    final lastSession = _lastSession();
    final lastRead = widget.schedule.formattedLastReadPosition;
    if (lastSession == null && lastRead == null) {
      return const SizedBox.shrink();
    }

    final label = lastSession != null
        ? context.l10n.khatamLastSession(lastSession.formattedVerseRange)
        : context.l10n.khatamLastRead(lastRead!);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft.withValues(alpha: isDark ? 0.6 : 0.8),
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.arrowRight, size: 12.0, color: colors.muted),
          const SizedBox(width: 5.0),
          Flexible(
            child: Text(
              label,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 11.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
