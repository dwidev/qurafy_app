import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/inputs/qf_step_button.dart';
import '../../domain/entities/habit.dart';
import '../../../../core/widgets/qf_habit_check_dot.dart';
import '../../../../core/design_system/habit_icon.dart';

/// Satu baris kebiasaan di dalam kartu daftar.
///
/// Hierarki tiga lapis yang tenang:
/// 1. nama kebiasaan (`ink`, 14.5 semibold) dengan ikon tipis di kiri,
/// 2. satu baris metadata (`muted`) berisi kategori, target, jadwal, rentetan,
/// 3. aksi di kanan: centang gradient hijau, atau stepper hitungan.
///
/// Saat selesai, strip riwayat 7 hari muncul di bawah metadata: tujuh batang
/// tipis yang menandai hari mana saja sudah tuntas. Riwayat hanya muncul pada
/// baris selesai supaya daftar tetap ringkas saat masih banyak yang kosong.
class HabitCheckTile extends StatelessWidget {
  final Habit habit;
  final DateTime date;
  final void Function(Habit) onToggle;
  final void Function(Habit) onIncrement;
  final void Function(Habit) onDecrement;
  final void Function(Habit)? onOpen;

  const HabitCheckTile({
    super.key,
    required this.habit,
    required this.date,
    required this.onToggle,
    required this.onIncrement,
    required this.onDecrement,
    this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final done = habit.isDoneOn(date);
    final isIncrement = habit.mode == HabitMode.increment;
    final upcoming = habit.isUpcomingOn(date);
    // Streak server menang; data lokal (template/seed) menghitung sendiri.
    final streak = habit.streak ?? habit.streakAsOf(date);
    final weekDays = habit.last7Days(date);

    final content = Padding(
      padding: const EdgeInsets.only(
        left: 16.0,
        right: 12.0,
        top: 14.0,
        bottom: 14.0,
      ),
      child: Row(
        children: [
          // Ikon berdiri sendiri tanpa kotak: satu-satunya bentuk di sisi kiri,
          // sehingga mata langsung jatuh ke nama kebiasaan di sebelahnya.
          Icon(
            HabitIcon.of(habit.iconKey),
            size: 18.0,
            color: done ? colors.faint : colors.body,
          ),
          const SizedBox(width: 14.0),

          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onOpen == null ? null : () => onOpen!(habit),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          habit.title,
                          style: typo.body.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.2,
                            color: done || upcoming ? colors.faint : colors.ink,
                            decoration: done
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: colors.faint,
                            decorationThickness: 1.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (habit.isPinned) ...[
                        const SizedBox(width: 6.0),
                        const Icon(
                          LucideIcons.pin,
                          size: 12.0,
                          // Penanda pin sengaja kuning (permintaan eksplisit);
                          // tidak ada token kuning di design system.
                          color: Color(0xFFCA8A04),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4.0),
                  Text(
                    _metaLine(streak),
                    style: typo.caption.copyWith(
                      fontSize: 11.5,
                      height: 1.3,
                      color: colors.muted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (habit.reminder != null) ...[
                    const SizedBox(height: 4.0),
                    Text(
                      "Pengingat ${habit.reminder?.time.label}",
                      style: typo.caption.copyWith(
                        fontSize: 11.5,
                        height: 1.3,
                        color: colors.muted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  // Riwayat 7 hari: hanya tampil di baris yang sudah selesai.
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topLeft,
                    child: done
                        ? Padding(
                            padding: const EdgeInsets.only(top: 7.0),
                            child: _HistoryStrip(days: weekDays),
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12.0),

          // Habit bertarget: stepper saat berjalan, centang hijau begitu tuntas
          // — supaya bahasa "selesai" sama dengan habit biasa.
          if (upcoming)
            Padding(
              padding: const EdgeInsets.only(right: 4.0),
              child: Text(
                'Mendatang',
                style: typo.caption.copyWith(
                  fontSize: 11.5,
                  color: colors.faint,
                ),
              ),
            )
          else if (isIncrement && !done)
            _Counter(
              value: habit.progressOn(date),
              target: habit.target,
              done: done,
              onAdd: () => onIncrement(habit),
              onSub: () => onDecrement(habit),
            )
          else
            // Area sentuh 44px tetap; bentuk visualnya centang gradient 22px.
            // Padding kanan kecil membuat centang menempel ke tepi kartu.
            Padding(
              padding: const EdgeInsets.only(right: 2.0),
              child: SizedBox(
                width: 40.0,
                height: 44.0,
                child: Center(
                  child: QfHabitCheckDot(
                    done: done,
                    size: 22.0,
                    // Habit biasa tanpa target: kosong sampai dicentang.
                    progress: isIncrement && habit.target != null
                        ? habit.progressOn(date) / habit.target!
                        : 0.0,
                    animate: true,
                    onPressed: () => onToggle(habit),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return Material(
      color: Colors.transparent,
      child: isIncrement && !done
          ? content
          : InkWell(
              onTap: upcoming ? null : () => onToggle(habit),
              child: content,
            ),
    );
  }

  /// Metadata ringkas: kategori dulu (paling cepat dikenali), lalu angka.
  String _metaLine(int streak) {
    final parts = <String>[
      habit.category.label,
      if (habit.target != null) '${habit.target} ${habit.targetUnit}',
      if (habit.scheduleLabel.isNotEmpty) habit.scheduleLabel,
      if (habit.isUpcomingOn(date))
        'Mulai ${formatShortDate(DateTime.parse(habit.startDate!))}',
      if (streak > 0) '$streak hari beruntun',
    ];
    return parts.join(' · ');
  }
}

/// Strip riwayat 7 hari: tujuh batang tipis, terbaru di kanan.
///
/// Batang terisi memakai gradient hijau yang sama dengan centang, sehingga
/// bahasa visual "selesai" konsisten di seluruh halaman. Hari ini (batang
/// paling kanan) sedikit lebih tebal sebagai jangkar waktu.
class _HistoryStrip extends StatelessWidget {
  final List<bool> days;

  const _HistoryStrip({required this.days});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final activeGradient = qfHabitDoneGradient(context.theme.brightness);

    return Row(
      children: [
        for (var i = 0; i < days.length; i++) ...[
          if (i > 0) const SizedBox(width: 3.0),
          Container(
            width: 12.0,
            height: i == days.length - 1 ? 4.0 : 3.0,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2.0),
              gradient: days[i] ? activeGradient : null,
              color: days[i] ? null : colors.edgeSoft,
            ),
          ),
        ],
      ],
    );
  }
}

/// Stepper hitungan: dua tombol 28px mengapit angka `2/5`.
class _Counter extends StatelessWidget {
  final int value;
  final int? target;
  final bool done;
  final VoidCallback onAdd;
  final VoidCallback onSub;

  const _Counter({
    required this.value,
    required this.target,
    required this.done,
    required this.onAdd,
    required this.onSub,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Tombol stepper baku Qurafy — bentuk yang sama dengan `−` / `+` di
        // stepper form, hanya lebih kecil agar muat di baris daftar.
        QfStepButton(
          icon: LucideIcons.minus,
          size: 28.0,
          enabled: value > 0,
          onTap: onSub,
        ),
        SizedBox(
          width: 40.0,
          child: Text(
            target == null ? '$value' : '$value/$target',
            textAlign: TextAlign.center,
            style: typo.body.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: done ? colors.faint : colors.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        QfStepButton(icon: LucideIcons.plus, size: 28.0, onTap: onAdd),
      ],
    );
  }
}
