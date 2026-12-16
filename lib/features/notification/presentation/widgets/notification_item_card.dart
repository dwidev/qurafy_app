import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../domain/entities/notification_category.dart';
import '../../domain/entities/notification_item.dart';
import '../../domain/entities/notification_target.dart';

/// Ikon kategori.
///
/// Dipilih yang literal dan sesuai konteks aplikasi ini, bukan metafora umum
/// yang bisa dipakai produk apa saja:
/// - [LucideIcons.bookOpenCheck] untuk rencana khatam — khatam adalah
///   menyelesaikan bacaan Qur'an, jadi ikon buku yang tercentang lebih tepat
///   daripada metafora perjalanan seperti peta atau rute;
/// - [LucideIcons.sprout] untuk pencapaian — kebiasaan Qur'an dirawat dan
///   tumbuh; ini juga menghindari bahasa gamifikasi (api/rentetan hari) yang
///   nadanya tidak cocok dengan aplikasi ini;
/// - [LucideIcons.quote] untuk hikmah — hikmah datang sebagai kutipan ayat,
///   jadi tanda kutip berbicara langsung, bukan kilau "ajaib";
/// - [LucideIcons.calendarCheck] untuk ringkasan mingguan — rekap adalah
///   perhitungan atas hari-hari yang sudah lewat;
/// - [LucideIcons.users] untuk kabar kelompok — yang dibicarakan memang
///   orang-orang, bukan hasil bacaan satu orang.
IconData notificationCategoryIcon(NotificationCategory category) {
  switch (category) {
    case NotificationCategory.reminder:
      return LucideIcons.bookOpenCheck;
    case NotificationCategory.pencapaian:
      return LucideIcons.sprout;
    case NotificationCategory.hikmah:
      return LucideIcons.quote;
    case NotificationCategory.recap:
      return LucideIcons.calendarCheck;
    case NotificationCategory.kelompok:
      return LucideIcons.users;
  }
}

/// Satu kartu pemberitahuan yang dapat dibentangkan.
///
/// ## Susunan
///
/// Badge ikon kategori di kiri, lalu judul, isi, dan keterangan waktu di
/// kanannya. Yang belum dibaca ditandai oleh **dua** isyarat yang saling
/// menopang: latar `accentFaint` yang sangat tipis dan satu titik `danger`
/// kecil sejajar judul. Titiknya `danger`, bukan `accent`, mengikuti catatan
/// uji "penanda dibaca" — pembaca perlu tahu baris mana yang belum dibaca
/// sekilas pandang, dan hijau di aplikasi ini berarti "selesai/tumbuh",
/// bukan "menunggu". Latarnya `accentFaint` (6%), bukan `accentSoft` (10%):
/// satu daftar panjang berisi baris belum dibaca tidak boleh berubah jadi
/// blok warna.
///
/// Permukaannya memakai [QfSurfaceCard] — bukan `Container` + border + shadow
/// yang ditulis ulang di sini — jadi radius, border `edgeSoft`, dan bayangan
/// lembutnya selalu sama dengan kartu lain di aplikasi. [QfSurfaceCard.onTap]
/// menggantikan `InkWell` lama, sehingga ripple dan area ketuknya tetap
/// selebar kartu.
///
/// Membentangkan ([isExpanded]) menampilkan isi penuh tanpa batas baris, dan
/// menyingkap tombol aksi yang menuju tujuan pemberitahuan itu. Tombolnya
/// diturunkan dari [NotificationItem.target], jadi baris yang tidak punya
/// tujuan tidak menampilkan tombol apa pun.
class NotificationItemCard extends StatelessWidget {
  final NotificationItem item;

  /// Ketukan di badan baris: membentangkan atau menutup isi penuh.
  final VoidCallback? onTap;

  /// Ketukan pada tombol aksi: membuka tujuan tanpa menutup barisnya.
  final VoidCallback? onAction;

