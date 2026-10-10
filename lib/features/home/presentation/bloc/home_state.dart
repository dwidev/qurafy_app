import 'package:equatable/equatable.dart';

import '../../../khatam/domain/entities/khatam_plan.dart';
import '../../../khatam/domain/entities/khatam_progress.dart';
import '../../../khatam/domain/entities/khatam_schedule.dart';
import '../../../khatam_group/domain/entities/khatam_group.dart';

abstract class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

class HomeInitial extends HomeState {
  const HomeInitial();
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeLoaded extends HomeState {
  final KhatamPlan plan;
  final KhatamSchedule? currentSchedule;
  final KhatamProgress? progress;

  /// Grup Khatam Bareng milik pengguna, atau `null` bila belum ikut grup.
  ///
  /// Dibawa di sini (bukan bloc terpisah) supaya kartu grup di dashboard ikut
  /// satu alur data dengan plan: diambil lewat use case yang sama-sama dimiliki
  /// [HomeBloc], dan diperbarui saat [HomeBloc] menerima kabar perubahan grup.
  final KhatamGroup? group;

  const HomeLoaded({
    required this.plan,
    this.currentSchedule,
    this.progress,
    this.group,
  });

  /// Salinan dengan sebagian bidang diganti.
  ///
  /// Dipakai saat hanya grup yang berubah (kabar realtime): plan, jadwal, dan
  /// progres dibiarkan apa adanya sehingga kartu lain tidak ikut berkedip.
  ///
  /// [clearGroup] diperlukan karena [group] `null` tidak bisa membedakan
  /// "jangan ubah" dari "kosongkan". Tanpa ini, keluar grup tidak akan pernah
  /// menghapus kartu grup di dashboard — `null` akan diabaikan dan grup lama
  /// tetap tampil.
  HomeLoaded copyWith({
    KhatamPlan? plan,
    KhatamSchedule? currentSchedule,
    KhatamProgress? progress,
    KhatamGroup? group,
    bool clearGroup = false,
  }) {
    return HomeLoaded(
      plan: plan ?? this.plan,
      currentSchedule: currentSchedule ?? this.currentSchedule,
      progress: progress ?? this.progress,
      group: clearGroup ? null : (group ?? this.group),
    );
  }

  @override
  List<Object?> get props => [plan, currentSchedule, progress, group];
}

class HomeEmpty extends HomeState {
  const HomeEmpty();
}

class HomeError extends HomeState {
  final String message;

  const HomeError(this.message);

  @override
  List<Object?> get props => [message];
}
