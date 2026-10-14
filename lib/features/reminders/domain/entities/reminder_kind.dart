/// Jenis pengingat yang dikenal server (`docs/api-contract.md` §4.1).
///
/// `resume` bukan pengingat yang bisa dipilih pengguna: ia pemberitahuan
/// keadaan yang dikirim sekali saat jeda rencana berakhir, jadi ia tidak
/// pernah muncul di daftar `kinds` pada response dan tidak pernah dikirim
/// lewat `PATCH`.
enum ReminderKind {
  daily('daily'),
  weekend('weekend'),
  behind('behind'),
  resume('resume');

  const ReminderKind(this.wireValue);

  /// Nilai yang dipakai pada request dan response.
  final String wireValue;

  /// Jenis yang boleh dinyalakan atau dipadamkan pengguna.
  static const List<ReminderKind> selectable = [daily, weekend, behind];

  static ReminderKind? tryParse(String? value) {
    for (final kind in ReminderKind.values) {
      if (kind.wireValue == value) return kind;
    }
    return null;
  }
}

/// Paket langganan pengguna. Menentukan jenis mana yang tersedia dan berapa
/// banyak pengingat yang boleh dikirim per hari.
enum ReminderTier {
  free('free'),
  pro('pro');

  const ReminderTier(this.wireValue);

  final String wireValue;

  static ReminderTier tryParse(String? value) {
    return value == 'pro' ? ReminderTier.pro : ReminderTier.free;
  }
}
