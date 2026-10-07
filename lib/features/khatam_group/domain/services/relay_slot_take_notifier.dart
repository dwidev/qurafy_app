import 'dart:async';

import 'package:injectable/injectable.dart';

/// Kabar "satu porsi baru saja diambil" dalam proses yang sama.
///
/// Dipakai agar layar-layar yang menampilkan porsi **tetap sinkron tanpa
/// memanggil ulang API**. Contoh: pengguna mengambil giliran di Papan giliran,
/// lalu kembali ke Detail — kartu porsi itu harus hilang dari "Bagian terbuka"
/// tanpa `GET /groups/{id}` lagi (hemat anggaran jaringan).
///
/// Sifat:
/// - **Broadcast**: banyak pendengar (Detail, papan lain) boleh berlangganan.
/// - **Ringan**: hanya membawa `groupId` + `slotId`, tanpa payload porsi.
/// - Pendengar menyaring per `groupId` dan membuang porsi itu dari state lokal.
@lazySingleton
class RelaySlotTakeNotifier {
  final StreamController<RelaySlotTakenEvent> _controller =
      StreamController<RelaySlotTakenEvent>.broadcast();

  /// Siaran "porsi diambil". Langganan dengan [listen].
  Stream<RelaySlotTakenEvent> get stream => _controller.stream;

  /// Umumkan bahwa [slotId] pada [groupId] baru saja diambil pemanggil.
  void announceTaken({required String groupId, required String slotId}) {
    if (_controller.isClosed) return;
    _controller.add(RelaySlotTakenEvent(groupId: groupId, slotId: slotId));
  }

  /// Tutup siaran. Hanya dipakai uji.
  Future<void> dispose() => _controller.close();
}

/// Satu peristiwa porsi diambil.
class RelaySlotTakenEvent {
  final String groupId;
  final String slotId;

  const RelaySlotTakenEvent({required this.groupId, required this.slotId});
}
