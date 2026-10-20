import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../utils/khatam_plan_templates.dart';

/// Layar pembuka tab Khatam Planner saat pengguna belum punya rencana.
///
/// Bentuknya mengikuti layar pembuka Khatam Bareng: satu permukaan gelap fokus
/// di puncak yang memuat judul, pratinjau tampilan rencana, dan **CTA utama**
/// sekaligus — supaya mata tidak berpindah-pindah. Di bawahnya hanya tersisa
/// dua urusan ringan: memilih template siap pakai, dan tahu cara kerjanya.
///
/// Blok daftar bernomor ala wizard sengaja dibuang: layar kosong yang terasa
/// seperti dokumentasi membuat pengguna membaca, bukan mulai.
class KhatamEmptyState extends StatelessWidget {
  final VoidCallback? onCreatePlanPressed;

  /// Dipanggil saat satu template dipilih. Pemanggil mengoper nama & durasi
  /// template itu ke form buat rencana, sehingga sekali ketuk langsung membuka
  /// form yang sudah terisi.
  final ValueChanged<KhatamPlanTemplate>? onTemplateSelected;

  const KhatamEmptyState({
    super.key,
    this.onCreatePlanPressed,
    this.onTemplateSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        QurafySpacing.space5,
        MediaQuery.paddingOf(context).top + QurafySpacing.space4,
        QurafySpacing.space5,
        QurafySpacing.space8,
      ),
      children: [
        _PlanEmptyHero(onCreate: onCreatePlanPressed),

        const SizedBox(height: QurafySpacing.space6),

        // ── Template siap pakai ────────────────────────────────────────
        // Jalan tercepat masuk: satu ketukan, form langsung sesuai. Karena itu
        // ia tampil tepat di bawah hero, sebelum penjelasan apa pun.
        _SectionLabel(
          text: 'MULAI DARI TEMPLATE',
          trailing: '${KhatamPlanTemplate.all.length} pilihan',
        ),
        const SizedBox(height: QurafySpacing.space1),
        for (var i = 0; i < KhatamPlanTemplate.all.length; i++) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.only(left: 54.0),
              child: Container(height: 1.0, color: colors.edgeSoft),
            ),
          _TemplateRow(
            template: KhatamPlanTemplate.all[i],
            onTap: () => onTemplateSelected?.call(KhatamPlanTemplate.all[i]),
          ),
        ],

        const SizedBox(height: QurafySpacing.space8),

        // ── Cara kerjanya ──────────────────────────────────────────────
        // Penjelasan, bukan aksi — jadi disajikan sebagai tiga baris tenang
        // berikon, bukan kartu atau daftar bernomor yang berebut perhatian
        // dengan tombol utama.
        _SectionLabel(text: 'CARA KERJANYA'),
        const SizedBox(height: QurafySpacing.space3),
        const _HowItWorksRow(
          icon: LucideIcons.compass,
          text: 'Tentukan titik mulai: Juz, Surah:Ayat, atau Halaman.',
        ),
        const SizedBox(height: QurafySpacing.space3),
        const _HowItWorksRow(
          icon: LucideIcons.calendarRange,
          text: 'Pilih durasi atau tanggal selesai — sisanya dihitung Qurafy.',
        ),
        const SizedBox(height: QurafySpacing.space3),
        const _HowItWorksRow(
          icon: LucideIcons.bookOpenCheck,
          text: 'Ikuti porsi harian sampai khatam. Bacaanmu tercatat rapi.',
        ),
      ],
    );
  }
}

/// Label seksi bergaya sama di seluruh layar: huruf kecil, renggang, redup.
class _SectionLabel extends StatelessWidget {
  final String text;
  final String? trailing;

  const _SectionLabel({required this.text, this.trailing});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        // `Expanded` + ellipsis: label seksi tetap satu baris walau layar
        // sempit atau ada teks penghitung di kanan.
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 10.0,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: QurafySpacing.space2),
          Text(
            trailing!,
            maxLines: 1,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 11.0,
            ),
          ),
        ],
      ],
    );
  }
}

/// Permukaan gelap pembuka: judul + pratinjau tampilan rencana + CTA utama.
class _PlanEmptyHero extends StatelessWidget {
  final VoidCallback? onCreate;

  const _PlanEmptyHero({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return QfPlanSurface(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10.0,
              vertical: 4.0,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
            ),
            child: const Text(
              'KHATAM PLANNER',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10.0,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: 16.0),
          Text(
            'Khatam sekali,\nsatu ayat tiap hari',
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
            'Buat targetmu, dan Qurafy menyusun jadwal bacaan harian sampai '
            'kamu khatam.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 13.0,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 22.0),
          const _PlanPreviewCard(),
          const SizedBox(height: 20.0),
          _HeroCta(onPressed: onCreate),
        ],
      ),
    );
  }
}

/// CTA utama di dalam hero.
///
/// Tombol putih penuh dengan teks gelap dan panah di kanan — kontras tenang di
/// atas gradasi gelap, sama seperti "Buat grup baru" di layar Khatam Bareng.
class _HeroCta extends StatelessWidget {
  final VoidCallback? onPressed;

  const _HeroCta({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 15.0),
          child: Row(
            children: [
              const Icon(
                LucideIcons.plus,
                size: 18.0,
                color: Color(0xFF0A0A0A),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(
                  'Buat rencana khatam',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.copyWith(
                    color: const Color(0xFF0A0A0A),
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(
                LucideIcons.arrowRight,
                size: 18.0,
                color: Color(0xFF0A0A0A),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pratinjau mini tampilan rencana: label hari + bilah kemajuan hijau.
///
/// Murni ilustrasi (angka contoh), agar layar kosong tetap "bernyawa" dan
/// pengguna langsung paham wujud halaman rencana. Tidak ada data asli yang
/// dibaca di sini.
class _PlanPreviewCard extends StatelessWidget {
  const _PlanPreviewCard();

  @override
  Widget build(BuildContext context) {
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
                  'Juz 12 · Hal. 231',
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
                  'JADWAL HARIAN',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.45),
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Text(
                'Hari 12',
                style: typography.heading.copyWith(
                  color: Colors.white,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w700,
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
                  widthFactor: 0.4,
                  child: Container(
                    height: 6.0,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF4ADE80), Color(0xFF16A34A)],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8.0),
          Text(
            'Hari 12 dari 30 · sekitar 20 halaman hari ini',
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

/// Baris satu template siap pakai: ikon + judul + ringkasan + chevron.
///
/// Sama seperti baris "cara membaca" di layar Khatam Bareng: ringan, tanpa
/// kartu, agar empat pilihan tidak menjelma jadi dinding kotak.
class _TemplateRow extends StatelessWidget {
  final KhatamPlanTemplate template;
  final VoidCallback onTap;

  const _TemplateRow({required this.template, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38.0,
                height: 38.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                ),
                child: Icon(template.icon, size: 19.0, color: colors.muted),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 1.0),
                    Text(
                      template.title,
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w600,
                        fontSize: 15.0,
                      ),
                    ),
                    const SizedBox(height: 3.0),
                    Text(
                      template.subtitle,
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
              Padding(
                padding: const EdgeInsets.only(top: 9.0),
                child: Icon(
                  LucideIcons.chevronRight,
                  size: 18.0,
                  color: colors.faint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu baris penjelasan "cara kerjanya": ikon tipis + teks.
class _HowItWorksRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _HowItWorksRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1.0),
          child: Icon(icon, size: 16.0, color: colors.faint),
        ),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Text(
            text,
            style: typography.body.copyWith(
              color: colors.body,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}
