/// Latar foto opsional di belakang kartu. `asset` null berarti kartu memakai
/// bahannya sendiri (putih / gelap sesuai gaya).
enum ShareCardBackdrop {
  none('Tanpa', null),
  kaaba("Ka'bah", 'assets/images/kaaba.jpg'),
  haram('Makkah', 'assets/images/haram.jpg'),
  madinah('Madinah', 'assets/images/madinah.jpg'),
  payung('Payung', 'assets/images/payung.jpg'),
  masjid('Masjid', 'assets/images/masjid.jpg'),
  desert('Gurun', 'assets/images/desert.jpg'),
  gunung('Gunung', 'assets/images/gunung.jpg'),
  forest('Hutan', 'assets/images/forest.jpg'),
  sea('Laut', 'assets/images/sea.jpg'),
  malam('Malam', 'assets/images/malam.jpg');

  final String label;
  final String? asset;

  const ShareCardBackdrop(this.label, this.asset);
}
