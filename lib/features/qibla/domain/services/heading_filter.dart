/// Perataan heading magnetometer yang bergetar. Rata-rata dilakukan pada
/// selisih sudut terpendek, jadi tidak pernah memutar 359° → 0° lewat seluruh
/// lingkaran.
class HeadingFilter {
  HeadingFilter({this.factor = 0.25});

  final double factor;
  double? _value;

  double add(double heading) {
    final normalized = (heading + 360.0) % 360.0;
    final previous = _value;
    if (previous == null) return _value = normalized;

    var delta = normalized - previous;
    if (delta > 180.0) {
      delta -= 360.0;
    } else if (delta < -180.0) {
      delta += 360.0;
    }

    final next = (previous + delta * factor) % 360.0;
    return _value = next < 0.0 ? next + 360.0 : next;
  }

  void reset() => _value = null;
}
