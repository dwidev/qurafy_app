import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../widgets/emoji_rain_animation.dart';

/// Layar khatam selesai: satu-satunya tempat seluruh perjalanan plan ditutup.
///
/// Angkanya datang dari hasil penyelesaian jadwal terakhir
/// (`CompleteScheduleResult.progress`), bukan dari panggilan API baru. Plan yang
/// sudah selesai bukan lagi plan aktif, jadi membacanya ulang dari endpoint plan
/// aktif berisiko mengembalikan kosong tepat di layar yang seharusnya merayakan
/// pencapaiannya.
///
/// Karena itu juga tidak ada "jumlah ayat" di sini meski PRD §5.9 menyebutnya:
/// tidak ada backend mana pun yang mengirim angka itu. Yang bisa
/// dipertanggungjawabkan adalah hari, persen, dan streak.
class KhatamCompletionPage extends StatefulWidget {
  /// Judul plan, kalau pemanggilnya tahu. Sesi fisik membawanya dari halaman
  /// plan; jalur lain bisa saja tidak punya, dan layar ini tetap utuh tanpa itu.
  final String? planTitle;

  /// Hari yang benar-benar tuntas dibaca.
  final int daysDone;

  /// Panjang rencana, dipakai sebagai keterangan pembanding.
  final int totalDays;

  final int percentCompleted;
  final int streakDays;
  final DateTime completedAt;

  const KhatamCompletionPage({
    super.key,
    this.planTitle,
    required this.daysDone,
    required this.totalDays,
    required this.percentCompleted,
    required this.streakDays,
    required this.completedAt,
  });

  @override
  State<KhatamCompletionPage> createState() => _KhatamCompletionPageState();
}

class _KhatamCompletionPageState extends State<KhatamCompletionPage> {
  /// Hujan emoji hanya sekali, saat layar ini pertama terbuka. Kalau user
  /// kembali ke sini dari halaman lain, perayaannya tidak diulang: yang kedua
  /// kali bukan lagi kejutan, cuma animasi yang menghalangi layar.
  bool _isCelebrating = true;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.paper,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space4,
                QurafySpacing.space4,
                QurafySpacing.space4,
                QurafySpacing.space6,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HeroBanner(
                    planTitle: widget.planTitle,
                    daysDone: widget.daysDone,
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  _SummaryCard(
                    daysDone: widget.daysDone,
                    totalDays: widget.totalDays,
                    percentCompleted: widget.percentCompleted,
                    streakDays: widget.streakDays,
                    completedAt: widget.completedAt,
                  ),
                  const SizedBox(height: QurafySpacing.space6),
                  _NewPlanButton(onPressed: () => context.pop()),
                  const SizedBox(height: QurafySpacing.space3),
                  _AnalyticsButton(
                    onPressed: () async {
                      // Halaman statistik berdiri sendiri, bukan bagian dari
                      // tumpukan plan: sesudah plan selesai tidak ada lagi yang
                      // bisa dituju tombol kembali di sana.
                      await context.push(AppRouter.analyticsPath);
                    },
                  ),
                ],
              ),
            ),
          ),
          if (_isCelebrating)
            Positioned.fill(
              child: IgnorePointer(
                child: EmojiRainAnimation(
                  emoji: '🎉',
                  onFinished: () {
                    if (mounted) setState(() => _isCelebrating = false);
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Banner puncak layar — satu-satunya gradient di sini (AGENTS.md §3).
///
/// Judul plan memakai serif karena hero banner memang satu-satunya tempat di
/// luar wordmark yang boleh memakainya (design-system §3.1, §7.7).
class _HeroBanner extends StatelessWidget {
  final String? planTitle;
  final int daysDone;

  const _HeroBanner({required this.planTitle, required this.daysDone});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.heroGradientStart, colors.heroGradientEnd],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border.all(color: colors.edgeSoft, width: 1.0),
                  borderRadius: BorderRadius.circular(999),
                ),
                // Badge kategori (§7.7): sentence case, w500, tanpa tracking —
                // bentuk yang sama dengan QfSectionLabel, supaya label kecil di
                // semua layar punya tinggi baris dan nada yang sama.
                child: Text(
                  'Khatam selesai',
                  style: typography.label.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Spacer(),
              _CloseButton(onPressed: () => _close(context)),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text(
            planTitle ?? 'Perjalanan Khatam',
            style: typography.fontVoice.copyWith(
              color: colors.ink,
              fontSize: 24.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Alhamdulillah, target bacaanmu tuntas dalam $daysDone hari.',
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 13.0,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  /// Layar ini bisa menjadi layar teratas tumpukan sesi, dan tumpukan itu tidak
  /// selalu punya halaman di bawahnya. Karena itu penutupnya jatuh ke halaman
  /// plan, bukan pop yang bisa meninggalkan layar kosong.
  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }

    context.go(AppRouter.planPath);
  }
}

class _CloseButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _CloseButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: colors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: colors.edgeSoft, width: 1.0),
        ),
        child: Icon(LucideIcons.x, color: colors.ink, size: 16),
      ),
    );
  }
}

