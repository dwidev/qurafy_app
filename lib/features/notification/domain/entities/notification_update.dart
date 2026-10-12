import 'package:equatable/equatable.dart';

import 'notification_category.dart';

/// Perubahan yang diminta pengguna pada `PATCH /notifications/preferences`.
///
/// Semua field opsional: `null` berarti "jangan diubah", sesuai kontrak §5.6.
/// Objek ini satu-satunya bentuk yang boleh dikirim ke server, sehingga "field
/// yang tidak sengaja terkirim" tidak mungkin terjadi.
class NotificationUpdate extends Equatable {
  final bool? hikmahEnabled;
  final bool? pencapaianEnabled;
  final bool? groupEnabled;

  const NotificationUpdate({
    this.hikmahEnabled,
    this.pencapaianEnabled,
    this.groupEnabled,
  });

  /// Aksi "matikan" dari dalam notifikasi mutiara ayat (`BR-NOTIF-10`), dan
  /// sakelar di layar pengaturan. Keduanya jalur yang sama.
  factory NotificationUpdate.forHikmahEnabled(bool enabled) {
    return NotificationUpdate(hikmahEnabled: enabled);
  }

  factory NotificationUpdate.forPencapaianEnabled(bool enabled) {
    return NotificationUpdate(pencapaianEnabled: enabled);
  }

  factory NotificationUpdate.forGroupEnabled(bool enabled) {
    return NotificationUpdate(groupEnabled: enabled);
  }

  /// Aksi "matikan" pada push pemberitahuan sistem. Kategorinya yang menentukan
  /// apa yang dipadamkan, tanpa membaca keadaan lebih dulu.
  static NotificationUpdate? forCategory(
    NotificationCategory category,
    bool enabled,
  ) {
    switch (category) {
      case NotificationCategory.hikmah:
        return NotificationUpdate.forHikmahEnabled(enabled);
      case NotificationCategory.pencapaian:
        return NotificationUpdate.forPencapaianEnabled(enabled);
      case NotificationCategory.kelompok:
        return NotificationUpdate.forGroupEnabled(enabled);
      case NotificationCategory.reminder:
        // Pengingat dipadamkan lewat `POST /reminders/disable`, bukan lewat
        // preferensi pemberitahuan. Menukar jalurnya akan memadamkan hal yang
        // salah tanpa terlihat gagal.
        return null;
      case NotificationCategory.recap:
        // Rekap mingguan hanya dikirim saat ada isinya, jadi tidak ada sakelar
        // yang bisa dipadamkan di sini.
        return null;
    }
  }

  bool get isEmpty =>
      hikmahEnabled == null &&
      pencapaianEnabled == null &&
      groupEnabled == null;

  @override
  List<Object?> get props => [hikmahEnabled, pencapaianEnabled, groupEnabled];
}
