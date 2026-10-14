import '../../../reminders/domain/entities/reminder_kind.dart';
import '../../../reminders/domain/entities/reminder_kind_state.dart';
import 'reminder_time.dart';

/// Baris keterangan untuk satu jenis pengingat.
///
/// `nextSendAt` boleh kosong meski jenisnya menyala: artinya tidak ada rencana
/// aktif, jadi pengingatnya sedang menunggu. Itu bukan kesalahan, dan tidak
/// ditampilkan sebagai kesalahan.
String reminderNextSendLine(ReminderKindState state) {
  if (!state.isActive) return _kindDescription(state);

  final formatted = ReminderTime.formatNextSendAt(state.nextSendAt);
  if (formatted == null) {
    return 'Tidak ada rencana berjalan. Pengingat akan berjalan lagi saat '
        'kamu memulai rencana baru.';
  }

  return 'Berikutnya: $formatted';
}

String _kindDescription(ReminderKindState state) {
  switch (state.kind) {
    case ReminderKind.daily:
      return 'Setiap hari, kecuali kamu sudah membaca hari itu';
    case ReminderKind.weekend:
      return 'Hari Jumat, menjelang akhir pekan';
    case ReminderKind.behind:
      return 'Saat ada hari lampau yang belum dibaca';
    case ReminderKind.resume:
      return 'Dikirim sekali saat jeda berakhir';
  }
}
