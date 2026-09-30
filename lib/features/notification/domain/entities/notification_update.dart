import 'package:equatable/equatable.dart';

import 'notification_category.dart';

/// Perubahan yang diminta pengguna pada `PATCH /notifications/preferences`.
///
/// Semua field opsional: `null` berarti "jangan diubah", sesuai kontrak §5.6.
/// Objek ini satu-satunya bentuk yang boleh dikirim ke server, sehingga "field
/// yang tidak sengaja terkirim" tidak mungkin terjadi.
///
/// [validationError] hanya menjaga aturan yang bisa diperiksa tanpa server:
/// rentang jam 0–23. Bentrok jam kirim dengan jam tenang tetap milik server,
/// dan pesan penolakannya ditampilkan apa adanya dari response.
class NotificationUpdate extends Equatable {
  final bool? hikmahEnabled;
  final int? hikmahSendHour;
  final bool? pencapaianEnabled;

  const NotificationUpdate({
    this.hikmahEnabled,
    this.hikmahSendHour,
    this.pencapaianEnabled,
  });

  /// Aksi "matikan" dari dalam notifikasi mutiara ayat (`BR-NOTIF-10`), dan
  /// sakelar di layar pengaturan. Keduanya jalur yang sama.
  factory NotificationUpdate.forHikmahEnabled(bool enabled) {
    return NotificationUpdate(hikmahEnabled: enabled);
  }

  factory NotificationUpdate.forHikmahSendHour(int hour) {
    return NotificationUpdate(hikmahSendHour: hour);
  }

  factory NotificationUpdate.forPencapaianEnabled(bool enabled) {
    return NotificationUpdate(pencapaianEnabled: enabled);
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
      case NotificationCategory.reminder:
        // Pengingat dipadamkan lewat `POST /reminders/disable`, bukan lewat
        // preferensi pemberitahuan. Menukar jalurnya akan memadamkan hal yang
        // salah tanpa terlihat gagal.
        return null;
    }
  }

  bool get isEmpty =>
      hikmahEnabled == null &&
      hikmahSendHour == null &&
      pencapaianEnabled == null;

  String? get validationError {
    final hour = hikmahSendHour;
    if (hour != null && (hour < 0 || hour > 23)) {
      return 'Jam kirim harus antara 0 dan 23.';
    }
    return null;
  }

  @override
  List<Object?> get props => [hikmahEnabled, hikmahSendHour, pencapaianEnabled];
}
