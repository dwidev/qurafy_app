import 'package:flutter/material.dart';

import '../../../../../core/extensions/context_extension.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/widgets/chips/qf_pill.dart';

/// Isi panel "Elemen": pilih bagian kartu yang ditampilkan.
///
/// Multi-pilih dan bebas — ayat maupun terjemahan boleh tampil berdua, salah
/// satu, atau tidak keduanya. Default semua terpilih.
class ShareCardElementPicker extends StatelessWidget {
  final bool watermark;
  final bool surahName;

  /// Kartu tilawah tidak punya blok ayat/terjemahan — biarkan `null` agar
  /// pilihannya tidak ditampilkan.
  final bool? arabic;
  final bool? translation;
  final ValueChanged<bool> onWatermarkChanged;
  final ValueChanged<bool> onSurahNameChanged;
  final ValueChanged<bool>? onArabicChanged;
  final ValueChanged<bool>? onTranslationChanged;

  /// Meta rencana — hanya kartu tilawah yang memilikinya.
  final bool? plan;
  final bool? day;
  final bool? streak;
  final ValueChanged<bool>? onPlanChanged;
  final ValueChanged<bool>? onDayChanged;
  final ValueChanged<bool>? onStreakChanged;

  const ShareCardElementPicker({
    super.key,
    required this.watermark,
    required this.surahName,
    this.arabic,
    this.translation,
    required this.onWatermarkChanged,
    required this.onSurahNameChanged,
    this.onArabicChanged,
    this.onTranslationChanged,
    this.plan,
    this.day,
    this.streak,
    this.onPlanChanged,
    this.onDayChanged,
    this.onStreakChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      spacing: QurafySpacing.space2,
      runSpacing: QurafySpacing.space2,
      children: [
        QfPill(
          label: l10n.shareCardElementWatermark,
          isSelected: true,
          onTap: () {},
        ),
        QfPill(
          label: l10n.shareCardElementSurah,
          isSelected: surahName,
          onTap: () => onSurahNameChanged(!surahName),
        ),
        if (arabic != null && onArabicChanged != null)
          QfPill(
            label: l10n.shareCardElementVerse,
            isSelected: arabic!,
            onTap: () => onArabicChanged!(!arabic!),
          ),
        if (translation != null && onTranslationChanged != null)
          QfPill(
            label: l10n.shareCardElementTranslation,
            isSelected: translation!,
            onTap: () => onTranslationChanged!(!translation!),
          ),
        if (plan != null && onPlanChanged != null)
          QfPill(
            label: l10n.shareCardElementPlan,
            isSelected: plan!,
            onTap: () => onPlanChanged!(!plan!),
          ),
        if (day != null && onDayChanged != null)
          QfPill(
            label: l10n.shareCardElementDay,
            isSelected: day!,
            onTap: () => onDayChanged!(!day!),
          ),
        if (streak != null && onStreakChanged != null)
          QfPill(
            label: l10n.shareCardElementStreak,
            isSelected: streak!,
            onTap: () => onStreakChanged!(!streak!),
          ),
      ],
    );
  }
}
