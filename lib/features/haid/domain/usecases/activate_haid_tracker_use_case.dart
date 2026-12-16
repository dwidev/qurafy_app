import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/failures.dart';
import '../../../settings/domain/usecases/get_settings_use_case.dart';
import '../../../settings/domain/usecases/update_settings_use_case.dart';
import '../../../../core/usecase/usecase.dart';
import 'create_haid_period_use_case.dart';

class ActivateHaidTrackerParams extends Equatable {
  final int periodDays;
  final int cycleDays;
  final DateTime? lastStart;

  const ActivateHaidTrackerParams({
    required this.periodDays,
    required this.cycleDays,
    this.lastStart,
  });

  @override
  List<Object?> get props => [periodDays, cycleDays, lastStart];
}

/// Mengaktifkan tracker haid di server lalu mencatat periode awal bila tanggal
/// mulai haid terakhir dipilih.
///
/// [ActivateHaidTrackerParams.cycleDays] ikut dibawa dari form setup, tetapi
/// server menghitung panjang siklus dari minimal dua siklus selesai sehingga
/// nilainya tidak dikirim terpisah.
@injectable
class ActivateHaidTrackerUseCase {
  final GetSettingsUseCase _getSettings;
  final UpdateSettingsUseCase _updateSettings;
  final CreateHaidPeriodUseCase _createPeriod;

  const ActivateHaidTrackerUseCase(
    this._getSettings,
    this._updateSettings,
    this._createPeriod,
  );

  Future<Either<Failure, bool>> call(ActivateHaidTrackerParams params) async {
    final settingsResult = await _getSettings(const NoParams());
    return settingsResult.fold<Future<Either<Failure, bool>>>(
      (failure) async => Left(failure),
      (current) async {
        final updateResult = await _updateSettings(
          current.copyWith(
            haidEnabled: true,
            periodLengthDays: params.periodDays.clamp(3, 10),
          ),
        );
        return updateResult.fold<Future<Either<Failure, bool>>>(
          (failure) async => Left(failure),
          (_) async {
            final lastStart = params.lastStart;
            if (lastStart == null) return const Right(true);

            final today = _dateOnly(DateTime.now());
            final rawStart = _dateOnly(lastStart);
            final start = rawStart.isAfter(today) ? today : rawStart;
            final candidate = start.add(
              Duration(days: params.periodDays.clamp(3, 10) - 1),
            );
            final end = candidate.isAfter(today) ? today : candidate;
            final periodResult = await _createPeriod(
              CreateHaidPeriodParams(startedOn: start, endedOn: end),
            );
            return periodResult.fold(
              (failure) => Left(failure),
              (_) => const Right(true),
            );
          },
        );
      },
    );
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
