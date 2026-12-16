/// Status haid aktif yang aman dibaca lintas fitur tanpa bergantung pada
/// lapisan presentasi.
abstract class HaidStatusReader {
  bool get isActive;

  DateTime? get activeStart;
}
