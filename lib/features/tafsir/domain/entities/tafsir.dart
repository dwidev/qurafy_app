import 'package:equatable/equatable.dart';

/// Satu sumber tafsir untuk sebuah ayat, apa adanya dari API.
///
/// [text] masih membawa markup dari sumbernya (QF mengirim HTML, sumber
/// Indonesia mengirim teks biasa). Perapian markup terjadi di lapisan
/// presentasi lewat `tafsirPlainText`, bukan di sini.
class Tafsir extends Equatable {
  /// Kunci sumber: `qf`, `kemenag`, `mukhtasar`, atau `saadi`.
  final String source;

  /// Nama siap tampil, mis. "Ibn Kathir (Abridged)".
  final String name;

  final String language;
  final String author;

  /// Atribusi wajib yang harus ditampilkan bersama isi tafsir.
  final String attribution;

  /// Ayat yang diminta, format `surah:ayah`.
  final String verseKey;

  /// Rentang ayat yang dijelaskan [text]. Tafsir QF dikelompokkan per rentang,
  /// jadi bisa berbeda dari [verseKey].
  final String? verseKeyFrom;
  final String? verseKeyTo;

  final int? versesCount;
  final String text;

  const Tafsir({
    required this.source,
    required this.name,
    required this.language,
    required this.author,
    required this.attribution,
    required this.verseKey,
    this.verseKeyFrom,
    this.verseKeyTo,
    this.versesCount,
    required this.text,
  });

  @override
  List<Object?> get props => [
    source,
    name,
    language,
    author,
    attribution,
    verseKey,
    verseKeyFrom,
    verseKeyTo,
    versesCount,
    text,
  ];
}
