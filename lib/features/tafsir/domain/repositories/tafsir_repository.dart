import '../entities/tafsir.dart';

abstract class TafsirRepository {
  /// Seluruh sumber tafsir untuk satu ayat (`surah:ayah`).
  Future<List<Tafsir>> getTafsir(String verseKey);
}