  /// Apakah isi penuh dan tombol aksinya sedang ditampilkan. Dikelola pemilik
  /// daftar supaya hanya satu baris yang terbuka pada satu waktu.
  final bool isExpanded;

  /// Apakah baris terakhir pada kelompoknya — dipakai untuk memberi jarak
  /// penutup lebih besar. Tidak ada garis yang perlu dimatikan.
  final bool isLast;

  /// Waktu acuan untuk label relatif. `null` berarti `DateTime.now()`.
  /// Hanya diisi oleh test supaya hasilnya tidak bergantung jam mesin.
  final DateTime? now;

  const NotificationItemCard({
    super.key,
    required this.item,
    this.onTap,
    this.onAction,
    this.isExpanded = false,
    this.isLast = false,
    this.now,
  });

  /// Selisih waktu dihitung dari `createdAt` server, bukan dari jam perangkat
  /// saat barisnya dibuat — perangkat yang jamnya melenceng tetap menampilkan
  /// selisih yang benar.
  ///
  /// `createdAt` berbentuk UTC, jadi ia dibawa ke waktu lokal lebih dulu.
  /// Tanpa itu, hitungan jamnya meleset sebesar offset zona waktu dan label
  /// seperti "20:00 WIB kemarin" akan muncul untuk pemberitahuan yang baru
  /// saja tiba — sekaligus bertentangan dengan kelompok tanggal di atasnya.
  String _formatTimeAgo(AppLocalizations l10n, DateTime dt) {
    final local = dt.toLocal();
    final current = now ?? DateTime.now();
    final diff = current.difference(local);

    // Selisih jam dipakai hanya di bawah satu hari, dan pergantian hari
    // kalender diperiksa lebih dulu: pukul 23:50 kemarin hanya 20 menit lalu,
    // tetapi menyebutnya "20 mnt" menyembunyikan bahwa harinya sudah berganti.
    final today = DateTime(current.year, current.month, current.day);
    final day = DateTime(local.year, local.month, local.day);
    final daysAgo = today.difference(day).inDays;

    if (daysAgo <= 0) {
      if (diff.inMinutes < 1) return l10n.notifTimeJustNow;
      if (diff.inMinutes < 60) return l10n.notifTimeMinutesAgo(diff.inMinutes);
      return l10n.notifTimeHoursAgo(diff.inHours);
    }
    if (daysAgo == 1) return l10n.notifBucketYesterday;
    if (daysAgo < 7) return l10n.notifTimeDaysAgo(daysAgo);
    return '${local.day}/${local.month}/${local.year}';
  }

