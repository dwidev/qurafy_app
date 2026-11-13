/// Palet gradasi untuk gaya kartu "Gradien".
///
/// Semua warna tetap dari palet Qurafy (hijau–hitam); yang berubah hanya
/// pasangan dan arahnya, jadi kartu tidak keluar dari design system.
enum ShareCardGradient {
  zamrud('Zamrud'),
  malam('Malam'),
  daun('Daun'),
  hijau('Hijau'),
  arang('Arang'),
  mawar('Mawar'),
  senja('Senja'),
  lavender('Lavender'),
  krem('Krem'),
  samudra('Samudra'),
  toska('Toska'),
  indigo('Indigo'),
  anggur('Anggur'),
  zaitun('Zaitun'),
  madu('Madu'),
  kapas('Kapas');

  final String label;

  const ShareCardGradient(this.label);
}
