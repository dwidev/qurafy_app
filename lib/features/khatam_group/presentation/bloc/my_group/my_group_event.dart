import 'dart:async';

import 'package:equatable/equatable.dart';

import '../../../domain/entities/khatam_group.dart';

/// Aksi rencana pribadi saat bergabung grup (`docs/api-contract.md` §3.20.8).
enum PersonalPlanAction {
  keep('keep'),
  pause('pause');

  const PersonalPlanAction(this.wireValue);

  final String wireValue;
}

/// Event tab "Bareng" — `MyGroupBloc`.
abstract class MyGroupEvent extends Equatable {
  const MyGroupEvent();

  @override
  List<Object?> get props => [];
}

/// Muat grup milik pengguna.
class LoadMyGroup extends MyGroupEvent {
  const LoadMyGroup();
}

/// Muat ulang grup milik pengguna (pull-to-refresh).
///
/// [completer] dituntaskan tepat saat permintaan jaringan selesai sehingga
/// `RefreshIndicator` tidak menggantung walau state baru identik dengan state
/// sebelumnya (mis. sama-sama kosong).
class RefreshMyGroup extends MyGroupEvent {
  final Completer<void>? completer;

  const RefreshMyGroup({this.completer});
}

/// Buat grup baru.
class CreateGroupEvent extends MyGroupEvent {
  final String name;
  final String targetDate; // YYYY-MM-DD
  final String timezone;
  final List<String> inviteUserIds;

  /// Jadwal mulai (`YYYY-MM-DD`) atau `null` = hari ini (§3.20.2).
  final String? startDate;

  /// `true` = yang diundang langsung jadi anggota aktif (§3.20.2).
  final bool autoJoin;

  /// Titik mulai bacaan dari juz (1–29) atau surah (1–78, maks An-Naba).
  final int? startJuz;
  final int? startSurah;

  const CreateGroupEvent({
    required this.name,
    required this.targetDate,
    required this.timezone,
    this.inviteUserIds = const [],
    this.startDate,
    this.autoJoin = false,
    this.startJuz,
    this.startSurah,
  });

  @override
  List<Object?> get props => [
    name,
    targetDate,
    timezone,
    inviteUserIds,
    startDate,
    autoJoin,
    startJuz,
    startSurah,
  ];
}

/// Isi state dengan grup yang sudah dimiliki pemanggil — mis. hasil
/// `POST /groups` dari layar Buat Grup — tanpa `GET /groups/me`.
class SeedMyGroup extends MyGroupEvent {
  final KhatamGroup group;

  /// Pesan sekali-pakai dari aksi yang menghasilkan grup ini (mis. gabung).
  final String? message;

  const SeedMyGroup(this.group, {this.message});

  @override
  List<Object?> get props => [group, message];
}

/// Gabung grup lewat kode.
class JoinGroupEvent extends MyGroupEvent {
  final String code;
  final PersonalPlanAction personalPlanAction;

  const JoinGroupEvent({
    required this.code,
    this.personalPlanAction = PersonalPlanAction.keep,
  });

  @override
  List<Object?> get props => [code, personalPlanAction];
}

/// Keluar dari grup.
class LeaveGroupEvent extends MyGroupEvent {
  const LeaveGroupEvent();
}

/// Bersihkan pesan sekali-pakai (snackbar).
class ClearMyGroupMessage extends MyGroupEvent {
  const ClearMyGroupMessage();
}
