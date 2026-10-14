import 'package:equatable/equatable.dart';

abstract class LocationPermissionState extends Equatable {
  const LocationPermissionState();

  @override
  List<Object?> get props => [];
}

/// Resolusi timezone perangkat sedang berlangsung (sangat singkat).
class LocationPermissionLoading extends LocationPermissionState {
  const LocationPermissionLoading();
}

/// Siap menampilkan halaman. [timezone] adalah zona waktu yang terdeteksi dari
/// perangkat dan akan dipakai bila izin diberikan.
class LocationPermissionReady extends LocationPermissionState {
  final String timezone;
  final bool isProcessing;

  const LocationPermissionReady({
    required this.timezone,
    this.isProcessing = false,
  });

  @override
  List<Object?> get props => [timezone, isProcessing];
}

/// Onboarding selesai — izin sudah diproses.
class LocationPermissionDone extends LocationPermissionState {
  const LocationPermissionDone();
}
