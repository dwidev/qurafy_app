/// Gerbang dedupe peristiwa entitlement dalam satu sesi.
///
/// Server bisa mengirim ulang peristiwa yang sama (mis. grace) saat koneksi
/// buruk. Kuncinya `reason` + `eventId` supaya peristiwa berbeda tidak saling
/// menelan.
class EntitlementEventGate {
  static const Duration window = Duration(seconds: 5);

  final Map<String, DateTime> _seen = {};

  bool shouldHandle({
    required String? reason,
    required String? eventId,
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();
    _seen.removeWhere((_, seenAt) => at.difference(seenAt) >= window);

    final key = '${reason ?? ''}:${eventId ?? ''}';
    if (_seen.containsKey(key)) return false;
    _seen[key] = at;
    return true;
  }
}
