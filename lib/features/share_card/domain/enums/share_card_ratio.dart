/// Rasio kartu yang bisa dipilih. `baseWidth`/`baseHeight` adalah kanvas
/// desain tempat template disusun; preview tinggal menskalakan kanvas itu,
/// jadi layout tidak dihitung ulang per ukuran layar.
enum ShareCardRatio {
  feed('4:5', 4, 5, 340.0),
  story('9:16', 9, 16, 340.0),
  wide('16:9', 16, 9, 604.0);

  final String label;
  final int ratioWidth;
  final int ratioHeight;
  final double baseWidth;

  const ShareCardRatio(
    this.label,
    this.ratioWidth,
    this.ratioHeight,
    this.baseWidth,
  );

  double get aspectRatio => ratioWidth / ratioHeight;

  double get baseHeight => baseWidth * ratioHeight / ratioWidth;
}
