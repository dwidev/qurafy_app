import 'package:equatable/equatable.dart';

/// Pengguna yang bisa dicari/diundang ke grup (`docs/api-contract.md` §3.20.13).
///
/// Hasil pencarian **tanpa** progres/consent — consent diatur anggota sendiri
/// saat bergabung, bukan saat diundang.
class GroupUser extends Equatable {
  final String id;
  final String name;

  /// URL foto profil kandidat, atau `null` bila belum punya foto
  /// (`docs/api-contract.md` §3.20.13). `null` bukan kesalahan — UI
  /// menampilkan avatar inisial.
  final String? image;

  const GroupUser({required this.id, required this.name, this.image});

  @override
  List<Object?> get props => [id, name, image];
}
