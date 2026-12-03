import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../domain/utils/khatam_plan_calculator.dart';

/// Template khatam bawaan yang ditawarkan di layar kosong Khatam Planner.
///
/// Semua template membaca **30 juz penuh mulai dari Juz 1**; yang membedakan
/// hanya tempo: berapa lama perjalanan itu ingin ditempuh. Jadi pengguna tidak
/// memilih "dari mana", hanya "seberapa santai".
///
/// Memilih satu template **langsung mengisi form buat rencana**: [suggestedName]
/// menjadi nama rencana dan [durationDays] menjadi durasi (tanggal target ikut
/// dihitung). Alurnya lewat `KhatamEmptyState.onTemplateSelected` →
/// `AppNavigator.openCreatePlan(initialName, durationDays)`. Karena itu
/// definisinya sengaja ditaruh di layer presentasi — ia mendampingi layar yang
/// menampilkannya, bukan aturan domain.
///
/// Yang disimpan hanya durasi. Ringkasan seperti "~4 hal/hari" dihitung dari
/// [KhatamPlanCalculator] di [subtitle], supaya angka tidak pernah basi kalau
/// rumus perhitungannya berubah.
@immutable
class KhatamPlanTemplate {
  final String title;
  final String description;
  final IconData icon;

  /// Panjang perjalanan dalam hari. Titik awal selalu Juz 1, jadi tidak perlu
  /// disimpan per template.
  final int durationDays;

  /// Nama yang disarankan saat form dibuka; tetap bisa diganti pengguna.
  final String suggestedName;

  const KhatamPlanTemplate({
    required this.title,
    required this.description,
    required this.icon,
    required this.durationDays,
    required this.suggestedName,
  });

  /// Ringkasan satu baris di bawah judul: durasi + porsi harian.
  ///
  /// Porsi harian dihitung dengan kalkulator yang sama seperti form, jadi
  /// angkanya konsisten dengan yang nanti terlihat di kartu Ringkasan.
  String get subtitle {
    final summary = KhatamPlanCalculator.calculateSummary(
      startMode: KhatamStartMode.juz,
      totalDays: durationDays,
      selectedJuz: 1,
    );

    return '$durationDays hari · ${_perDayLabel(summary.pagesPerDay)}';
  }

  /// Porsi harian yang mudah dibaca. Di bawah satu halaman per hari, angka
  /// dibulatkan ke "1 hal/hari" — menampilkan "0 hal/hari" akan menyesatkan.
  String _perDayLabel(double pagesPerDay) {
    if (pagesPerDay >= 20) return '~${pagesPerDay.round()} hal/hari';
    if (pagesPerDay >= 1) return '~${pagesPerDay.ceil()} hal/hari';
    return '~1 hal/hari';
  }

  /// Judul template terlokalisasi berdasarkan [durationDays].
  String localizedTitle(BuildContext context) {
    final l10n = context.l10n;
    return switch (durationDays) {
      30 => l10n.khatamTemplate30Title,
      45 => l10n.khatamTemplate45Title,
      90 => l10n.khatamTemplate90Title,
      180 => l10n.khatamTemplate180Title,
      365 => l10n.khatamTemplate365Title,
      _ => title,
    };
  }

  /// Nama saran terlokalisasi saat form buat rencana dibuka.
  String localizedSuggestedName(BuildContext context) {
    final l10n = context.l10n;
    return switch (durationDays) {
      30 => l10n.khatamTemplate30SuggestedName,
      45 => l10n.khatamTemplate45SuggestedName,
      90 => l10n.khatamTemplate90SuggestedName,
      180 => l10n.khatamTemplate180SuggestedName,
      365 => l10n.khatamTemplate365SuggestedName,
      _ => suggestedName,
    };
  }

  /// Ringkasan satu baris terlokalisasi: durasi + porsi harian.
  String localizedSubtitle(BuildContext context) {
    final summary = KhatamPlanCalculator.calculateSummary(
      startMode: KhatamStartMode.juz,
      totalDays: durationDays,
      selectedJuz: 1,
    );
    final pages = summary.pagesPerDay >= 20
        ? summary.pagesPerDay.round()
        : (summary.pagesPerDay >= 1 ? summary.pagesPerDay.ceil() : 1);
    return context.l10n.khatamTemplateSubtitle(durationDays, pages);
  }

  /// Lima template bawaan: 30 juz penuh dari Juz 1, tempo berjenjang dari
  /// sebulan sampai setahun. Durasi panjang bukan "sekadar lambat" — ia
  /// pilihan sadar untuk yang ingin menjaga kebiasaan tanpa merasa dikejar
  /// target.
  ///
  /// Urutannya sengaja menaik supaya terlihat sebagai satu garis tempo yang
  /// mulus, bukan kumpulan angka acak.
  static const List<KhatamPlanTemplate> all = [
    KhatamPlanTemplate(
      title: 'Khatam Sebulan',
      description: 'Satu khatam 30 juz dalam sebulan penuh.',
      icon: LucideIcons.calendarCheck,
      durationDays: 30,
      suggestedName: 'Khatam Sebulan',
    ),
    KhatamPlanTemplate(
      title: 'Sebulan Setengah',
      description: 'Sedikit lebih longgar dari sebulan, tapi tetap gesit.',
      icon: LucideIcons.zap,
      durationDays: 45,
      suggestedName: 'Khatam Sebulan Setengah',
    ),
    KhatamPlanTemplate(
      title: 'Tiga Bulan',
      description: 'Tempo menengah yang paling banyak orang sanggup.',
      icon: LucideIcons.calendarDays,
      durationDays: 90,
      suggestedName: 'Khatam Tiga Bulan',
    ),
    KhatamPlanTemplate(
      title: 'Setengah Tahun Santai',
      description: 'Enam bulan untuk 30 juz — tempo yang tenang.',
      icon: LucideIcons.leaf,
      durationDays: 180,
      suggestedName: 'Setengah Tahun Santai',
    ),
    KhatamPlanTemplate(
      title: 'Satu Tahun Santai',
      description: 'Setahun penuh untuk 30 juz, tanpa terburu-buru.',
      icon: LucideIcons.calendarRange,
      durationDays: 365,
      suggestedName: 'Satu Tahun Santai',
    ),
  ];
}
