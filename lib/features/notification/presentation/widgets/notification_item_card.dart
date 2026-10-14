import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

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

/// Satu baris pemberitahuan yang dapat dibentangkan.
///
/// ## Kenapa tanpa latar dan tanpa garis
///
/// Yang belum dibaca ditandai oleh **satu** isyarat: titik merah di baris
/// keterangan. Sebelumnya ada empat sekaligus — latar hijau, titik merah, judul
/// tebal, dan ikon yang lebih gelap — untuk satu informasi. Latar yang terpotong
/// per baris juga membuat daftar bergaris-garis seperti zebra yang salah.
///
/// Garis pemisah antar-baris dibuang dengan alasan yang sama: garis abu-abu tipis
/// di atas permukaan berwarna terbaca sebagai kotor, bukan sebagai batas. Jarak
/// vertikal yang lapang sudah cukup memisahkan baris, dan satu elemen lebih
/// sedikit di layar berarti satu hal lebih sedikit yang bersaing dengan isinya.
///
/// ## Susunan
///
/// Judul di kiri, titik merah di kanan sejajar dengannya, isi di bawah judul,
/// lalu satu baris keterangan berisi ikon kategori dan waktu. Titiknya sengaja
/// tidak ikut turun ke baris keterangan: ia penanda "belum dibaca", dan
/// pembacanya sedang melihat judulnya, bukan keterangannya.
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

  const NotificationItemCard({
    super.key,
    required this.item,
    this.onTap,
    this.onAction,
    this.isExpanded = false,
    this.isLast = false,
  });

  /// Selisih waktu dihitung dari `createdAt` server, bukan dari jam perangkat
  /// saat barisnya dibuat — perangkat yang jamnya melenceng tetap menampilkan
  /// selisih yang benar.
  ///
  /// `createdAt` berbentuk UTC, jadi ia dibawa ke waktu lokal lebih dulu.
  /// Tanpa itu, hitungan jamnya meleset sebesar offset zona waktu dan label
  /// seperti "20:00 WIB kemarin" akan muncul untuk pemberitahuan yang baru
  /// saja tiba — sekaligus bertentangan dengan kelompok tanggal di atasnya.
  String _formatTimeAgo(DateTime dt) {
    final local = dt.toLocal();
    final now = DateTime.now();
    final diff = now.difference(local);

    // Selisih jam dipakai hanya di bawah satu hari, dan pergantian hari
    // kalender diperiksa lebih dulu: pukul 23:50 kemarin hanya 20 menit lalu,
    // tetapi menyebutnya "20 mnt" menyembunyikan bahwa harinya sudah berganti.
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(local.year, local.month, local.day);
    final daysAgo = today.difference(day).inDays;

    if (daysAgo <= 0) {
      if (diff.inMinutes < 1) return 'Baru saja';
      if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
      return '${diff.inHours} jam lalu';
    }
    if (daysAgo == 1) return 'Kemarin';
    if (daysAgo < 7) return '$daysAgo hari lalu';
    return '${local.day}/${local.month}/${local.year}';
  }

  /// Label tombol aksi untuk sebuah tujuan.
  ///
  /// Kata kerjanya menyebut apa yang akan terjadi, bukan "Selengkapnya" yang
  /// tidak menjanjikan apa-apa: pengguna tahu ke mana ia akan dibawa sebelum
  /// menekan.
  String _actionLabel(NotificationTarget target) {
    switch (target) {
      case KhatamPlanTarget():
        return 'Lihat Rencana';
      case QuranVerseTarget():
        return 'Baca Ayat';
      case WeeklyRecapTarget():
        return 'Lihat Rekap';
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isRead = item.isRead;
    final target = item.target;

    return InkWell(
      onTap: onTap,
      child: Padding(
        // Jarak antar-baris. Ini satu angka saja, tidak ditambah padding
        // vertikal di dalam baris: menjumlahkan keduanya adalah yang dulu
        // membuat jaraknya membengkak jadi 40px padahal angkanya tidak diubah
        // siapa pun. Padding bawah di sini adalah **seluruh** jarak yang
        // memisahkan satu pemberitahuan dari berikutnya, dan padding atas di
        // [Padding] di bawah adalah seluruh napas antara tepi atas baris dan
        // judulnya — keduanya tidak saling menambah.
        //
        // Baris terakhir sebuah kelompok diberi jarak lebih besar: itu
        // satu-satunya penanda struktur yang tersisa setelah garis pemisah
        // dibuang, selain judul kelompoknya sendiri.
        padding: EdgeInsets.only(
          bottom: isLast ? QurafySpacing.space6 : QurafySpacing.space3,
        ),
        child: DecoratedBox(
          // Latar hijau tipis menandai baris yang belum dibaca
          // ([QurafyColors.accentFaint], 6% accent). Warnanya sengaja pucat
          // supaya bekerja sebagai isyarat yang terasa, bukan sorotan yang
          // berteriak: daftar ini bisa punya banyak baris belum dibaca sekaligus,
          // dan sederet latar hijau pekat akan melelahkan mata.
          //
          // Latarnya utuh selebar baris, bukan mengikuti tinggi teks: itulah yang
          // membuat batas antara satu pemberitahuan dan berikutnya terbaca tanpa
          // perlu garis pemisah.
          decoration: BoxDecoration(
            color: isRead ? null : colors.accentFaint,
            borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
          ),
          child: Padding(
            // Napas di dalam baris: atas dan bawah, ditambah tepi kiri-kanan.
            // Tanpa bagian vertikalnya judul akan menempel ke baris sebelumnya,
            // dan baris terakhir menempel ke baris berikutnya.
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: QurafySpacing.space3,
            ),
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
                          fontWeight: isRead
                              ? FontWeight.w400
                              : FontWeight.w600,
                          color: isRead ? colors.body : colors.ink,
                          fontSize: 14.5,
                          height: 1.35,
                        ),
                        maxLines: isExpanded ? null : 2,
                        overflow: isExpanded
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                      ),
                    ),

                    // Titik belum dibaca menempel di tepi kanan, sejajar judulnya.
                    // Judul yang terpotong karena berebut ruang tidak jadi masalah:
                    // yang dibutuhkan dari baris ini hanya "belum dibaca", bukan
                    // seluruh kalimatnya, dan kalimatnya bisa dibentangkan.
                    //
                    // Titiknya berhenti di situ — penanda, bukan lencana angka,
                    // karena menghitung "berapa yang terlewat" dilarang
                    // `BR-NOTIF-3`.
                    if (!isRead) ...[
                      const SizedBox(width: QurafySpacing.space3),
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Container(
                          width: 7,
                          height: 7,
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
                    fontSize: 13.0,
                    height: 1.5,
                  ),
                  // Terbentang berarti seluruh kalimat pemberitahuan terlihat;
                  // itulah gunanya membentangkan.
                  maxLines: isExpanded ? null : 2,
                  overflow: isExpanded
                      ? TextOverflow.visible
                      : TextOverflow.ellipsis,
                ),

                // Aksi hanya muncul setelah dibentangkan, dan hanya bila ada tujuan.
                // Urutannya di bawah isi: pengguna membaca dulu, baru ditawari
                // pekerjaan.
                //
                // Jarak atasnya lebih kecil daripada [QurafySpacing.space3] karena
                // tombolnya sudah membawa padding vertikalnya sendiri; memakai space3
                // penuh akan menghasilkan celah dua kali lipat dan memutus tombolnya
                // dari isi yang dijelaskannya.
                if (isExpanded && target != null) ...[
                  const SizedBox(height: QurafySpacing.space2),
                  _ActionButton(
                    label: _actionLabel(target),
                    onPressed: onAction,
                  ),
                ],

                // Baris keterangan dipisahkan lebih tegas daripada judul dan isi:
                // ia bukan lanjutan kalimatnya, melainkan keterangan tentang
                // kalimat itu, dan jarak yang lebih besar membuat batas itu terasa
                // tanpa perlu garis atau warna.
                const SizedBox(height: QurafySpacing.space3),
                _MetaRow(
                  icon: notificationCategoryIcon(item.category),
                  time: _formatTimeAgo(item.createdAt),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Baris keterangan di bawah isi: ikon kategori dan waktu.
///
/// Keduanya kecil dan berwarna redup dengan sengaja — ini keterangan tentang
/// pemberitahuan, bukan isinya, dan tidak boleh menyaingi judul. Titik belum
/// dibaca tidak di sini: ia menempel di tepi kanan, sejajar judulnya.
class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String time;

  const _MetaRow({required this.icon, required this.time});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        // Ikonnya sedikit lebih gelap daripada waktunya: ia yang membawa
        // kategori, sedangkan waktu cuma keterangan tambahan. Di warna `faint`
        // yang sama dengan waktunya, ikonnya tenggelam sampai tak terbaca.
        Icon(icon, size: 13, color: colors.muted),
        const SizedBox(width: QurafySpacing.space2),
        Text(
          time,
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 11.5,
          ),
        ),
      ],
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
