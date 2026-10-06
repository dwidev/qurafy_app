import 'package:equatable/equatable.dart';

import '../../../domain/entities/khatam_group.dart';

/// Keadaan tab "Bareng": satu grup milik pengguna, atau belum punya sama sekali.
///
/// Satu orang hanya mengikuti satu grup, jadi tidak ada daftar — layar hanya
/// perlu tahu apakah sudah ada grup, sedang memuat, atau gagal memuat.
enum MyGroupStatus { loading, empty, loaded, error }

class MyGroupState extends Equatable {
  final MyGroupStatus status;
  final KhatamGroup? group;
  final String? errorMessage;

  const MyGroupState({
    this.status = MyGroupStatus.loading,
    this.group,
    this.errorMessage,
  });

  bool get hasGroup => status == MyGroupStatus.loaded && group != null;

  MyGroupState copyWith({
    MyGroupStatus? status,
    KhatamGroup? group,
    String? errorMessage,
  }) {
    return MyGroupState(
      status: status ?? this.status,
      group: group ?? this.group,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, group, errorMessage];
}
