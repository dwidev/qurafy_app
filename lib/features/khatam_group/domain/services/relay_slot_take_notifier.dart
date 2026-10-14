import 'dart:async';

import 'package:injectable/injectable.dart';

import '../entities/khatam_relay_slot.dart';

/// Kabar "satu porsi baru saja diambil" dalam proses yang sama.
///
/// Dipakai agar layar-layar yang menampilkan porsi **tetap sinkron tanpa
/// memanggil ulang API**. Contoh: pengguna mengambil giliran di Papan giliran,
/// lalu kembali ke Detail — kartu porsi itu harus hilang dari "Bagian terbuka"
/// (dan langsung tampil di "Giliranku" bila gilirannya jatuh hari ini) tanpa
/// `GET /groups/{id}` lagi (hemat anggaran jaringan).
///
/// Sifat:
/// - **Broadcast**: banyak pendengar (Detail, papan lain) boleh berlangganan.
/// - **Ringan**: membawa `groupId` + `slotId`, plus **opsional** objek porsi
///   hasil `POST .../take` (§3.20.6) bagi pengabarti yang memilikinya.
/// - Pendengar menyaring per `groupId` dan memperbarui state lokalnya.
@lazySingleton
class RelaySlotTakeNotifier {
  final StreamController<RelaySlotTakenEvent> _controller =
      StreamController<RelaySlotTakenEvent>.broadcast();

  /// Siaran "porsi diambil". Langganan dengan [listen].
  Stream<RelaySlotTakenEvent> get stream => _controller.stream;

  /// Umumkan bahwa [slotId] pada [groupId] baru saja diambil pemanggil.
  ///
  /// [slot] = porsi hasil `take` (§3.20.6) bila pengabartinya punya — pendengar
  /// memakainya untuk menaruh porsi di tempat yang benar (mis. "Giliranku")
  /// tanpa `GET` ulang.
  void announceTaken({
    required String groupId,
    required String slotId,
    KhatamRelaySlot? slot,
  }) {
    if (_controller.isClosed) return;
    _controller.add(
      RelaySlotTakenEvent(groupId: groupId, slotId: slotId, slot: slot),
    );
  }

  /// Tutup siaran. Hanya dipakai uji.
  Future<void> dispose() => _controller.close();
}

/// Satu peristiwa porsi diambil.
class RelaySlotTakenEvent {
  final String groupId;
  final String slotId;

  /// Porsi hasil `POST .../take` (§3.20.6), bila pengabartinya memilikinya.
  final KhatamRelaySlot? slot;

  const RelaySlotTakenEvent({
    required this.groupId,
    required this.slotId,
    this.slot,
  });
}
