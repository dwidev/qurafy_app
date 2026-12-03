import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../l10n/generated/app_localizations.dart';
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
/// [KhatamPlanCalculator] di [subtitleFor], supaya angka tidak pernah basi kalau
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

  /// Ringkasan bahasa Inggris tanpa `BuildContext`; layar memakai
  /// [localizedSubtitle].
  String get subtitle =>
      '$durationDays days · about '
      '${KhatamPlanCalculator.calculateSummary(startMode: KhatamStartMode.juz, totalDays: durationDays, selectedJuz: 1).pagesPerDay.round()} pages a day';

  /// Ringkasan satu baris terlokalisasi: durasi + porsi harian.
  String localizedSubtitle(BuildContext context) => subtitleFor(context.l10n);

  /// Ringkasan yang sama tanpa `BuildContext`, dipakai pengujian.
  String subtitleFor(AppLocalizations l10n) {
    final summary = KhatamPlanCalculator.calculateSummary(
      startMode: KhatamStartMode.juz,
      totalDays: durationDays,
      selectedJuz: 1,
    );
    final pages = summary.pagesPerDay >= 20
        ? summary.pagesPerDay.round()
        : (summary.pagesPerDay >= 1 ? summary.pagesPerDay.ceil() : 1);
    return l10n.khatamTemplateSubtitle(durationDays, pages);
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
      _ => l10n.khatamDefaultPlanTitle,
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
      _ => l10n.khatamDefaultPlanTitle,
    };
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
      title: 'Khatam in a Month',
      description: 'A full 30-juz khatam in one month.',
      icon: LucideIcons.calendarCheck,
      durationDays: 30,
      suggestedName: 'Khatam in a Month',
    ),
    KhatamPlanTemplate(
      title: 'A Month and a Half',
      description: 'A little roomier than a month, still steady.',
      icon: LucideIcons.zap,
      durationDays: 45,
      suggestedName: 'Khatam in a Month and a Half',
    ),
    KhatamPlanTemplate(
      title: 'Three Months',
      description: 'A middle pace most people can keep.',
      icon: LucideIcons.calendarDays,
      durationDays: 90,
      suggestedName: 'Khatam in Three Months',
    ),
    KhatamPlanTemplate(
      title: 'A Relaxed Half Year',
      description: 'Six months for 30 juz — a calm pace.',
      icon: LucideIcons.leaf,
      durationDays: 180,
      suggestedName: 'Relaxed Half Year',
    ),
    KhatamPlanTemplate(
      title: 'A Relaxed Year',
      description: 'A full year for 30 juz, with no rush.',
      icon: LucideIcons.calendarRange,
      durationDays: 365,
      suggestedName: 'Relaxed Year',
    ),
  ];
}
