import 'package:equatable/equatable.dart';

/// Pengguna yang bisa dicari/diundang ke grup (`docs/api-contract.md` §3.20.13).
///
/// Hasil pencarian **tanpa** progres/consent — consent diatur anggota sendiri
/// saat bergabung, bukan saat diundang.
class GroupUser extends Equatable {
  final String id;
  final String name;

  const GroupUser({required this.id, required this.name});

  @override
  List<Object?> get props => [id, name];
}
