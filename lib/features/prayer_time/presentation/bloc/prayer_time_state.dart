import 'package:equatable/equatable.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/prayer_schedule.dart';

abstract class PrayerTimeState extends Equatable {
  const PrayerTimeState();

  @override
  List<Object?> get props => [];
}

class PrayerTimeInitial extends PrayerTimeState {
  const PrayerTimeInitial();
}

class PrayerTimeLoading extends PrayerTimeState {
  const PrayerTimeLoading();
}

class PrayerTimeLoaded extends PrayerTimeState {
  final PrayerSchedule schedule;
  final PrayerType? previewPrayer;
  final DateTime lastUpdated;
  final String? gender;

  const PrayerTimeLoaded({
    required this.schedule,
    this.previewPrayer,
    required this.lastUpdated,
    this.gender,
  });

  PrayerType get activePrayer =>
      previewPrayer ?? schedule.getActivePrayerPeriod(lastUpdated);

  String? get previewInfo {
    if (previewPrayer != null) {
      final name = PrayerSchedule.getPrayerName(previewPrayer!);
      final remaining = schedule.getRemainingFormattedUntil(
        previewPrayer!,
        lastUpdated,
      );
      return '$remaining lagi menuju $name';
    }
    return '${schedule.countdownFormatted} lagi menuju ${schedule.nextPrayerName}';
  }

  /// Mengembalikan teks hitung mundur sholat berikutnya sesuai bahasa aktif.
  String? localizedPreviewInfo(AppLocalizations l10n) {
    if (previewPrayer != null) {
      final name = _localizedPrayerType(
        l10n,
        previewPrayer!,
        schedule.getTimeFor(previewPrayer!),
        gender,
      );
      final remaining = schedule.getRemainingFormattedUntil(
        previewPrayer!,
        lastUpdated,
      );
      return l10n.prayerCountdownTo(remaining, name);
    }
    final nextName = _localizedNextPrayerName(
      l10n,
      schedule.nextPrayerName,
      schedule.nextPrayerTime,
      gender,
    );
    return l10n.prayerCountdownTo(schedule.countdownFormatted, nextName);
  }

  String _localizedPrayerType(
    AppLocalizations l10n,
    PrayerType type,
    DateTime date,
    String? gender,
  ) {
    if (PrayerSchedule.isJumuah(type, date, gender)) {
      return l10n.prayerJumuah;
    }
    return switch (type) {
      PrayerType.subuh => l10n.prayerFajr,
      PrayerType.terbit => l10n.prayerSunrise,
      PrayerType.dzuhur => l10n.prayerDhuhr,
      PrayerType.ashar => l10n.prayerAsr,
      PrayerType.maghrib => l10n.prayerMaghrib,
      PrayerType.isya => l10n.prayerIsha,
    };
  }

  static String _localizedNextPrayerName(
    AppLocalizations l10n,
    String raw,
    DateTime nextTime,
    String? gender,
  ) {
    if (raw == 'Dzuhur' &&
        PrayerSchedule.isJumuah(PrayerType.dzuhur, nextTime, gender)) {
      return l10n.prayerJumuah;
    }
    return switch (raw) {
      'Subuh' => l10n.prayerFajr,
      'Terbit' => l10n.prayerSunrise,
      'Dzuhur' => l10n.prayerDhuhr,
      'Ashar' => l10n.prayerAsr,
      'Maghrib' => l10n.prayerMaghrib,
      'Isya' => l10n.prayerIsha,
      _ => raw,
    };
  }

  PrayerTimeLoaded copyWith({
    PrayerSchedule? schedule,
    PrayerType? Function()? previewPrayer,
    DateTime? lastUpdated,
    String? gender,
  }) {
    return PrayerTimeLoaded(
      schedule: schedule ?? this.schedule,
      previewPrayer: previewPrayer != null
          ? previewPrayer()
          : this.previewPrayer,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      gender: gender ?? this.gender,
    );
  }

  @override
  List<Object?> get props => [schedule, previewPrayer, lastUpdated, gender];
}

class PrayerTimeError extends PrayerTimeState {
  final String message;
  final String? code;

  const PrayerTimeError(this.message, {this.code});

  @override
  List<Object?> get props => [message, code];
}
