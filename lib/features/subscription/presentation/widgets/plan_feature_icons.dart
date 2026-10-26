import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/feature_keys.dart';
import '../../domain/entities/subscription_plan.dart';

/// Ikon untuk setiap baris fitur di kartu paket.
///
/// `docs/design-system.md` §11.1: ikon benefit selalu `muted` — hijau hanya
/// untuk wordmark PRO dan CTA. Fungsi di sini murni (tanpa widget) supaya bisa
/// diuji tanpa membangun UI.
class PlanFeatureIcons {
  const PlanFeatureIcons._();

  /// Ikon yang dipakai bila tidak ada yang cocok. Netral, bukan error:
  /// copy fitur boleh berubah di server kapan saja tanpa merusak tampilan.
  static const fallback = LucideIcons.sparkles;

  /// Pemetaan langsung dari `FeatureKeys` (`docs/api-contract.md` §9). Tiap
  /// fitur sengaja punya ikon sendiri supaya daftar terbaca sebagai katalog
  /// kemampuan, bukan baris centang yang seragam.
  static const _byKey = <String, IconData>{
    FeatureKeys.analyticsHistory: LucideIcons.chartColumn,
    FeatureKeys.weeklyRecap: LucideIcons.calendarRange,
    FeatureKeys.archiveExport: LucideIcons.download,
    FeatureKeys.archiveShare: LucideIcons.share2,
    FeatureKeys.shareCardStyles: LucideIcons.image,
    FeatureKeys.reminderWeekend: LucideIcons.calendarHeart,
    FeatureKeys.reminderBehind: LucideIcons.bellRing,
    FeatureKeys.reminderCustomSendHour: LucideIcons.clock,
    FeatureKeys.unlimitedPause: LucideIcons.infinity,
    FeatureKeys.groupKhatamHost: LucideIcons.users,
    FeatureKeys.backgroundAudio: LucideIcons.headphones,
    FeatureKeys.proBadge: LucideIcons.badgeCheck,
    FeatureKeys.priorityFeatureReview: LucideIcons.messageSquareHeart,
  };

  /// Kata kunci judul → ikon, diperiksa berurutan dari yang paling spesifik.
  ///
  /// Diperlukan karena `featureItems` (§9.1.3) hanya membawa teks siap tampil
  /// tanpa feature key, sementara `features` kosong untuk paket Gratis.
  ///
  /// "jam" sengaja mendahului "notifikasi": pada copy seperti "Kustom jam
  /// notifikasi", yang lebih spesifik adalah pengaturannya, bukan kanal
  /// notifikasinya.
  static const _byKeyword = <(String, IconData)>[
    ('ekspor', LucideIcons.download),
    ('csv', LucideIcons.download),
    ('arsip', LucideIcons.archive),
    ('analitik', LucideIcons.chartColumn),
    ('grafik', LucideIcons.chartColumn),
    ('rekap', LucideIcons.calendarRange),
    ('jeda', LucideIcons.infinity),
    ('pulihkan', LucideIcons.refreshCw),
    ('recovery', LucideIcons.refreshCw),
    ('jam', LucideIcons.clock),
    ('waktu', LucideIcons.clock),
    ('pengingat', LucideIcons.bellRing),
    ('notifikasi', LucideIcons.bellRing),
    ('audio', LucideIcons.headphones),
    ('qari', LucideIcons.headphones),
    ('grup', LucideIcons.users),
    ('kelompok', LucideIcons.users),
    ('bagikan', LucideIcons.share2),
    ('share', LucideIcons.share2),
    ('kartu', LucideIcons.image),
    ('tema', LucideIcons.palette),
    ('lencana', LucideIcons.badgeCheck),
    ('badge', LucideIcons.badgeCheck),
    ('prioritas', LucideIcons.messageSquareHeart),
    ('khatam', LucideIcons.bookOpen),
    ('mushaf', LucideIcons.bookOpen),
    ('baca', LucideIcons.bookOpen),
    ('terjemahan', LucideIcons.languages),
    ('surah', LucideIcons.bookOpen),
    ('juz', LucideIcons.bookOpen),
  ];

  /// Ikon untuk sebuah feature key. `null` bila key tidak dikenal.
  static IconData? forFeatureKey(String? key) {
    if (key == null) return null;
    return _byKey[key];
  }

  /// Ikon untuk satu baris fitur.
  ///
  /// Urutan: kata kunci judul (memberi tiap fitur ikon yang berbeda-beda) →
  /// feature key sebagai fallback bila judul tidak mengandung kata kunci
  /// dikenal → [fallback].
  ///
  /// Kata kunci didahulukan karena `features` (§9.1.3) adalah daftar datar key
  /// untuk gating — bukan array sejajar dengan `featureItems` — sehingga tidak
  /// bisa dipakai untuk memetakan ikon per-item. Judul tiap fitur justru unik
  /// dan stabil, jadi itulah kunci ikon yang benar.
  static IconData forItem(
    PlanFeatureItem item, {
    List<String> featureKeys = const [],
  }) {
    final title = item.title.toLowerCase();
    if (title.trim().isNotEmpty) {
      for (final (keyword, icon) in _byKeyword) {
        if (title.contains(keyword)) return icon;
      }
    }

    for (final key in featureKeys) {
      final icon = forFeatureKey(key);
      if (icon != null) return icon;
    }

    return fallback;
  }
}
