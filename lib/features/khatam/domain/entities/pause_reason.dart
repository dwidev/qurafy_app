/// Alasan menjeda (`docs/api-contract.md` §3.13).
///
/// `code` adalah nilai yang dikirim ke server; `label` yang ditampilkan. Nifas
/// diterima server tetapi belum punya chip sendiri, jadi ia tetap ada di sini
/// agar rencana lama yang memakainya tetap terbaca.
enum PauseReason {
  sick('sick', 'Sedang sakit'),
  travel('travel', 'Safar & perjalanan'),
  work('work', 'Pekerjaan padat'),
  menstruation('menstruation', 'Haid'),
  family('family', 'Urusan keluarga'),
  rest('rest', 'Butuh istirahat'),
  other('other', 'Lainnya'),
  postpartum('postpartum', 'Nifas');

  final String code;
  final String label;

  const PauseReason(this.code, this.label);

  /// `null` untuk kode yang tidak dikenal — nilai asing tidak boleh menjatuhkan
  /// seluruh payload, dan jeda tanpa alasan memang sah.
  static PauseReason? fromCode(String? code) {
    if (code == null || code.isEmpty) return null;

    for (final reason in values) {
      if (reason.code == code) return reason;
    }
    return null;
  }
}
