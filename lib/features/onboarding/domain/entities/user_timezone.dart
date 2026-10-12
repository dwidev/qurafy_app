import 'package:equatable/equatable.dart';

/// Zona waktu pengguna yang disimpan di level user (`docs/api-contract.md` §6.3).
class UserTimezone extends Equatable {
  final String userId;
  final String timezone;

  const UserTimezone({required this.userId, required this.timezone});

  @override
  List<Object?> get props => [userId, timezone];
}
