/// Susunan kartu untuk **hasil tilawah** — tidak memakai tata letak kartu ayat.
///
/// Kartu ayat berpusat pada teks; kartu tilawah berpusat pada angka capaian.
/// Alat (warna, latar, rasio, elemen, font) tetap sama untuk keduanya.
enum ShareCardSessionStyle {
  ringkas('Ringkas'),
  sorot('Sorot'),
  lajur('Lajur'),
  pita('Pita'),
  lapis('Lapis'),
  tengah('Tengah'),
  malam('Malam'),
  ornamen('Ornamen'),
  meterai('Meterai'),
  hilal('Hilal'),
  sinar('Sinar'),
  sahifah('Sahifah');

  final String label;

  const ShareCardSessionStyle(this.label);
}
