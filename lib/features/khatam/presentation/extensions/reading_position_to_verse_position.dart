import 'package:qurafy_app/features/quran/domain/entities/position.dart';

/// Mengkonversi [Position] (model pembaca individual) ke
/// [Position] (model posisi seragam, dipakai Khatam Bareng & seluruh fitur).
///
/// Keduanya kini tipe yang sama, jadi konversi ini identitas — tidak perlu
/// lookup atau mapping ulang. Dipertahankan agar pemanggil yang masih
/// menyebutkan "konversi" tidak perlu diubah.
Position toVersePosition(Position position) {
  return position;
}
