import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../analytics/presentation/widgets/prayer_time_card.dart';
import '../../domain/entities/khatam_group_analytics.dart';
import '../l10n/khatam_group_labels.dart';

/// Kartu **waktu tilawah grup** — sebaran durasi baca kolektif menurut waktu
/// salat (Subuh … Malam).
///
/// Sumber: [KhatamGroupAnalytics.prayerDistribution] — total **detik** baca
/// grup pada tiap ember (dihitung server dari `startedAt` sesi asli). Karena
/// itu kartu ini menggambarkan **kebiasaan baca nyata**, bukan `timeRange`
/// papan giliran yang cuma perkiraan urutan (`§3.20.0`).
///
/// Tampilannya **sepenuhnya milik [PrayerTimeCard]** bersama — kartu personal
/// memakai widget yang sama, jadi sebaran waktu salat punya satu desain di
/// seluruh app. Yang ditambahkan di sini hanya dua angka khas grup lewat
/// `stats`: **waktu utama** (`primeTimeWindow`) dan **durasi baca**
/// (`total.minutes`).
///
/// Ketujuh ember **selalu** ditampilkan, termasuk yang 0% — sebaran nol adalah
/// fakta ("grup belum pernah membaca di Dhuha"), bukan sampah yang dibuang.
/// Bila *seluruh* ember nol, kartu menampilkan pesan jujur alih-alih tujuh
/// baris 0%.
class GroupPrayerTimeCard extends StatelessWidget {
  final KhatamPrayerDistribution distribution;

  const GroupPrayerTimeCard({super.key, required this.distribution});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final totalSeconds = distribution.totalSeconds;
    final primeTimeLabel = distribution.localizedPrimeTimeLabel(l10n);

    return PrayerTimeCard(
      // Ketujuh ember selalu tampil, termasuk yang 0% — sebaran nol adalah
      // fakta ("grup belum pernah membaca di Dhuha"), bukan sampah.
      buckets: _buckets(l10n),
      // Kecuali bila tak ada satu pun detik bertimestamp: tujuh baris 0% hanya
      // akan menyamar sebagai data.
      emptyMessage: totalSeconds > 0 ? null : l10n.khatamGroupNoPrayerData,
      stats: [
        PrayerTimeStat(
          label: l10n.khatamGroupPrimeTime,
          value: primeTimeLabel.isNotEmpty ? primeTimeLabel : '-',
          icon: LucideIcons.sunrise,
        ),
        PrayerTimeStat(
          label: l10n.khatamGroupReadingDuration,
          value: totalSeconds > 0 ? _formatMinutes(l10n, distribution) : '-',
          icon: LucideIcons.activity,
        ),
      ],
    );
  }

  /// Tujuh ember waktu salat, persennya dihitung dari total detik server.
  ///
  /// Pembulatan ke bawah, sama seperti [KhatamPrayerDistribution.percentOf],
  /// supaya angka di kartu tidak pernah melebih-lebihkan.
  List<PrayerTimeBucket> _buckets(AppLocalizations l10n) {
    final total = distribution.totalSeconds;
    PrayerTimeBucket bucket(String label, int seconds) => PrayerTimeBucket(
      label: label,
      percent: total == 0 ? 0 : (seconds * 100 / total).floor(),
    );

    return [
      bucket(l10n.khatamGroupPrayerSubuh, distribution.subuh),
      bucket(l10n.khatamGroupPrayerDhuha, distribution.dhuha),
      bucket(l10n.khatamGroupPrayerDzuhur, distribution.dzuhur),
      bucket(l10n.khatamGroupPrayerAshar, distribution.ashar),
      bucket(l10n.khatamGroupPrayerMaghrib, distribution.maghrib),
      bucket(l10n.khatamGroupPrayerIsya, distribution.isya),
      bucket(l10n.khatamGroupPrayerNight, distribution.night),
    ];
  }

  /// Label durasi baca siap tampil, mis. `"42 min"`.
  ///
  /// Memakai `distribution.total.minutes` **dari server** (§3.20.14) — jangan
  /// hitung sendiri dari `totalSeconds`, agar "Durasi baca" konsisten dengan
  /// bar aktivitas mingguan (keduanya lewat `timeutil.SecondsToMinutes`).
  static String _formatMinutes(
    AppLocalizations l10n,
    KhatamPrayerDistribution distribution,
  ) {
    return l10n.khatamGroupMinutes(distribution.total.minutes);
  }
}
