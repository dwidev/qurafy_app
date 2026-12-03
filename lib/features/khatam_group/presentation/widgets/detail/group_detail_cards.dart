import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';
import '../../../../../core/widgets/cards/qf_session_history_row.dart';
import '../../../../../core/widgets/qf_progress_bar.dart';
import '../../../../../core/widgets/sheets/reading_session_formatter.dart';

import '../../../domain/entities/khatam_group.dart';
import '../../../domain/entities/khatam_relay_slot.dart';

import '../../l10n/khatam_group_labels.dart';
import 'group_detail_primitives.dart';

/// Jangkar dashboard: satu angka persentase besar + bilah, lalu deret fakta
/// tenang di bawahnya.
///
/// Sengaja hanya **satu** angka besar di seluruh halaman. Fakta lain (porsi
/// terbuka, giliran sisa, sisa hari) turun jadi teks 13px dalam satu baris
/// bertitik pemisah, supaya tidak ada tiga angka yang saling berteriak.
class ProgressHero extends StatelessWidget {
  final int percent;
  final String ayatLabel;
  final List<String> facts;

  const ProgressHero({
    super.key,
    required this.percent,
    required this.ayatLabel,
    required this.facts,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '$percent%',
              style: typography.heading.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w700,
                fontSize: 40.0,
                height: 1.0,
                letterSpacing: -1.5,
              ),
            ),
            const SizedBox(width: 10.0),
            Expanded(
              child: Text(
                ayatLabel,
                style: typography.body.copyWith(
                  color: colors.faint,
                  fontSize: 13.0,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14.0),
        QfProgressBar(
          value: (percent / 100).clamp(0.0, 1.0),
          height: 8.0,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
        ),
        if (facts.isNotEmpty) ...[
          const SizedBox(height: 12.0),
          Text(
            facts.join('  ·  '),
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 13.0,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

/// Blok "Giliranmu hari ini" (mode Estafet): tugas bacaanmu sendiri, dengan
/// aksi baca di dalamnya.
class MyTurnBlock extends StatelessWidget {
  final KhatamRelaySlot slot;
  final VoidCallback onRead;

  /// Membuka riwayat sesi porsi ini. `null` → baris ringkasan tetap tampil
  /// sebagai informasi tetapi tidak bisa diketuk.
  final VoidCallback? onOpenSessions;

  /// Membuka kartu bagikan porsi ini. Hanya tampil pada kartu yang sudah
  /// selesai dibaca, menggantikan baris riwayat sesi.
  final VoidCallback? onShare;

  const MyTurnBlock({
    super.key,
    required this.slot,
    required this.onRead,
    this.onOpenSessions,
    this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    // Semua keadaan diambil dari entity porsi — view tak menyimpulkan sendiri.
    final isDone = slot.isDone;
    final isTaken = slot.isTaken;
    final isMissed = slot.isMissed;
    final isScheduled = slot.isScheduled;
    final isToday = slot.isToday();
    final isTomorrow = slot.isTomorrow();
    final isPast = slot.isPast();

    // Label status menyebut keadaan sebenarnya — jangan mengaku "berjalan"
    // padahal porsi masih terjadwal, atau sebaliknya.
    final String label;
    if (isDone) {
      label = context.l10n.khatamGroupTodayDone;
    } else if (isTaken) {
      label = context.l10n.khatamGroupYourTurnActive;
    } else if (isMissed) {
      label = context.l10n.khatamGroupYourTurnMissed;
    } else if (isToday) {
      label = context.l10n.khatamGroupYourTurnToday;
    } else if (isTomorrow) {
      label = context.l10n.khatamGroupYourTurnTomorrow;
    } else {
      label = context.l10n.khatamGroupYourTurnDay(slot.dayNumber);
    }

    // Jam baca diangkat ke badge kanan atas — informasi paling dicari saat
    // giliran berjalan — sehingga baris meta cukup memuat rincian bacaan.
    final startTime = slot.timeRange.split('–').first.trim();
    final endTime = slot.timeRange.split('–').last.trim();
    final meta = slotMetaLine(context.l10n, slot, '');
    final sessionSummary = slot.sessionSummary;

    // Porsi ini MILIKKU, jadi selalu bisa dibaca — terlepas dari `timeRange`
    // yang hanyalah perkiraan. "Menyembunyikan tombol baca di luar timeRange
    // adalah bug" (§3.20.0). Label tombol berasal dari entity.
    final buttonLabel = slot.localizedReadActionLabel(context.l10n);

    // Bobot kartu: berjalan atau giliran hari ini = aktif; masih scheduled dan
    // bukan hari ini = biasa (tetap tanpa gerbang).
    final isActive = (isTaken || (isScheduled && isToday)) && !isDone;
    final tone = isActive ? BlockTone.active : BlockTone.plain;

    // Semua kartu gelap, jadi teks selalu memakai tinta terang.
    const onDark = true;
    final accent = isDone || isMissed
        ? Colors.white.withValues(alpha: 0.6)
        : Colors.white.withValues(alpha: 0.9);

    return BlockCard(
      tone: tone,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header: status di kiri, jam (perkiraan) di kanan. ───────────
          Row(
            children: [
              Expanded(
                child: Overline(
                  label: label,
                  showDone: isDone,
                  color: accent,
                  pulse: isActive,
                  onDark: onDark,
                ),
              ),
              // Badge jam adalah **perkiraan urutan**, bukan jadwal mengikat —
              // diberi awalan "±" agar tak terbaca sebagai gerbang waktu.
              if (isDone && onShare != null) ...[
                const SizedBox(width: 8.0),
                GlassShareButton(onTap: onShare!),
              ] else if (!isDone && !isMissed) ...[
                const SizedBox(width: 8.0),
                TimeBadge(
                  label: context.l10n.khatamGroupApproxTime(startTime, endTime),
                  isActive: isActive,
                  onDark: onDark,
                ),
              ],
            ],
          ),
          const SizedBox(height: 12.0),

          // ── Bacaan: rentang ayat (Latin) di kiri, nama surah Arab di kanan —
          // satu baris berbasis baseline, sama seperti kartu di beranda. ──
          VerseRangeRow(
            range: slot.verseRange,
            surah: slot.start?.surah,
            onDark: onDark,
          ),

          // ── Rincian bacaan: hal · juz · ayat (jam sudah di badge). ─────
          if (meta.isNotEmpty) ...[
            const SizedBox(height: 14.0),
            MetaLine(parts: meta, onDark: onDark),
          ],

          // ── Perkiraan giliran + tenggat mengikat. ───────────────────────
          // `timeRange` = perkiraan urutan; yang mengikat adalah `date`
          // (selesai sebelum 24:00 hari itu). Untuk porsi yang harinya sudah
          // lewat (missed), tenggat itu tak lagi relevan — tampilkan tanggal
          // saja tanpa "Selesai sebelum 24:00" yang keliru.
          const SizedBox(height: 10.0),
          MetaLine(
            parts: [
              context.l10n.khatamGroupExpectedTurn(startTime, endTime),
              isPast
                  ? context.l10n.khatamGroupDayDate(
                      slot.dayNumber,
                      khatamGroupShortDate(context.l10n, slot.date),
                    )
                  : context.l10n.khatamGroupDoneBeforeMidnight(
                      khatamGroupShortDate(context.l10n, slot.date),
                    ),
            ],
            onDark: onDark,
          ),

          // ── Riwayat sesi porsi: bisa diketuk → sheet riwayat yang sama
          // dengan Khatam personal. Kartu tuntas tidak lagi menampilkannya —
          // di sana yang relevan hanya bagikan hasil bacaan. ────────────────
          if (!isDone &&
              sessionSummary != null &&
              sessionSummary.hasSessions) ...[
            const SizedBox(height: 12.0),
            QfSessionHistoryRow(
              label: ReadingSessionFormatter.summaryLabel(
                sessionCount: sessionSummary.sessionCount,
                totalDurationMinutes: sessionSummary.totalDurationMinutes,
                lastReadPosition: sessionSummary.lastReadPosition,
                context: context,
              ),
              onTap: onOpenSessions,
            ),
          ],

          const SizedBox(height: 16.0),
          ReadButton(
            label: buttonLabel,
            isDone: isDone,
            onRead: onRead,
            onDark: onDark,
          ),
        ],
      ),
    );
  }
}

class NoTurnTodayCard extends StatelessWidget {
  const NoTurnTodayCard({super.key});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return BlockCard(
      tone: BlockTone.plain,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            LucideIcons.coffee,
            size: 18.0,
            color: Colors.white.withValues(alpha: 0.5),
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.khatamGroupNoTurnToday,
                  style: typography.body.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 4.0),
                Text(
                  context.l10n.khatamGroupNoTurnTodayBody,
                  style: typography.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu perayaan saat seluruh bacaan grup sudah tuntas (khatam berhasil).
///
/// Menggantikan Zona 3: tak ada giliran yang perlu dikejar lagi. Nada positif,
/// tanpa menyebut siapa yang lambat — sekadar mengakui bahwa grup sudah sampai
/// (docs §2.1: tanpa peringkat, tanpa penunggak).
class KhatamCompleteCard extends StatelessWidget {
  final KhatamGroupMode mode;

  const KhatamCompleteCard({super.key, required this.mode});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    final isEstafet = mode == KhatamGroupMode.estafet;
    final title = isEstafet
        ? context.l10n.khatamGroupKhatamSuccess
        : context.l10n.khatamGroupKhatamTogetherDone;
    final body = isEstafet
        ? context.l10n.khatamGroupAllGroupPortionsDone
        : context.l10n.khatamGroupAllMembersDoneTogether;

    return BlockCard(
      tone: BlockTone.active,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Overline(
            label: context.l10n.khatamGroupGroupCompleted,
            showDone: true,
            color: Colors.white,
            onDark: true,
          ),
          const SizedBox(height: 12.0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                LucideIcons.partyPopper,
                size: 20.0,
                color: Colors.white,
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(
                  title,
                  style: typography.heading.copyWith(
                    color: Colors.white,
                    fontSize: 18.0,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10.0),
          Text(
            body,
            style: typography.body.copyWith(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu pengganti tumpukan "Giliranku" saat **semua** kartu sudah selesai
/// dibaca (semuanya `done`). Menggantikan [MyTurnDeck] sepenuhnya — bukan
/// menambah di bawahnya.
class MyTurnsAllReadCard extends StatelessWidget {
  const MyTurnsAllReadCard({super.key});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return BlockCard(
      tone: BlockTone.active,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Overline(
            label: context.l10n.khatamGroupMyTurnDone,
            showDone: true,
            color: Colors.white,
            onDark: true,
          ),
          const SizedBox(height: 12.0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                LucideIcons.checkCheck,
                size: 20.0,
                color: Colors.white,
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(
                  context.l10n.khatamGroupAllYourTurnsRead,
                  style: typography.heading.copyWith(
                    color: Colors.white,
                    fontSize: 18.0,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10.0),
          Text(
            context.l10n.khatamGroupAllYourTurnsReadBody,
            style: typography.body.copyWith(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
