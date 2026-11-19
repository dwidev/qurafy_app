import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/chips/qf_chip.dart';
import '../../../../core/widgets/inputs/qf_number_badge.dart';
import '../hifz_demo_data.dart';
import '../widgets/hifz_intro_overlay.dart';

/// Layar rencana hafalan saat belum ada rencana aktif.
///
/// Punya dua keadaan:
/// 1. **Benar-benar kosong** — hero pembuka + penjelasan cara kerja.
/// 2. **Ada riwayat** — ringkasan hafalan, daftar surah yang sudah dihafal,
///    dan riwayat rencana yang sudah selesai.
///
/// Saat pertama dibuka, [HifzIntroOverlay] tampil sekali di atas layar ini.
///
/// shortcut: keadaan "ada riwayat" memakai data dummy ([hifz_demo_data.dart])
/// dan ditukar lewat tombol pratinjau di app bar, tanpa backend.
class HifzEmptyPage extends StatefulWidget {
  const HifzEmptyPage({super.key});

  @override
  State<HifzEmptyPage> createState() => _HifzEmptyPageState();
}

class _HifzEmptyPageState extends State<HifzEmptyPage> {
  /// Pengantar hanya tampil sekali per sesi aplikasi.
  static bool _introShown = false;

  /// Keadaan yang sedang dipratinjau. Bawaan: benar-benar kosong.
  bool _hasHistory = false;

  @override
  void initState() {
    super.initState();
    if (_introShown) return;
    _introShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) HifzIntroOverlay.show(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRouter.dashboardPath),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _hasHistory ? LucideIcons.plus : LucideIcons.history,
              color: colors.body,
              size: 20.0,
            ),
            tooltip: _hasHistory
                ? 'Pratinjau keadaan kosong'
                : 'Pratinjau riwayat hafalan',
            onPressed: () => setState(() => _hasHistory = !_hasHistory),
          ),
          const SizedBox(width: QurafySpacing.space2),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space5,
            QurafySpacing.space2,
            QurafySpacing.space5,
            QurafySpacing.space8,
          ),
          children: [_hasHistory ? const _HistoryView() : const _EmptyView()],
        ),
      ),
    );
  }
}

/// Keadaan benar-benar kosong: hero pembuka + cara kerja.
class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _EmptyHero(onCreate: () => context.push(AppRouter.hifzGoalPath)),
        const SizedBox(height: QurafySpacing.space8),
        const _HowItWorks(),
      ],
    );
  }
}

/// Keadaan ada riwayat: ringkasan + surah dihafal + riwayat rencana.
class _HistoryView extends StatelessWidget {
  const _HistoryView();

  @override
  Widget build(BuildContext context) {
    final memorized = hifzDemoMemorizedSurahs;
    final history = hifzDemoHistory;
    final totalVerses = memorized.fold<int>(
      0,
      (sum, item) => sum + item.memorizedVerses,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HistoryHero(
          surahCount: memorized.length,
          totalVerses: totalVerses,
          onCreate: () => context.push(AppRouter.hifzGoalPath),
        ),

        const SizedBox(height: QurafySpacing.space6),

        QfSectionLabel(
          'Surah dihafal',
          trailing: _CountText('${memorized.length} surah'),
        ),
        const SizedBox(height: QurafySpacing.space2),
        _MemorizedSurahList(surahs: memorized),

        const SizedBox(height: QurafySpacing.space8),

        QfSectionLabel(
          'Riwayat',
          trailing: _CountText('${history.length} rencana'),
        ),
        const SizedBox(height: QurafySpacing.space2),
        _HistoryList(entries: history),
      ],
    );
  }
}

/// Teks kecil redup untuk sisi kanan [QfSectionLabel].
class _CountText extends StatelessWidget {
  final String text;

  const _CountText(this.text);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Text(
      text,
      style: typography.caption.copyWith(color: colors.muted, fontSize: 12.0),
    );
  }
}

/// Permukaan gelap pembuka keadaan kosong: judul + pratinjau + CTA utama.
class _EmptyHero extends StatelessWidget {
  final VoidCallback onCreate;

  const _EmptyHero({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return QfPlanSurface(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _HeroBadge('Mode hafalan'),
          const SizedBox(height: 16.0),
          Text(
            'Hafal Al-Qur\'an,\nsedikit demi sedikit',
            style: typography.heading.copyWith(
              color: Colors.white,
              fontSize: 24.0,
              fontWeight: FontWeight.w700,
              height: 1.25,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 10.0),
          Text(
            'Pilih surah dan tempo. Ayatnya dibagi otomatis per hari, dan '
            'hafalan lama diulang sebelum ayat baru.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 13.0,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 22.0),
          const _PlanPreviewCard(),
          const SizedBox(height: 20.0),
          _HeroCta(label: 'Buat rencana hafalan', onPressed: onCreate),
        ],
      ),
    );
  }
}

/// Permukaan gelap ringkasan saat sudah punya riwayat hafalan.
class _HistoryHero extends StatelessWidget {
  final int surahCount;
  final int totalVerses;
  final VoidCallback onCreate;

  const _HistoryHero({
    required this.surahCount,
    required this.totalVerses,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return QfPlanSurface(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _HeroBadge('Mode hafalan'),
          const SizedBox(height: 16.0),
          Text(
            'Lanjutkan\nhafalanmu',
            style: typography.heading.copyWith(
              color: Colors.white,
              fontSize: 24.0,
              fontWeight: FontWeight.w700,
              height: 1.25,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 10.0),
          Text(
            '$surahCount surah · $totalVerses ayat tersimpan. Mulai rencana '
            'baru untuk menambah hafalan tanpa kehilangan yang lama.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 13.0,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 20.0),
          _HeroCta(label: 'Buat rencana baru', onPressed: onCreate),
        ],
      ),
    );
  }
}

/// Lencana kecil di puncak hero gelap.
class _HeroBadge extends StatelessWidget {
  final String label;

