/// Kategori pemberitahuan yang dikenal server (`docs/api-contract.md` §5.1).
///
/// Nilai wire-nya sengaja dipakai apa adanya, termasuk `pencapaian` dan
/// `hikmah` yang bukan bahasa Inggris. Server yang menentukan kosakata ini,
/// dan menamainya ulang di aplikasi akan membuat dua bahasa untuk satu hal.
///
/// Kelimanya harus lengkap di sini. Server menghitung `total` di
/// `/unread-count` dari seluruh kategori, jadi satu kategori yang tidak dikenal
/// aplikasi akan dihitung server tetapi tidak pernah muncul di daftar — dan
/// notifikasi yang tak terlihat tidak mungkin ditandai terbaca. Gejalanya:
/// pengguna menandai semua terbaca, tetapi lencana tetap menyisakan angka.
///
/// Tidak ada kategori waktu sholat: server tidak pernah mengirimnya, dan
/// menampilkannya berarti menjanjikan pemberitahuan yang tidak pernah datang
/// (`BR-NOTIF-1`).
enum NotificationCategory {
  reminder('reminder'),
  pencapaian('pencapaian'),
  hikmah('hikmah'),
  recap('recap'),
  kelompok('kelompok');

  const NotificationCategory(this.wireValue);

  /// Nilai yang dipakai pada query `category` dan pada payload push.
  final String wireValue;

  /// Kategori yang bisa dipilih pengguna lewat chip penyaring.
  ///
  /// Sengaja bukan seluruh [values]: `recap` dan `kelompok` tampil di daftar —
  /// sehingga terlihat dan bisa ditandai terbaca — tetapi tidak diangkat
  /// menjadi penyaring tersendiri. Menambah chip berarti menambah kolom yang
  /// harus dijaga isinya, dan dua kategori ini jarang datang sehingga chip-nya
  /// akan sering kosong.
  static const List<NotificationCategory> filterable = [
    reminder,
    pencapaian,
    hikmah,
  ];

  /// Mengembalikan null untuk kategori yang tidak dikenal, supaya kategori
  /// baru dari server tidak membuat seluruh daftar gagal dibaca.
  static NotificationCategory? tryParse(String? value) {
    for (final category in NotificationCategory.values) {
      if (category.wireValue == value) return category;
    }
    return null;
  }
}
