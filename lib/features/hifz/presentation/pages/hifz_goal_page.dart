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
/// Form sengaja hanya punya dua isian: surah dan tempo. Sisanya dihitung dan
/// ditampilkan sebagai ringkasan supaya pengguna tahu porsi harian serta alur
/// beberapa hari pertamanya sebelum menekan tombol mulai. Tata visual flat &
/// netral, memakai [QfFormCard] dan pemilih surah inline yang sama dengan form
/// lain.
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

  /// Muraja'ah sebelum ayat baru. Menyala secara bawaan karena pengulangan
  /// adalah inti metode hafalan; mematikannya mempersingkat tiap sesi.
  bool _murajaah = true;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final surah = quranSurahs[_selectedSurah - 1];
    final schedule = buildHifzSchedule(
      totalVerses: surah.totalVerses,
      targetDays: _targetDays,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
          onPressed: () => context.pop(),
        ),
        title: Text(
          context.l10n.hifzGoalTitle,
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
          Text(
            context.l10n.hifzGoalHeading,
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
            context.l10n.hifzGoalIntro,
            style: typo.body.copyWith(
              color: colors.muted,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
          const SizedBox(height: QurafySpacing.space5),

          QfFormCard(
            title: context.l10n.hifzGoalTarget,
            children: [
              _FieldLabel(context.l10n.hifzGoalSurah),
              const SizedBox(height: QurafySpacing.space2),
              QfSurahInlinePicker(
                selected: surah,
                onSelected: (s) => setState(() => _selectedSurah = s.number),
              ),

              const QfCardDivider(),

              _FieldLabel(context.l10n.hifzGoalPace),
              const SizedBox(height: QurafySpacing.space2),
              QfSegmentedTabs(
                labels: [
                  for (final days in hifzDurationOptions)
                    context.l10n.hifzDaysCount(days),
                ],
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
                      context.l10n.hifzGoalPaceHint,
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

          _PlanSummaryCard(
            surah: surah,
            schedule: schedule,
            requestedDays: _targetDays,
            murajaah: _murajaah,
            onMurajaahChanged: (value) => setState(() => _murajaah = value),
          ),

          const SizedBox(height: QurafySpacing.space6),
          QfButton(
            onPressed: () => context.go(AppRouter.hifzPlanPath),
            variant: QfButtonVariant.dark,
            size: QfButtonSize.lg,
            label: context.l10n.hifzStartPlan,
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

/// Kartu ringkasan hasil pembagian jadwal: identitas surah, baris porsi &
/// durasi, serta alur beberapa hari pertama dalam bentuk mini-timeline.
class _PlanSummaryCard extends StatelessWidget {
  final SurahModel surah;
  final HifzSchedule schedule;
  final int requestedDays;
  final bool murajaah;
  final ValueChanged<bool> onMurajaahChanged;

  const _PlanSummaryCard({
    required this.surah,
    required this.schedule,
    required this.requestedDays,
    required this.murajaah,
    required this.onMurajaahChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final startPage = getSurahStartPage(surah.number);

    final days = schedule.days;
    final headDays = days.take(3).toList(growable: false);
    final hasGap = days.length > 4;
    final tailDay = days.length > 3 ? days.last : null;

    return QfFormCard(
      title: context.l10n.hifzGoalSummary,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    surah.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typo.heading.copyWith(
                      color: colors.ink,
                      fontSize: 17.0,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    context.l10n.hifzSurahMeta(surah.totalVerses, startPage),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typo.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
            Text(
              surah.arabicName,
              textDirection: TextDirection.rtl,
              style: typo.arabic.copyWith(
                color: colors.ink,
                fontSize: 22.0,
                height: 1.15,
              ),
            ),
          ],
        ),

        const QfCardDivider(),

        Row(
          children: [
            Expanded(
              child: _Metric(
                label: context.l10n.hifzGoalDailyPortion,
                value: context.l10n.hifzVerseCount(schedule.ayatPerDay),
              ),
            ),
            const SizedBox(width: QurafySpacing.space4),
            Expanded(
              child: _Metric(
                label: context.l10n.hifzGoalDone,
                value: context.l10n.hifzDaysCount(schedule.totalDays),
              ),
            ),
          ],
        ),

        const QfCardDivider(),

        Row(
          children: [
            Expanded(
              child: Text(
                context.l10n.hifzGoalReviewAtStart,
                style: typo.body.copyWith(
                  color: colors.ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
            SizedBox(
              height: 32.0,
              child: Transform.scale(
                scale: 0.85,
                child: Switch.adaptive(
                  value: murajaah,
                  activeTrackColor: colors.accent,
                  onChanged: onMurajaahChanged,
                ),
              ),
            ),
          ],
        ),

        if (schedule.totalDays < requestedDays) ...[
          const SizedBox(height: QurafySpacing.space3),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12.0,
              vertical: 10.0,
            ),
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1.5),
                  child: Icon(
                    LucideIcons.calendarCheck,
                    size: 14.0,
                    color: colors.muted,
                  ),
                ),
                const SizedBox(width: 8.0),
                Expanded(
                  child: Text(
                    context.l10n.hifzGoalCompressedNote(
                      surah.totalVerses,
                      requestedDays,
                      schedule.totalDays,
                    ),
                    style: typo.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.0,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        const QfCardDivider(),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _FieldLabel(context.l10n.hifzGoalSchedule),
            Text(
              context.l10n.hifzVerseAll(surah.totalVerses),
              style: typo.caption.copyWith(color: colors.faint, fontSize: 11.5),
            ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3),

        for (var i = 0; i < headDays.length; i++)
          _ScheduleStepRow(
            day: headDays[i],
            isFirst: i == 0,
            isLast: tailDay == null && i == headDays.length - 1,
            showMurajaah: murajaah,
          ),
        if (hasGap)
          _ScheduleGapRow(hiddenDays: days.length - headDays.length - 1),
        if (tailDay != null)
          _ScheduleStepRow(
            day: tailDay,
            isFirst: false,
            isLast: true,
            showMurajaah: murajaah,
          ),
      ],
    );
  }
}

/// Satu metrik di dalam kartu ringkasan: label kecil di atas, nilai tegas di
/// bawah. Tanpa kotak sendiri, seperti stat tile design system.
class _Metric extends StatelessWidget {
  final String label;
  final String value;

  const _Metric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typo.caption.copyWith(color: colors.muted, fontSize: 12.0),
        ),
        const SizedBox(height: 3.0),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typo.body.copyWith(
            color: colors.ink,
            fontSize: 16.0,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }
}

/// Satu baris pada mini-timeline alur jadwal: titik + garis vertikal di kiri,
/// lalu hari, rentang ayat baru, dan — bila muraja'ah aktif — rentang ayat
/// yang diulang di awal sesi itu.
class _ScheduleStepRow extends StatelessWidget {
  final HifzScheduleDay day;
  final bool isFirst;
  final bool isLast;
  final bool showMurajaah;

  const _ScheduleStepRow({
    required this.day,
    required this.isFirst,
    required this.isLast,
    required this.showMurajaah,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final ayahLabel = day.startAyah == day.endAyah
        ? context.l10n.hifzVerseSingle(day.startAyah)
        : context.l10n.hifzVerseRange(day.startAyah, day.endAyah);
    final murajaahLabel = context.l10n.hifzReviewRange(day.startAyah - 1);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 16.0,
            child: Column(
              children: [
                Container(
                  width: 7.0,
                  height: 7.0,
                  margin: const EdgeInsets.only(top: 5.0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isFirst ? colors.accent : colors.edge,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 3.0),
                      color: colors.edgeSoft,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10.0),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0.0 : 12.0),
              child: Row(
                children: [
                  SizedBox(
                    width: 56.0,
                    child: Text(
                      context.l10n.hifzDayLabel(day.day),
                      style: typo.caption.copyWith(
                        color: isFirst ? colors.ink : colors.muted,
                        fontWeight: isFirst ? FontWeight.w600 : FontWeight.w500,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      ayahLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typo.body.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w500,
                        fontSize: 13.0,
                      ),
                    ),
                  ),
                  if (showMurajaah && day.startAyah > 1) ...[
                    const SizedBox(width: QurafySpacing.space2),
                    Text(
                      murajaahLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typo.caption.copyWith(
                        color: colors.faint,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Baris jeda di antara hari ke-3 dan hari terakhir saat total jadwal > 4 hari.
class _ScheduleGapRow extends StatelessWidget {
  final int hiddenDays;

  const _ScheduleGapRow({required this.hiddenDays});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 16.0,
            child: Center(child: Container(width: 1.5, color: colors.edgeSoft)),
          ),
          const SizedBox(width: 10.0),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Text(
                context.l10n.hifzGapDays(hiddenDays),
                style: typo.caption.copyWith(
                  color: colors.faint,
                  fontSize: 11.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