  const _HeroBadge(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.0,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

/// CTA utama di dalam hero — putih solid, varian [QfButtonVariant.light].
class _HeroCta extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _HeroCta({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return QfButton(
      onPressed: onPressed,
      variant: QfButtonVariant.light,
      size: QfButtonSize.lg,
      icon: LucideIcons.plus,
      label: label,
      expand: true,
    );
  }
}

/// Pratinjau mini tampilan hafalan: surah + kemajuan harian.
///
/// Murni ilustrasi (angka contoh), supaya layar kosong tetap terasa hidup.
class _PlanPreviewCard extends StatelessWidget {
  const _PlanPreviewCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.bookOpen,
                size: 15.0,
                color: Colors.white.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text(
                  'Al-Mulk · 30 ayat',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14.0),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Kemajuan hafalan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 11.5,
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Text(
                '7%',
                style: typography.heading.copyWith(
                  color: Colors.white,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8.0),
          ClipRRect(
            borderRadius: BorderRadius.circular(100.0),
            child: Stack(
              children: [
                Container(
                  height: 6.0,
                  color: Colors.white.withValues(alpha: 0.12),
                ),
                FractionallySizedBox(
                  widthFactor: 0.07,
                  child: Container(
                    height: 6.0,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [colors.accent, colors.accentDeep],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8.0),
          Text(
            'Hari 2 dari 30 · 1 ayat per hari',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.45),
              fontSize: 11.0,
            ),
          ),
        ],
      ),
    );
  }
}

/// Cara kerja sebagai daftar langkah di dalam satu kartu.
class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const QfSectionLabel('Cara kerja'),
        const SizedBox(height: QurafySpacing.space2),
        QfSurfaceCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              const _HowRow(
                icon: LucideIcons.headphones,
                title: 'Dengar',
                description: 'Dengarkan murottal ayat, lalu tirukan bacaannya.',
              ),
              _divider(colors),
              const _HowRow(
                icon: LucideIcons.bookOpen,
                title: 'Baca',
                description: 'Baca sambil melihat teks sampai lancar.',
              ),
              _divider(colors),
              const _HowRow(
                icon: LucideIcons.mic,
                title: 'Uji',
                description: 'Lafalkan dari hafalan, lalu periksa hasilnya.',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _divider(QurafyColors colors) {
    return Container(
      height: 1.0,
      margin: const EdgeInsets.only(left: 68.0),
      color: colors.edgeSoft,
    );
  }
}

/// Satu langkah cara kerja: kotak ikon + judul + keterangan.
class _HowRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _HowRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: 14.0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40.0,
            height: 40.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Icon(icon, size: 19.0, color: colors.muted),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 1.0),
                Text(
                  title,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  description,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.5,
                    height: 1.45,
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

/// Daftar surah yang sudah dihafal, dalam satu kartu berbaris.
class _MemorizedSurahList extends StatelessWidget {
  final List<HifzMemorizedSurah> surahs;

  const _MemorizedSurahList({required this.surahs});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return QfSurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < surahs.length; i++) ...[
            if (i > 0)
              Container(
                height: 1.0,
                margin: const EdgeInsets.only(left: 62.0),
                color: colors.edgeSoft,
              ),
            _MemorizedSurahRow(item: surahs[i]),
          ],
        ],
      ),
    );
  }
}

/// Satu baris surah: nomor · nama + jumlah ayat · status penguasaan.
class _MemorizedSurahRow extends StatelessWidget {
  final HifzMemorizedSurah item;

  const _MemorizedSurahRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final surah = quranSurahs[item.surahNumber - 1];
    final isHafal = item.mastery == HifzMastery.hafal;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: 12.0,
      ),
      child: Row(
        children: [
          QfNumberBadge(
            label: '${surah.number}',
            size: 34.0,
            radius: 10.0,
            fontSize: 12.5,
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  surah.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.0,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  '${item.memorizedVerses} dari ${surah.totalVerses} ayat',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          QfChip(
            label: isHafal ? 'Hafal' : 'Muraja\'ah',
            variant: isHafal ? QfChipVariant.completed : QfChipVariant.neutral,
          ),
        ],
      ),
    );
  }
}

/// Daftar riwayat rencana hafalan yang sudah selesai.
class _HistoryList extends StatelessWidget {
  final List<HifzHistoryEntry> entries;

  const _HistoryList({required this.entries});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return QfSurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0)
              Container(
                height: 1.0,
                margin: const EdgeInsets.only(left: 62.0),
                color: colors.edgeSoft,
              ),
            _HistoryRow(entry: entries[i]),
          ],
        ],
      ),
    );
  }
}

/// Satu baris riwayat: ikon selesai · judul + periode · jumlah ayat.
class _HistoryRow extends StatelessWidget {
  final HifzHistoryEntry entry;

  const _HistoryRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: 12.0,
      ),
      child: Row(
        children: [
          Container(
            width: 34.0,
            height: 34.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: Icon(
              LucideIcons.bookOpenCheck,
              size: 17.0,
              color: colors.accent,
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.0,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  entry.period,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          Text(
            '${entry.verses} ayat',
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
