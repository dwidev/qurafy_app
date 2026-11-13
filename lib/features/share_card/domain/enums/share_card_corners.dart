/// Bentuk sudut kartu yang ikut terekspor ke PNG.
///
/// `flat` dipakai saat gambar ditujukan untuk Galeri: tanpa piksel transparan
/// di keempat sudut, yang bisa tampil hitam di sebagian galeri Android.
enum ShareCardCorners {
  rounded('Membulat'),
  flat('Rata penuh');

  final String label;

  const ShareCardCorners(this.label);

  /// Radius kanvas pada ukuran dasar desain (`ShareCardRatio.baseWidth`).
  double get canvasRadius => this == ShareCardCorners.rounded ? 18.0 : 0.0;
}
