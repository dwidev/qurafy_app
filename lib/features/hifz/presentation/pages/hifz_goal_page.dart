import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_form_card.dart';
import '../../../../core/widgets/inputs/qf_segmented_tabs.dart';
import '../../../../core/widgets/inputs/qf_surah_inline_picker.dart';
import '../../domain/hifz_schedule.dart';
import '../hifz_demo_data.dart';

/// Layar buat rencana hafalan.
///
/// Form sengaja hanya punya dua isian — surah dan tempo. Sisanya dihitung dan
/// ditampilkan sebagai ringkasan supaya pengguna tahu hasilnya sebelum menekan
/// tombol mulai. Tata visual flat & netral, memakai [QfFormCard] dan pemilih
/// surah inline yang sama dengan form lain.
///
/// shortcut: rencana yang dibuat belum disimpan; tombol mulai langsung membuka
/// dashboard dengan data dummy.
class HifzGoalPage extends StatefulWidget {
  const HifzGoalPage({super.key});

  @override
  State<HifzGoalPage> createState() => _HifzGoalPageState();
}

class _HifzGoalPageState extends State<HifzGoalPage> {
  int _selectedSurah = hifzDemoSurahNumber;
  int _targetDays = hifzDemoTargetDays;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final surah = quranSurahs[_selectedSurah - 1];
    final schedule = buildHifzSchedule(
      totalVerses: surah.totalVerses,
      targetDays: _targetDays,
    );
    final previewDays = schedule.days.take(3).toList(growable: false);

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Rencana hafalan',
          style: typo.heading.copyWith(
            fontWeight: FontWeight.w500,
            color: colors.ink,
            fontSize: 18.0,
            letterSpacing: -0.2,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space5,
          QurafySpacing.space2,
          QurafySpacing.space5,
          QurafySpacing.space8,
        ),
        children: [
          // Judul + satu kalimat pengantar. Tanpa blok hero: form yang tenang.
          Text(
            'Hafal dengan ritme sendiri',
            style: typo.heading.copyWith(
              color: colors.ink,
              fontSize: 22.0,
              fontWeight: FontWeight.w600,
              height: 1.25,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            'Pilih surah dan tempo. Qurafy membagi ayatnya per hari dan '
            'menjadwalkan muraja\'ah.',
            style: typo.body.copyWith(
              color: colors.muted,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
          const SizedBox(height: QurafySpacing.space5),

          // ── Kartu 1: Target hafalan ──────────────────────────────────
          QfFormCard(
            title: 'Target hafalan',
            children: [
              const _FieldLabel('Surah'),
              const SizedBox(height: QurafySpacing.space2),
              QfSurahInlinePicker(
                selected: surah,
                onSelected: (s) => setState(() => _selectedSurah = s.number),
              ),

              const QfCardDivider(),

              const _FieldLabel('Tempo'),
              const SizedBox(height: QurafySpacing.space2),
              QfSegmentedTabs(
                labels: [for (final days in hifzDurationOptions) '$days hari'],
                selectedIndex: hifzDurationOptions.indexOf(_targetDays),
                onChanged: (index) =>
                    setState(() => _targetDays = hifzDurationOptions[index]),
              ),
              const SizedBox(height: QurafySpacing.space2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1.0),
                    child: Icon(
                      LucideIcons.info,
                      size: 13.0,
                      color: colors.faint,
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  Expanded(
                    child: Text(
                      'Semakin cepat, semakin banyak ayat yang dihafal tiap '
                      'hari.',
                      style: typo.caption.copyWith(
                        color: colors.muted,
                        fontSize: 12.0,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: QurafySpacing.space4),

          // ── Kartu 2: Rencana otomatis ────────────────────────────────
          QfFormCard(
            title: 'Rencana otomatis',
            children: [
              Text(
                '${schedule.ayatPerDay} ayat per hari',
                style: typo.heading.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 20.0,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                'Selesai dalam ${schedule.totalDays} hari. '
                'Muraja\'ah ayat sebelumnya di awal tiap sesi.',
                style: typo.body.copyWith(
                  color: colors.muted,
                  fontSize: 13.0,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: QurafySpacing.space3),
              for (final day in previewDays) _DayPreviewRow(day: day),
              if (schedule.totalDays > previewDays.length) ...[
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  'Sampai ayat ${surah.totalVerses} pada hari '
                  '${schedule.totalDays}.',
                  style: typo.caption.copyWith(
                    color: colors.faint,
                    fontSize: 12.0,
                  ),
                ),
              ],
              if (schedule.totalDays < _targetDays) ...[
                const SizedBox(height: QurafySpacing.space4),
                Text(
                  'Surah ini lebih pendek dari tempo yang dipilih, jadi '
                  'rencana selesai lebih awal tanpa hari kosong.',
                  style: typo.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: QurafySpacing.space6),
          QfButton(
            onPressed: () => context.go(AppRouter.hifzPlanPath),
            variant: QfButtonVariant.dark,
            size: QfButtonSize.lg,
            label: 'Mulai rencana',
            expand: true,
          ),
        ],
      ),
    );
  }
}

/// Label kecil di atas satu kelompok kontrol (mis. "Surah").
class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Text(
      text,
      style: typo.caption.copyWith(
        color: colors.muted,
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
      ),
    );
  }
}

class _DayPreviewRow extends StatelessWidget {
  final HifzScheduleDay day;

  const _DayPreviewRow({required this.day});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space2),
      child: Row(
        children: [
          SizedBox(
            width: 48.0,
            child: Text(
              'Hari ${day.day}',
              style: typo.caption.copyWith(color: colors.muted, fontSize: 12.0),
            ),
          ),
          Text(
            'Ayat ${day.startAyah}–${day.endAyah}',
            style: typo.body.copyWith(color: colors.ink, fontSize: 13.0),
          ),
        ],
      ),
    );
  }
}