  /// Label tombol aksi untuk sebuah tujuan.
  ///
  /// Kata kerjanya menyebut apa yang akan terjadi, bukan "Selengkapnya" yang
  /// tidak menjanjikan apa-apa: pengguna tahu ke mana ia akan dibawa sebelum
  /// menekan.
  String _actionLabel(AppLocalizations l10n, NotificationTarget target) {
    switch (target) {
      case HaidPauseTarget():
        return l10n.notifActionOpenHaidPause;
      case KhatamPlanTarget():
        return l10n.notifActionViewPlan;
      case QuranVerseTarget():
        return l10n.notifActionReadVerse;
      case WeeklyRecapTarget():
        return l10n.notifActionViewRecap;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final isRead = item.isRead;
    final target = item.target;

    return Padding(
      padding: EdgeInsets.only(
        left: QurafySpacing.space4,
        right: QurafySpacing.space4,
        bottom: isLast ? QurafySpacing.space6 : QurafySpacing.space2,
      ),
      // Kartu permukaan standar: radius 20, border `edgeSoft`, bayangan lembut.
      // `onTap` diteruskan ke dalam supaya riaknya tetap selebar kartu, dan
      // padding isi tetap di sini agar jarak antarbaris tidak ikut berubah.
      child: QfSurfaceCard(
        onTap: onTap,
        child: DecoratedBox(
          // Latar khusus baris belum dibaca. Dibungkus `DecoratedBox` — bukan
          // dioper sebagai `color` kartu — agar riak ketukan dari
          // `QfSurfaceCard` tetap muncul di atas warna latar ini.
          decoration: BoxDecoration(
            color: isRead ? null : colors.accentFaint,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(QurafySpacing.space4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Badge ikon kategori — penanda visual yang tenang, bukan
                // warna penuh pada seluruh kartu.
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    notificationCategoryIcon(item.category),
                    size: 18,
                    color: colors.accent,
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              style: typography.body.copyWith(
                                // Hirarki dari warna, bukan bobot: baris yang
                                // sudah dibaca turun ke `body`, yang belum
                                // dibaca memakai `ink`. Bobotnya hanya bergeser
                                // satu tingkat (w500 → w600), tidak lebih.
                                fontWeight: isRead
                                    ? FontWeight.w500
                                    : FontWeight.w600,
                                color: isRead ? colors.body : colors.ink,
                                fontSize: 14.0,
                                height: 1.35,
                              ),
                              maxLines: isExpanded ? null : 2,
                              overflow: isExpanded
                                  ? TextOverflow.visible
                                  : TextOverflow.ellipsis,
                            ),
                          ),
                          if (!isRead) ...[
                            const SizedBox(width: QurafySpacing.space2),
                            // Titik sejajar judul: digeser 6px dari atas supaya
                            // duduk di tengah baris pertama judul 14px, bukan
                            // menempel di garis atasnya.
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Container(
                                key: const Key('notification-unread-dot'),
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: colors.danger,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: QurafySpacing.space1),
                      Text(
                        item.body,
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 12.5,
                          height: 1.5,
                        ),
                        maxLines: isExpanded ? null : 2,
                        overflow: isExpanded
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                      ),

                      if (isExpanded && target != null) ...[
                        const SizedBox(height: QurafySpacing.space2),
                        _ActionButton(
                          label: _actionLabel(l10n, target),
                          onPressed: onAction,
                        ),
                      ],

                      const SizedBox(height: QurafySpacing.space3),
                      _MetaRow(time: _formatTimeAgo(l10n, item.createdAt)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Keterangan waktu di bawah isi — redup dan kecil, tidak menyaingi judul.
/// Ikon kategori tidak lagi di sini: ia sudah diwakili badge ikon di kiri kartu.
class _MetaRow extends StatelessWidget {
  final String time;

  const _MetaRow({required this.time});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Text(
      time,
      style: typography.caption.copyWith(color: colors.faint, fontSize: 11.5),
    );
  }
}

/// Tombol aksi pada baris yang terbentang.
///
/// Berbentuk teks bergaris tipis dengan ikon panah, bukan tombol bersol latar:
/// satu-satunya elemen bersol di layar ini adalah aksi merusak, dan menawarkan
/// pekerjaan biasa dengan bobot yang sama akan mengaburkan bedanya.
///
/// Teksnya sengaja menempel persis di tepi kiri kolom teks — sejajar dengan
/// judul dan isi di atasnya. Padding di dalamnya lalu ditarik keluar dengan
/// [Transform.translate] alih-alih dihapus: yang perlu hilang hanya jarak
/// **tulisannya**, sedangkan area sentuh selebar [QurafySpacing.space2] di kiri
/// tetap berguna untuk jari. Ini yang membuat tepi kirinya simetris tanpa
/// membuat tombolnya sulit ditekan.
class _ActionButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _ActionButton({required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Tarikan keluar sebesar padding horizontal di bawah, supaya tepi kiri
    // tulisannya jatuh tepat di x = 0 kolom teks.
    return Transform.translate(
      offset: const Offset(-QurafySpacing.space2, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space2,
              vertical: QurafySpacing.space1 + 2,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: typography.label.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.0,
                  ),
                ),
                const SizedBox(width: QurafySpacing.space1),
                Icon(LucideIcons.arrowRight, size: 14, color: colors.accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
