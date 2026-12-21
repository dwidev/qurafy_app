import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/search_text.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/chips/qf_chip.dart';
import '../../../../core/widgets/inputs/qf_number_badge.dart';
import '../../../../core/widgets/inputs/qf_text_field.dart';
import '../hifz_demo_data.dart';
import '../widgets/hifz_intro_overlay.dart';

/// Layar rencana hafalan saat belum ada rencana aktif.
///
/// Punya dua keadaan:
/// 1. **Benar-benar kosong** — hero pembuka + muraja'ah bebas (grid surah) +
///    penjelasan cara kerja.
/// 2. **Ada riwayat** — ringkasan hafalan, daftar surah yang sudah dihafal,
///    muraja'ah bebas, dan riwayat rencana yang sudah selesai.
///
/// Setiap kali dibuka, [HifzIntroOverlay] tampil di atas layar ini dengan
/// catatan bahwa mode hafalan masih dalam pengembangan.
///
/// shortcut: keadaan "ada riwayat" memakai data dummy ([hifz_demo_data.dart])
/// dan ditukar lewat tombol pratinjau di app bar, tanpa backend.
class HifzEmptyPage extends StatefulWidget {
  const HifzEmptyPage({super.key});

  @override
  State<HifzEmptyPage> createState() => _HifzEmptyPageState();
}

class _HifzEmptyPageState extends State<HifzEmptyPage> {
  /// Keadaan yang sedang dipratinjau. Bawaan: benar-benar kosong.
  bool _hasHistory = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) HifzIntroOverlay.show(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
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
                ? context.l10n.hifzPreviewEmpty
                : context.l10n.hifzPreviewHistory,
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

/// Keadaan benar-benar kosong: hero pembuka + muraja'ah bebas + cara kerja.
class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _EmptyHero(onCreate: () => context.push(AppRouter.hifzGoalPath)),
        const SizedBox(height: QurafySpacing.space8),
        const _FreeMurajaahSection(),
        const SizedBox(height: QurafySpacing.space8),
        const _HowItWorks(),
      ],
    );
  }
}

