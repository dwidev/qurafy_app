import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../domain/entities/habit.dart';
import '../../../../core/widgets/qf_habit_check_dot.dart';
import '../../../../core/widgets/qf_skeleton.dart';
import '../../../../core/design_system/habit_icon.dart';

/// Sholat fardhu dalam satu baris horizontal.
///
/// Lima kartu kecil bersebelahan, masing-masing berisi ikon waktu, nama, jam,
/// dan garis status di kaki kartu. Saat ruang cukup, kartu disusun `Expanded`
/// agar presisi; saat layar sempit, baris bisa digeser mendatar tanpa
/// memotong isi kartu.
class PrayerChecklist extends StatelessWidget {
  final List<Habit> prayers;
  final DateTime date;
  final void Function(Habit) onToggle;

  const PrayerChecklist({
    super.key,
    required this.prayers,
    required this.date,
    required this.onToggle,
  });

  static const double _tileGap = 6.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final completedCount = prayers.where((p) => p.isDoneOn(date)).length;
    final allDone = prayers.isNotEmpty && completedCount == prayers.length;

    // Jam sholat baru diisi bloc setelah jadwal tersedia. Tile tanpa jam
    // berarti jadwal belum diketahui: jam jadi kerangka dan centang dikunci.

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label section tenang; status cukup satu baris caption netral.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n.habitPrayers,
                style: typo.heading.copyWith(
                  fontSize: 14.0,
                  fontWeight: FontWeight.w500,
                  color: colors.ink,
                  letterSpacing: -0.1,
                ),
              ),
              Text(
                allDone
                    ? context.l10n.habitPrayerComplete
                    : context.l10n.habitPrayerProgress(
                        completedCount,
                        prayers.length,
                      ),
                style: typo.caption.copyWith(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w500,
                  color: colors.muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),

        // Selalu satu baris penuh tanpa geser: lima kartu dibagi rata selebar
        // layar. Isi kartu dibuat kompak (ikon + nama + jam) supaya tetap
        // terbaca sampai lebar layar 320px.
        Row(
          children: [
            for (var i = 0; i < prayers.length; i++) ...[
              if (i > 0) const SizedBox(width: _tileGap),
              Expanded(
                child: _PrayerTile(
                  prayer: prayers[i],
                  date: date,
                  onToggle: () => onToggle(prayers[i]),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _PrayerTile extends StatelessWidget {
  final Habit prayer;
  final DateTime date;
  final VoidCallback onToggle;

  const _PrayerTile({
    required this.prayer,
    required this.date,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final done = prayer.isDoneOn(date);
    final timeLoading = prayer.scheduledAt == null;

    // Sholat yang waktunya belum masuk tidak boleh dicentang. Setelah lewat,
    // tetap boleh — termasuk menjelang tengah malam. Selama jadwal belum
    // diketahui, semua centang ditahan.
    final locked = timeLoading || DateTime.now().isBefore(prayer.scheduledAt!);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: locked ? null : onToggle,
        borderRadius: BorderRadius.circular(14.0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.fromLTRB(8.0, 10.0, 8.0, 9.0),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(14.0),
            // Selesai tidak memakai outline tinta: status dibawa oleh centang
            // hijau, bukan oleh garis tepi kartu.
            border: Border.all(
              color: done ? Colors.transparent : colors.edgeSoft,
              width: 1.0,
            ),
            boxShadow: qfCardShadow(context),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Kepala kartu: ikon waktu di kiri, centang hijau di kanan.
              Row(
                children: [
                  Icon(
                    HabitIcon.of(prayer.iconKey),
                    size: 14.0,
                    color: done
                        ? colors.ink
                        : locked
                        ? colors.faint
                        : colors.muted,
                  ),
                  const Spacer(),
                  QfHabitCheckDot(
                    done: done,
                    size: 15.0,
                    animate: true,
                    onPressed: locked ? null : onToggle,
                  ),
                ],
              ),
              const SizedBox(height: 9.0),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _name(prayer.title),
                  style: typo.body.copyWith(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.2,
                    color: done
                        ? colors.ink
                        : locked
                        ? colors.faint
                        : colors.body,
                  ),
                  maxLines: 1,
                ),
              ),
              const SizedBox(height: 1.0),
              if (timeLoading)
                const QfShimmer(
                  child: QfSkeleton(width: 26, height: 8, borderRadius: 3),
                )
              else if (prayer.scheduleLabel.isNotEmpty)
                Text(
                  prayer.scheduleLabel,
                  style: typo.caption.copyWith(
                    fontSize: 10.5,
                    height: 1.2,
                    color: colors.muted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: 8.0),
              // Kaki kartu: garis status yang terisi hijau perlahan saat selesai.
              _PrayerStatusBar(done: done),
            ],
          ),
        ),
      ),
    );
  }

  String _name(String title) => title.replaceFirst('Sholat ', '');
}

/// Garis status 2px di kaki kartu sholat.
///
/// Nilai awal selalu `0` (kosong). Garis hanya terisi ketika kartu benar-benar
/// ditandai selesai, dan animasinya maju dari keadaan sekarang — bukan mulai
/// dari penuh lalu menyusut saat halaman pertama kali dibuka.
class _PrayerStatusBar extends StatefulWidget {
  final bool done;

  const _PrayerStatusBar({required this.done});

  @override
  State<_PrayerStatusBar> createState() => _PrayerStatusBarState();
}

class _PrayerStatusBarState extends State<_PrayerStatusBar> {
  /// Nilai yang sedang tampil; titik awal animasi berikutnya.
  double _value = 0.0;

  @override
  void didUpdateWidget(_PrayerStatusBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.done ? 1.0 : 0.0;
    if (next == _value) return;
    _value = next;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final target = widget.done ? 1.0 : 0.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(2.0),
      child: SizedBox(
        height: 2.0,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: _value, end: target),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeInOut,
          onEnd: () => _value = target,
          builder: (context, value, _) {
            return Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: colors.edgeSoft),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: value,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: qfHabitDoneGradient(context.theme.brightness),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
