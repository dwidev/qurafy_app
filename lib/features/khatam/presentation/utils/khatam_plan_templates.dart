import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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