/// Ringkasan angka, disusun sebagai satu card berisi tile tanpa bingkai
/// masing-masing (design-system §7.8).
class _SummaryCard extends StatelessWidget {
  final int daysDone;
  final int totalDays;
  final int percentCompleted;
  final int streakDays;
  final DateTime completedAt;

  const _SummaryCard({
    required this.daysDone,
    required this.totalDays,
    required this.percentCompleted,
    required this.streakDays,
    required this.completedAt,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Kartu putih standar (§5/§7.2) — bukan salinan `BoxDecoration` sendiri,
    // supaya bayangan, radius, dan border kartu ini tidak menyimpang dari
    // kartu lain saat token berubah.
    return QfSurfaceCard(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  icon: LucideIcons.calendarCheck,
                  label: 'Hari',
                  value: '$daysDone',
                ),
              ),
              Expanded(
                child: _StatTile(
                  icon: LucideIcons.percent,
                  label: 'Progres',
                  value: '$percentCompleted%',
                ),
              ),
              Expanded(
                child: _StatTile(
                  icon: LucideIcons.flame,
                  label: 'Streak',
                  value: '$streakDays',
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          Container(height: 1.0, color: colors.edgeSoft),
          const SizedBox(height: QurafySpacing.space3),
          Row(
            children: [
              Icon(LucideIcons.checkCheck, color: colors.accent, size: 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Selesai $_formattedDate · dari $totalDays hari rencana',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.0,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Tanggal lengkap dengan nama bulan Indonesia, sama seperti layar statistik.
  String get _formattedDate =>
      DateFormat('d MMMM yyyy', 'id_ID').format(completedAt.toLocal());
}

/// Satu tile metrik di dalam [_SummaryCard] (§7.8).
///
/// Label dulu kapital 10sp bold bertracking 0.5 — pola yang dilarang karena
/// tiga huruf kapital berdesakan di 10sp justru paling sulit dibaca. Sekarang
/// sentence case, w500, 11.5sp: label cukup menunjuk, angkanya yang bicara.
class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: colors.faint, size: 16),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.copyWith(
                  color: colors.muted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value,
          // w600, bukan w700: nilai tetap jadi hal terberat di tile, tapi
          // hierarki datang dari ukuran (20sp vs 11.5sp), bukan dari bold.
          style: typography.body.copyWith(
            color: colors.ink,
            fontSize: 20.0,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _NewPlanButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _NewPlanButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return QfButton(
      onPressed: onPressed,
      variant: QfButtonVariant.dark,
      size: QfButtonSize.lg,
      label: 'Mulai Plan Baru',
      expand: true,
    );
  }
}

/// Aksi sekunder: varian `secondary` sengaja putih ber-border `edge` supaya
/// tidak bersaing dengan tombol gelap di atasnya. Dulu `OutlinedButton` yang
/// ditulis tangan (radius 12, teks 15 w600) — kini memakai `QfButton` agar
/// tinggi, radius, dan ukuran teksnya sama dengan tombol sekunder lain.
class _AnalyticsButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _AnalyticsButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return QfButton(
      onPressed: onPressed,
      label: 'Lihat Statistik',
      variant: QfButtonVariant.secondary,
      size: QfButtonSize.lg,
      expand: true,
    );
  }
}
