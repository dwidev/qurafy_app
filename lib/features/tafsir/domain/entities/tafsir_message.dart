/// Satu balon percakapan di ruang tafsir.
///
/// Bentuknya sengaja sesederhana ini: ruang tafsir nanti digerakkan oleh AI,
/// jadi pesan hanya perlu tahu siapa pengirimnya dan apa isinya. Paragraf
/// dipisah baris kosong ganda di dalam [text].
class TafsirMessage {
  final TafsirAuthor author;
  final String text;

  const TafsirMessage({required this.author, required this.text});
}

enum TafsirAuthor { user, tafsir }
