import 'package:equatable/equatable.dart';

import '../../../domain/repositories/khatam_group_repository.dart';

/// Event layar penyimpanan sesi baca giliran Estafet.
abstract class GroupReadingSessionEvent extends Equatable {
  const GroupReadingSessionEvent();

  @override
  List<Object?> get props => [];
}

/// Simpan sesi baca giliran (POST `§3.20.6`).
class SaveGroupReadingSessionEvent extends GroupReadingSessionEvent {
  final CreateGroupReadingSessionParams params;

  const SaveGroupReadingSessionEvent(this.params);

  @override
  List<Object?> get props => [params];
}
