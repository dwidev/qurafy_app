import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/group_changed_event.dart';
import '../repositories/khatam_group_repository.dart';

/// Kabar realtime perubahan grup Khatam Bareng — dibuat, digabung, ditinggalkan,
/// diperbarui, dimulai, dihapus, dipulihkan, atau progres kolektifnya naik.
///
/// Dipakai lintas layar: dashboard Home mendengarkannya agar kartu Khatam
/// Bareng ikut mutakhir begitu ada perubahan di halaman Khatam Group, tanpa
/// memuat provider grup di Home.
///
/// Mengembalikan `Stream` mentah, selaras dengan
/// [WatchGroupSessionCreatedUseCase] dan `Watch*UseCase` khatam pribadi.
@injectable
class WatchGroupChangedUseCase {
  final KhatamGroupRepository _repository;

  const WatchGroupChangedUseCase(this._repository);

  Stream<GroupChangedEvent> call([_ = const NoParams()]) =>
      _repository.onGroupChanged;
}
