import 'package:equatable/equatable.dart';

import '../../../domain/entities/khatam_group.dart';

/// Base state tab "Bareng".
abstract class MyGroupState extends Equatable {
  const MyGroupState();

  @override
  List<Object?> get props => [];
}

/// Sedang memuat (kerangka memuat).
class MyGroupLoading extends MyGroupState {
  const MyGroupLoading();
}

/// Pengguna belum punya grup — layar pembuka.
class MyGroupEmpty extends MyGroupState {
  const MyGroupEmpty();
}

/// Grup milik pengguna sudah termuat.
class MyGroupLoaded extends MyGroupState {
  final KhatamGroup group;

  /// Pesan sekali-pakai (mis. "Pembagian porsi diperbarui.").
  final String? message;

  /// Apakah ada aksi yang sedang berjalan (create/join/leave).
  final bool isSubmitting;

  const MyGroupLoaded({
    required this.group,
    this.message,
    this.isSubmitting = false,
  });

  MyGroupLoaded copyWith({
    KhatamGroup? group,
    String? message,
    bool clearMessage = false,
    bool? isSubmitting,
  }) {
    return MyGroupLoaded(
      group: group ?? this.group,
      message: clearMessage ? null : (message ?? this.message),
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }

  @override
  List<Object?> get props => [group, message, isSubmitting];
}

/// Pemuatan/aksi gagal.
class MyGroupFailure extends MyGroupState {
  final String message;

  /// Kode error register §3.20.17, untuk pemetaan copy di UI.
  final String? code;

  /// Grup yang sudah tampil sebelumnya dipertahankan agar layar tidak kosong.
  final KhatamGroup? group;

  const MyGroupFailure({required this.message, this.code, this.group});

  @override
  List<Object?> get props => [message, code, group];
}
