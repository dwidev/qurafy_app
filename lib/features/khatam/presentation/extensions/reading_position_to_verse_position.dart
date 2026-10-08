import 'package:qurafy_app/features/quran/domain/entities/position.dart';

/// Mengkonversi [ReadingPosition] (model pembaca individual) ke
/// [Position] (model posisi seragam, dipakai Khatam Bareng & seluruh fitur).
///
/// Karena [ReadingPosition] adalah typedef alias [Position], konversi ini
/// sekarang identitas — tidak perlu lookup atau mapping ulang.
Position toVersePosition(Position position) {
  return position;
}
