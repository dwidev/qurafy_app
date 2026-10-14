/// Body `POST /api/v1/reminders/:id/opened` (`docs/api-contract.md` §4.6).
///
/// `openedAt` tidak pernah dikirim: server menolak stempel waktu yang lebih
/// awal dari `sent_at`, dan jam perangkat yang meleset beberapa menit sudah
/// cukup untuk membuat pencatatannya gagal tanpa error.
class RecordOpenedRequestModel {
  final String source;

  const RecordOpenedRequestModel({this.source = 'push_tap'});

  Map<String, dynamic> toJson() {
    return {'source': source};
  }
}