/// Keadaan ada riwayat: ringkasan + surah dihafal + muraja'ah bebas + riwayat.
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
          context.l10n.hifzMemorizedSurahs,
          trailing: _CountText(context.l10n.hifzSurahCount(memorized.length)),
        ),
        const SizedBox(height: QurafySpacing.space2),
        _MemorizedSurahList(surahs: memorized),

        const SizedBox(height: QurafySpacing.space8),

        const _FreeMurajaahSection(),

        const SizedBox(height: QurafySpacing.space8),

        QfSectionLabel(
          context.l10n.hifzHistory,
          trailing: _CountText(context.l10n.hifzPlanCount(history.length)),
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
          _HeroBadge(context.l10n.hifzModeBadge),
          const SizedBox(height: 16.0),
          Text(
            context.l10n.hifzEmptyHeroTitle,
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
            context.l10n.hifzEmptyHeroBody,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 13.0,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 22.0),
          const _PlanPreviewCard(),
          const SizedBox(height: 20.0),
          _HeroCta(label: context.l10n.hifzCreatePlan, onPressed: onCreate),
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
          _HeroBadge(context.l10n.hifzModeBadge),
          const SizedBox(height: 16.0),
          Text(
            context.l10n.hifzContinueHeroTitle,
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
            context.l10n.hifzHistoryHeroBody(surahCount, totalVerses),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 13.0,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 20.0),
          _HeroCta(label: context.l10n.hifzCreateNewPlan, onPressed: onCreate),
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
                  context.l10n.hifzPlanPreviewMeta(30),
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
                  context.l10n.hifzProgressLabel,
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
            context.l10n.hifzPreviewScheduleLine,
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

/// Bagian Muraja'ah bebas: grid 2 kolom untuk 8 surah pilihan + tombol sheet
/// pencarian seluruh 114 surah.
///
/// Mengetuk surah membuka [HifzMurajaahPage] — mushaf mode hafalan dengan teks
/// tersembunyi + mikrofon — langsung di halaman awal surah tersebut.
class _FreeMurajaahSection extends StatelessWidget {
  const _FreeMurajaahSection();

  void _openSurah(BuildContext context, SurahModel surah) {
    context.push(AppRouter.hifzMurajaahRoute(getSurahStartPage(surah.number)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final popular = [for (final num in hifzPopularSurahs) quranSurahs[num - 1]];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        QfSectionLabel(
          context.l10n.hifzFreeMurajaah,
          trailing: _AllSurahTrigger(
            onTap: () => _MurajaahSurahPickerSheet.show(
              context,
              onSelected: (surah) => _openSurah(context, surah),
            ),
          ),
        ),
        const SizedBox(height: 4.0),
        Text(
          context.l10n.hifzFreeMurajaahBody,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.5,
            height: 1.45,
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        for (var i = 0; i < popular.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 10.0),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MurajaahSurahGridCard(
                    surah: popular[i],
                    onTap: () => _openSurah(context, popular[i]),
                  ),
                ),
                const SizedBox(width: 10.0),
                Expanded(
                  child: i + 1 < popular.length
                      ? _MurajaahSurahGridCard(
                          surah: popular[i + 1],
                          onTap: () => _openSurah(context, popular[i + 1]),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Tombol teks kecil di kanan [QfSectionLabel] untuk membuka seluruh 114 surah.
class _AllSurahTrigger extends StatelessWidget {
  final VoidCallback onTap;

  const _AllSurahTrigger({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Semantics(
      button: true,
      label: context.l10n.hifzSearchAllSurahs,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.search, size: 12.5, color: colors.ink),
              const SizedBox(width: 4.0),
              Text(
                context.l10n.hifzAllSurahs,
                style: typography.caption.copyWith(
                  color: colors.ink,
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 2.0),
              Icon(LucideIcons.chevronRight, size: 13.5, color: colors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu satu surah di grid 2 kolom Muraja'ah bebas.
///
/// Menampilkan nomor surah, kaligrafi nama Arab, nama Latin, dan jumlah ayat
/// serta halaman awal mushaf.
class _MurajaahSurahGridCard extends StatelessWidget {
  final SurahModel surah;
  final VoidCallback onTap;

  const _MurajaahSurahGridCard({required this.surah, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final startPage = getSurahStartPage(surah.number);

    return QfSurfaceCard(
      radius: 16.0,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              QfNumberBadge(
                label: '${surah.number}',
                size: 26.0,
                radius: 8.0,
                fontSize: 11.0,
              ),
              const SizedBox(width: QurafySpacing.space2),
              Flexible(
                child: Text(
                  surah.arabicName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.rtl,
                  style: typography.arabic.copyWith(
                    color: colors.ink,
                    fontSize: 18.0,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12.0),
          Column(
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
                  letterSpacing: -0.1,
                ),
              ),
              const SizedBox(height: 2.0),
              Text(
                context.l10n.hifzSurahMeta(surah.totalVerses, startPage),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet pemilih seluruh 114 surah untuk Muraja'ah bebas.
class _MurajaahSurahPickerSheet extends StatefulWidget {
  final ValueChanged<SurahModel> onSelected;

  const _MurajaahSurahPickerSheet({required this.onSelected});

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<SurahModel> onSelected,
  }) {
    final colors = context.colors;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (_) => _MurajaahSurahPickerSheet(onSelected: onSelected),
    );
  }

  @override
  State<_MurajaahSurahPickerSheet> createState() =>
      _MurajaahSurahPickerSheetState();
}

class _MurajaahSurahPickerSheetState extends State<_MurajaahSurahPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final q = normalizeForSearch(_query);

    final filtered = quranSurahs
        .where((surah) {
          if (q.isEmpty) return true;
          return surah.number.toString() == _query.trim() ||
              matchesQuery(surah.name, _query) ||
              matchesQuery(surah.translation, _query);
        })
        .toList(growable: false);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.78,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12.0),
              Center(
                child: Container(
                  width: 36.0,
                  height: 4.0,
                  decoration: BoxDecoration(
                    color: colors.edge,
                    borderRadius: BorderRadius.circular(
                      QurafySpacing.radiusPill,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 12.0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.hifzPickMurajaahSurah,
                            style: typography.heading.copyWith(
                              color: colors.ink,
                              fontWeight: FontWeight.w600,
                              fontSize: 18.0,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            context.l10n.hifzPickMurajaahBody,
                            style: typography.caption.copyWith(
                              color: colors.muted,
                              fontSize: 12.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12.0),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        LucideIcons.x,
                        size: 18.0,
                        color: colors.muted,
                      ),
                      tooltip: context.l10n.commonClose,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: QfTextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  textInputAction: TextInputAction.search,
                  hint: context.l10n.hifzSearchSurahHint,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 14.5,
                  ),
                  prefixIcon: Icon(
                    LucideIcons.search,
                    size: 18.0,
                    color: colors.muted,
                  ),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: Icon(
                            LucideIcons.x,
                            size: 16.0,
                            color: colors.muted,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
              const SizedBox(height: 12.0),
              Container(height: 1.0, color: colors.edgeSoft),
              Flexible(
                child: filtered.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20.0,
                          vertical: 36.0,
                        ),
                        child: Center(
                          child: Text(
                            context.l10n.hifzSearchNoResult(_query),
                            textAlign: TextAlign.center,
                            style: typography.body.copyWith(
                              color: colors.muted,
                              fontSize: 13.0,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => Container(
                          height: 1.0,
                          margin: const EdgeInsets.only(left: 66.0),
                          color: colors.edgeSoft,
                        ),
                        itemBuilder: (context, index) {
                          final surah = filtered[index];
                          return _PickerSurahRow(
                            surah: surah,
                            onTap: () {
                              Navigator.of(context).pop();
                              widget.onSelected(surah);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu baris surah di dalam sheet pencarian Muraja'ah bebas.
class _PickerSurahRow extends StatelessWidget {
  final SurahModel surah;
  final VoidCallback onTap;

  const _PickerSurahRow({required this.surah, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final startPage = getSurahStartPage(surah.number);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
        child: Row(
          children: [
            QfNumberBadge(
              label: '${surah.number}',
              size: 34.0,
              radius: 10.0,
              fontSize: 12.0,
            ),
            const SizedBox(width: 12.0),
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
                    context.l10n.hifzSurahTranslationMeta(
                      surah.translation,
                      surah.totalVerses,
                      startPage,
                    ),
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
            const SizedBox(width: 12.0),
            Text(
              surah.arabicName,
              textDirection: TextDirection.rtl,
              style: typography.arabic.copyWith(
                color: colors.ink,
                fontSize: 18.0,
                height: 1.2,
              ),
            ),
          ],
        ),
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
        QfSectionLabel(context.l10n.hifzHowItWorks),
        const SizedBox(height: QurafySpacing.space2),
        QfSurfaceCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _HowRow(
                icon: LucideIcons.headphones,
                title: context.l10n.hifzStepListen,
                description: context.l10n.hifzStepListenBody,
              ),
              _divider(colors),
              _HowRow(
                icon: LucideIcons.bookOpen,
                title: context.l10n.hifzStepRead,
                description: context.l10n.hifzStepReadBody,
              ),
              _divider(colors),
              _HowRow(
                icon: LucideIcons.mic,
                title: context.l10n.hifzStepTest,
                description: context.l10n.hifzStepTestBody,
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

    return InkWell(
      onTap: () => context.push(
        AppRouter.hifzMurajaahRoute(getSurahStartPage(surah.number)),
      ),
      child: Padding(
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
                    context.l10n.hifzMemorizedOfTotal(
                      item.memorizedVerses,
                      surah.totalVerses,
                    ),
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
              label: isHafal
                  ? context.l10n.hifzStatusMemorized
                  : context.l10n.hifzStatusReview,
              variant: isHafal
                  ? QfChipVariant.completed
                  : QfChipVariant.neutral,
            ),
          ],
        ),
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
                  context.l10n.hifzCompletedOn(
                    DateFormat(
                      'd MMM yyyy',
                      Localizations.localeOf(context).toString(),
                    ).format(entry.completedAt),
                  ),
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
            context.l10n.hifzVerseCount(entry.verses),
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
